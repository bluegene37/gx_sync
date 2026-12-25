-- Gene - Dec, 25, 2026: Milestone 6 moving weighted-average stock valuation, COGS snapshots, and scoped analytics RPCs

-- 1. Stock valuations table (exact integer minor-unit moving weighted-average cost per node+product)
create table if not exists public.stock_valuations (
  org_id uuid not null references public.organizations(id) on delete cascade,
  node_id uuid not null references public.stock_nodes(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  avg_unit_cost_minor bigint not null default 0 check (avg_unit_cost_minor >= 0),
  total_value_minor bigint not null default 0 check (total_value_minor >= 0),
  updated_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  primary key (org_id, node_id, product_id)
);

create index if not exists stock_valuations_org_sync_idx
  on public.stock_valuations (org_id, sync_seq);

alter table public.stock_valuations enable row level security;
revoke all on public.stock_valuations from public, anon, authenticated;
grant select on public.stock_valuations to authenticated;

drop policy if exists stock_valuations_select on public.stock_valuations;
create policy stock_valuations_select on public.stock_valuations
  for select to authenticated
  using ((select private.can_access_node(org_id, node_id)));

drop trigger if exists stock_valuations_sync_seq_trg on public.stock_valuations;
create trigger stock_valuations_sync_seq_trg
  before insert or update on public.stock_valuations
  for each row execute function public.bump_sync_seq();

-- Add unit_cost_minor snapshot column to stock_ledger for exact COGS & shrinkage reporting
alter table public.stock_ledger
  add column if not exists unit_cost_minor bigint not null default 0;

-- Seed stock_valuations from existing physical stock_balances x products.cost_minor
insert into public.stock_valuations (
  org_id, node_id, product_id, avg_unit_cost_minor, total_value_minor
)
select
  b.org_id,
  b.node_id,
  b.product_id,
  greatest(0, p.cost_minor),
  greatest(0, b.on_hand_base) * greatest(0, p.cost_minor)
from public.stock_balances b
join public.stock_nodes n on n.id = b.node_id and n.is_system = false
join public.products p on p.id = b.product_id and p.org_id = b.org_id
on conflict (org_id, node_id, product_id) do nothing;

-- 2. Exact integer Moving Weighted-Average Cost helper
create or replace function private.update_moving_avg_valuation(
  p_org_id uuid,
  p_node_id uuid,
  p_product_id uuid,
  p_prev_qty_base bigint,
  p_new_qty_base bigint,
  p_inbound_qty_base bigint,
  p_inbound_unit_cost_minor bigint
)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_old_avg bigint;
  v_new_avg bigint;
  v_denom bigint;
begin
  select avg_unit_cost_minor into v_old_avg
  from public.stock_valuations
  where org_id = p_org_id and node_id = p_node_id and product_id = p_product_id
  for update;

  if not found then
    select coalesce(cost_minor, 0) into v_old_avg
    from public.products
    where id = p_product_id and org_id = p_org_id;
    v_old_avg := greatest(0, coalesce(v_old_avg, 0));
  end if;

  if coalesce(p_inbound_qty_base, 0) > 0 and p_inbound_unit_cost_minor is not null then
    if coalesce(p_prev_qty_base, 0) <= 0 then
      v_new_avg := greatest(0, p_inbound_unit_cost_minor);
    else
      v_denom := p_prev_qty_base + p_inbound_qty_base;
      v_new_avg := ((p_prev_qty_base * v_old_avg) + (p_inbound_qty_base * greatest(0, p_inbound_unit_cost_minor)) + (v_denom / 2)) / v_denom;
    end if;
  else
    v_new_avg := v_old_avg;
  end if;

  insert into public.stock_valuations (
    org_id, node_id, product_id, avg_unit_cost_minor, total_value_minor, updated_at
  ) values (
    p_org_id, p_node_id, p_product_id, v_new_avg,
    greatest(0, coalesce(p_new_qty_base, 0)) * v_new_avg, now()
  )
  on conflict (org_id, node_id, product_id) do update
    set avg_unit_cost_minor = excluded.avg_unit_cost_minor,
        total_value_minor = excluded.total_value_minor,
        updated_at = now();

  return v_new_avg;
end;
$$;

revoke execute on function private.update_moving_avg_valuation(uuid, uuid, uuid, bigint, bigint, bigint, bigint) from public, anon, authenticated;

-- Keep stock_valuations synced automatically when stock_balances changes on physical nodes
create or replace function public.sync_stock_valuation_on_balance()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_is_system boolean;
  v_prev_qty bigint := case when tg_op = 'UPDATE' then old.on_hand_base else 0 end;
  v_delta bigint := new.on_hand_base - v_prev_qty;
  v_cost bigint;
begin
  select is_system into v_is_system from public.stock_nodes where id = new.node_id;
  if coalesce(v_is_system, true) then
    return new;
  end if;

  select greatest(0, coalesce(cost_minor, 0)) into v_cost
  from public.products
  where id = new.product_id and org_id = new.org_id;

  perform private.update_moving_avg_valuation(
    new.org_id,
    new.node_id,
    new.product_id,
    v_prev_qty,
    new.on_hand_base,
    case when v_delta > 0 then v_delta else 0 end,
    case when v_delta > 0 then v_cost else null end
  );
  return new;
end;
$$;

revoke execute on function public.sync_stock_valuation_on_balance() from public, anon, authenticated;

drop trigger if exists stock_balances_valuation_trg on public.stock_balances;
create trigger stock_balances_valuation_trg
  after insert or update of on_hand_base on public.stock_balances
  for each row execute function public.sync_stock_valuation_on_balance();

-- 3. Scoped Analytics RPCs
create or replace function public.get_inventory_valuation_summary(
  p_org_id uuid,
  p_node_id uuid default null
)
returns jsonb
language plpgsql
security definer
stable
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_member record;
  v_allowed_nodes uuid[] := null;
  v_filter_nodes uuid[] := null;
  v_total_units bigint := 0;
  v_total_cost bigint := 0;
  v_total_retail bigint := 0;
  v_by_category jsonb := '[]'::jsonb;
  v_by_node jsonb := '[]'::jsonb;
begin
  if v_user_id is null then
    raise exception 'FORBIDDEN: caller is not authenticated';
  end if;
  select role, scoped_node_id into v_member
  from public.org_members where org_id = p_org_id and user_id = v_user_id;
  if not found then
    raise exception 'FORBIDDEN: caller is not a member of org %', p_org_id;
  end if;

  if v_member.role not in ('owner', 'admin', 'warehouse_manager') then
    v_allowed_nodes := case
      when v_member.scoped_node_id is null then array[]::uuid[]
      else private.allowed_node_subtree(p_org_id, v_member.scoped_node_id)
    end;
  end if;

  if p_node_id is not null then
    if v_allowed_nodes is not null then
      select coalesce(array_agg(n), array[]::uuid[]) into v_filter_nodes
      from unnest(v_allowed_nodes) n
      where n = any(private.allowed_node_subtree(p_org_id, p_node_id));
    else
      v_filter_nodes := private.allowed_node_subtree(p_org_id, p_node_id);
    end if;
  else
    v_filter_nodes := v_allowed_nodes;
  end if;

  select
    coalesce(sum(greatest(0, b.on_hand_base)), 0),
    coalesce(sum(greatest(0, b.on_hand_base) * coalesce(v.avg_unit_cost_minor, p.cost_minor, 0)), 0),
    coalesce(sum(greatest(0, b.on_hand_base) * coalesce(p.price_minor, 0)), 0)
  into v_total_units, v_total_cost, v_total_retail
  from public.stock_balances b
  join public.stock_nodes n on n.id = b.node_id and n.is_system = false
  join public.products p on p.id = b.product_id and p.org_id = b.org_id
  left join public.stock_valuations v
    on v.org_id = b.org_id and v.node_id = b.node_id and v.product_id = b.product_id
  where b.org_id = p_org_id
    and (v_filter_nodes is null or b.node_id = any(v_filter_nodes));

  select coalesce(jsonb_agg(to_jsonb(r) order by r.total_value_minor desc), '[]'::jsonb) into v_by_category
  from (
    select
      coalesce(c.name, 'Uncategorized') as category_name,
      coalesce(c.color_hex, '#2563EB') as color_hex,
      coalesce(sum(greatest(0, b.on_hand_base)), 0) as units_base,
      coalesce(sum(greatest(0, b.on_hand_base) * coalesce(v.avg_unit_cost_minor, p.cost_minor, 0)), 0) as total_value_minor
    from public.stock_balances b
    join public.stock_nodes n on n.id = b.node_id and n.is_system = false
    join public.products p on p.id = b.product_id and p.org_id = b.org_id
    left join public.product_categories c on c.id = p.category_id and c.org_id = p.org_id
    left join public.stock_valuations v
      on v.org_id = b.org_id and v.node_id = b.node_id and v.product_id = b.product_id
    where b.org_id = p_org_id
      and (v_filter_nodes is null or b.node_id = any(v_filter_nodes))
    group by coalesce(c.name, 'Uncategorized'), coalesce(c.color_hex, '#2563EB')
  ) r;

  select coalesce(jsonb_agg(to_jsonb(r) order by r.total_value_minor desc), '[]'::jsonb) into v_by_node
  from (
    select
      n.id as node_id,
      n.name as node_name,
      n.code as node_code,
      coalesce(sum(greatest(0, b.on_hand_base)), 0) as units_base,
      coalesce(sum(greatest(0, b.on_hand_base) * coalesce(v.avg_unit_cost_minor, p.cost_minor, 0)), 0) as total_value_minor
    from public.stock_balances b
    join public.stock_nodes n on n.id = b.node_id and n.is_system = false
    join public.products p on p.id = b.product_id and p.org_id = b.org_id
    left join public.stock_valuations v
      on v.org_id = b.org_id and v.node_id = b.node_id and v.product_id = b.product_id
    where b.org_id = p_org_id
      and (v_filter_nodes is null or b.node_id = any(v_filter_nodes))
    group by n.id, n.name, n.code
  ) r;

  return jsonb_build_object(
    'total_units_base', v_total_units,
    'total_cost_value_minor', v_total_cost,
    'total_retail_value_minor', v_total_retail,
    'by_category', v_by_category,
    'by_node', v_by_node
  );
end;
$$;

create or replace function public.get_sales_analytics(
  p_org_id uuid,
  p_days int default 30,
  p_node_id uuid default null
)
returns jsonb
language plpgsql
security definer
stable
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_member record;
  v_allowed_nodes uuid[] := null;
  v_filter_nodes uuid[] := null;
  v_days int := greatest(1, least(coalesce(p_days, 30), 365));
  v_since timestamptz := now() - make_interval(days => v_days);
  v_daily jsonb := '[]'::jsonb;
  v_by_node jsonb := '[]'::jsonb;
  v_by_method jsonb := '{}'::jsonb;
  v_revenue bigint := 0;
  v_cogs bigint := 0;
  v_tax bigint := 0;
  v_discounts bigint := 0;
  v_orders int := 0;
begin
  if v_user_id is null then
    raise exception 'FORBIDDEN: caller is not authenticated';
  end if;
  select role, scoped_node_id into v_member
  from public.org_members where org_id = p_org_id and user_id = v_user_id;
  if not found then
    raise exception 'FORBIDDEN: caller is not a member of org %', p_org_id;
  end if;
  if v_member.role not in ('owner', 'admin', 'warehouse_manager') then
    v_allowed_nodes := case
      when v_member.scoped_node_id is null then array[]::uuid[]
      else private.allowed_node_subtree(p_org_id, v_member.scoped_node_id)
    end;
  end if;
  v_filter_nodes := case
    when p_node_id is not null then
      case when v_allowed_nodes is not null then
        (select coalesce(array_agg(n), array[]::uuid[]) from unnest(v_allowed_nodes) n where n = any(private.allowed_node_subtree(p_org_id, p_node_id)))
      else private.allowed_node_subtree(p_org_id, p_node_id) end
    else v_allowed_nodes
  end;

  with scoped_sales as (
    select s.*
    from public.pos_sales s
    where s.org_id = p_org_id
      and s.status = 'completed'
      and s.sold_at >= v_since
      and (v_filter_nodes is null or s.location_node_id = any(v_filter_nodes) or s.stock_node_id = any(v_filter_nodes))
  ),
  sale_cogs as (
    select
      sl.sale_id,
      coalesce(sum(sl.qty_base * coalesce(nullif(sl.unit_cost_minor, 0), p.cost_minor, 0)), 0) as cogs_minor
    from public.pos_sale_lines sl
    join scoped_sales ss on ss.id = sl.sale_id
    join public.products p on p.id = sl.product_id and p.org_id = sl.org_id
    group by sl.sale_id
  )
  select
    count(*)::int,
    coalesce(sum(ss.total_minor), 0),
    coalesce(sum(coalesce(sc.cogs_minor, 0)), 0),
    coalesce(sum(ss.tax_minor), 0),
    coalesce(sum(ss.discount_minor), 0)
  into v_orders, v_revenue, v_cogs, v_tax, v_discounts
  from scoped_sales ss
  left join sale_cogs sc on sc.sale_id = ss.id;

  select coalesce(jsonb_agg(to_jsonb(r) order by r.day asc), '[]'::jsonb) into v_daily
  from (
    select
      to_char(date_trunc('day', s.sold_at at time zone 'utc'), 'YYYY-MM-DD') as day,
      count(*)::int as order_count,
      coalesce(sum(s.total_minor), 0) as revenue_minor,
      coalesce(sum((
        select coalesce(sum(sl.qty_base * coalesce(nullif(sl.unit_cost_minor, 0), p.cost_minor, 0)), 0)
        from public.pos_sale_lines sl
        join public.products p on p.id = sl.product_id and p.org_id = sl.org_id
        where sl.sale_id = s.id
      )), 0) as cogs_minor
    from public.pos_sales s
    where s.org_id = p_org_id
      and s.status = 'completed'
      and s.sold_at >= v_since
      and (v_filter_nodes is null or s.location_node_id = any(v_filter_nodes) or s.stock_node_id = any(v_filter_nodes))
    group by 1
  ) r;

  select coalesce(jsonb_agg(to_jsonb(r) order by r.revenue_minor desc), '[]'::jsonb) into v_by_node
  from (
    select
      n.id as node_id,
      n.name as node_name,
      count(*)::int as order_count,
      coalesce(sum(s.total_minor), 0) as revenue_minor
    from public.pos_sales s
    join public.stock_nodes n on n.id = s.location_node_id
    where s.org_id = p_org_id
      and s.status = 'completed'
      and s.sold_at >= v_since
      and (v_filter_nodes is null or s.location_node_id = any(v_filter_nodes) or s.stock_node_id = any(v_filter_nodes))
    group by n.id, n.name
  ) r;

  select coalesce(jsonb_object_agg(r.payment_method, r.total_minor), '{}'::jsonb) into v_by_method
  from (
    select sp.payment_method, coalesce(sum(sp.amount_minor), 0) as total_minor
    from public.pos_sale_payments sp
    join public.pos_sales s on s.id = sp.sale_id
    where s.org_id = p_org_id
      and s.status = 'completed'
      and s.sold_at >= v_since
      and (v_filter_nodes is null or s.location_node_id = any(v_filter_nodes) or s.stock_node_id = any(v_filter_nodes))
    group by sp.payment_method
  ) r;

  return jsonb_build_object(
    'order_count', v_orders,
    'revenue_minor', v_revenue,
    'cogs_minor', v_cogs,
    'gross_profit_minor', v_revenue - v_tax - v_cogs,
    'tax_minor', v_tax,
    'discount_minor', v_discounts,
    'daily', v_daily,
    'by_node', v_by_node,
    'by_payment_method', v_by_method
  );
end;
$$;

create or replace function public.get_top_products_analytics(
  p_org_id uuid,
  p_days int default 30,
  p_limit int default 10
)
returns jsonb
language plpgsql
security definer
stable
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_days int := greatest(1, least(coalesce(p_days, 30), 365));
  v_limit int := greatest(1, least(coalesce(p_limit, 10), 50));
  v_since timestamptz := now() - make_interval(days => v_days);
  v_rows jsonb;
begin
  if v_user_id is null or not private.is_org_member(p_org_id) then
    raise exception 'FORBIDDEN: caller is not a member of org %', p_org_id;
  end if;

  select coalesce(jsonb_agg(to_jsonb(r)), '[]'::jsonb) into v_rows
  from (
    select
      p.id as product_id,
      p.sku,
      p.name as product_name,
      coalesce(sum(sl.qty_base), 0) as units_sold_base,
      coalesce(sum(sl.line_total_minor - sl.discount_minor), 0) as revenue_minor,
      coalesce(sum(sl.qty_base * coalesce(nullif(sl.unit_cost_minor, 0), p.cost_minor, 0)), 0) as cogs_minor
    from public.pos_sale_lines sl
    join public.pos_sales s on s.id = sl.sale_id and s.org_id = sl.org_id
    join public.products p on p.id = sl.product_id and p.org_id = sl.org_id
    where sl.org_id = p_org_id
      and s.status = 'completed'
      and s.sold_at >= v_since
    group by p.id, p.sku, p.name
    order by revenue_minor desc
    limit v_limit
  ) r;

  return v_rows;
end;
$$;

create or replace function public.get_shrinkage_summary(
  p_org_id uuid,
  p_days int default 30
)
returns jsonb
language plpgsql
security definer
stable
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_days int := greatest(1, least(coalesce(p_days, 30), 365));
  v_since timestamptz := now() - make_interval(days => v_days);
  v_units bigint := 0;
  v_cost bigint := 0;
  v_count int := 0;
begin
  if v_user_id is null or not private.is_org_member(p_org_id) then
    raise exception 'FORBIDDEN: caller is not a member of org %', p_org_id;
  end if;

  select
    count(*)::int,
    coalesce(sum(abs(d.variance_base)), 0),
    coalesce(sum(abs(d.variance_base) * coalesce(p.cost_minor, 0)), 0)
  into v_count, v_units, v_cost
  from public.stock_discrepancies d
  join public.products p on p.id = d.product_id and p.org_id = d.org_id
  where d.org_id = p_org_id
    and d.variance_base < 0
    and d.created_at >= v_since;

  return jsonb_build_object(
    'event_count', v_count,
    'lost_units_base', v_units,
    'lost_cost_minor', v_cost
  );
end;
$$;

-- 4. Stream stock_valuations inside sync_pull_changes
create or replace function public.sync_pull_changes(
  p_org_id uuid,
  p_cursor bigint default 0,
  p_node_id uuid default null,
  p_limit int default 500
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_cursor bigint := greatest(0, coalesce(p_cursor, 0));
  v_member record;
  v_allowed_nodes uuid[] := null;
  v_requested_nodes uuid[] := null;
  v_filter_nodes uuid[] := null;
  v_limit int := greatest(1, least(coalesce(p_limit, 500), 1000));
  v_cutoff bigint;
  v_has_more boolean := false;
  v_total_found int := 0;
  v_org_settings jsonb;
  v_categories jsonb;
  v_nodes jsonb;
  v_terminals jsonb;
  v_products jsonb;
  v_uoms jsonb;
  v_barcodes jsonb;
  v_balances jsonb;
  v_valuations jsonb;
  v_transfers jsonb;
  v_transfer_lines jsonb;
  v_discrepancies jsonb;
  v_reorder_policies jsonb;
  v_suppliers jsonb;
  v_purchase_orders jsonb;
  v_po_lines jsonb;
  v_lots jsonb;
  v_lot_balances jsonb;
  v_stocktakes jsonb;
  v_stocktake_lines jsonb;
  v_tombstones jsonb;
begin
  if v_user_id is null then
    raise exception 'FORBIDDEN: caller is not authenticated';
  end if;

  select role, scoped_node_id into v_member
  from public.org_members
  where org_id = p_org_id and user_id = v_user_id;

  if not found then
    raise exception 'FORBIDDEN: caller is not a member of org %', p_org_id;
  end if;

  perform pg_advisory_xact_lock(hashtextextended('gx_sync_org:' || p_org_id::text, 0));

  if v_member.role not in ('owner', 'admin', 'warehouse_manager') then
    if v_member.scoped_node_id is null then
      v_allowed_nodes := array[]::uuid[];
    else
      v_allowed_nodes := private.allowed_node_subtree(p_org_id, v_member.scoped_node_id);
    end if;
  end if;

  if p_node_id is not null then
    v_requested_nodes := private.allowed_node_subtree(p_org_id, p_node_id);
    if v_allowed_nodes is not null then
      select coalesce(array_agg(n), array[]::uuid[]) into v_filter_nodes
      from unnest(v_allowed_nodes) n where n = any(v_requested_nodes);
    else
      v_filter_nodes := v_requested_nodes;
    end if;
  else
    v_filter_nodes := v_allowed_nodes;
  end if;

  with all_seqs as (
    select sync_seq from public.org_settings where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.product_categories where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.stock_nodes where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.pos_terminals
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or location_node_id = any(v_filter_nodes) or stock_node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.products where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.product_uoms where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.product_barcodes where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.stock_balances
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.stock_valuations
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.stock_transfers
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or from_node_id = any(v_filter_nodes) or to_node_id = any(v_filter_nodes))
    union all
    select tl.sync_seq from public.stock_transfer_lines tl
      join public.stock_transfers t on t.id = tl.transfer_id and t.org_id = tl.org_id
      where tl.org_id = p_org_id and tl.sync_seq > v_cursor
        and (v_filter_nodes is null or t.from_node_id = any(v_filter_nodes) or t.to_node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.stock_discrepancies
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.node_reorder_policies
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.suppliers where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.purchase_orders
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or target_node_id = any(v_filter_nodes))
    union all
    select pol.sync_seq from public.purchase_order_lines pol
      join public.purchase_orders po on po.id = pol.po_id and po.org_id = pol.org_id
      where pol.org_id = p_org_id and pol.sync_seq > v_cursor
        and (v_filter_nodes is null or po.target_node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.inventory_lots where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.lot_balances
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.stocktake_sessions
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or node_id = any(v_filter_nodes))
    union all
    select stl.sync_seq from public.stocktake_lines stl
      join public.stocktake_sessions st on st.id = stl.session_id and st.org_id = stl.org_id
      where stl.org_id = p_org_id and stl.sync_seq > v_cursor
        and (v_filter_nodes is null or st.node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.sync_tombstones where org_id = p_org_id and sync_seq > v_cursor
  ),
  bounded as (
    select sync_seq from all_seqs order by sync_seq asc limit v_limit + 1
  ),
  page_slice as (
    select sync_seq from bounded order by sync_seq asc limit v_limit
  )
  select (select count(*) from bounded), (select max(sync_seq) from page_slice)
  into v_total_found, v_cutoff;

  if v_cutoff is null then
    return jsonb_build_object(
      'next_cursor', v_cursor,
      'has_more', false,
      'changes', jsonb_build_object(
        'org_settings', '[]'::jsonb,
        'product_categories', '[]'::jsonb,
        'stock_nodes', '[]'::jsonb,
        'pos_terminals', '[]'::jsonb,
        'products', '[]'::jsonb,
        'product_uoms', '[]'::jsonb,
        'product_barcodes', '[]'::jsonb,
        'stock_balances', '[]'::jsonb,
        'stock_valuations', '[]'::jsonb,
        'stock_transfers', '[]'::jsonb,
        'stock_transfer_lines', '[]'::jsonb,
        'stock_discrepancies', '[]'::jsonb,
        'node_reorder_policies', '[]'::jsonb,
        'suppliers', '[]'::jsonb,
        'purchase_orders', '[]'::jsonb,
        'purchase_order_lines', '[]'::jsonb,
        'inventory_lots', '[]'::jsonb,
        'lot_balances', '[]'::jsonb,
        'stocktake_sessions', '[]'::jsonb,
        'stocktake_lines', '[]'::jsonb,
        'tombstones', '[]'::jsonb
      )
    );
  end if;

  v_has_more := v_total_found > v_limit;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_org_settings
  from public.org_settings t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_categories
  from public.product_categories t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_nodes
  from public.stock_nodes t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_terminals
  from public.pos_terminals t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.location_node_id = any(v_filter_nodes) or t.stock_node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_products
  from public.products t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_uoms
  from public.product_uoms t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_barcodes
  from public.product_barcodes t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_balances
  from public.stock_balances t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_valuations
  from public.stock_valuations t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_transfers
  from public.stock_transfers t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.from_node_id = any(v_filter_nodes) or t.to_node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(tl) order by tl.sync_seq), '[]'::jsonb) into v_transfer_lines
  from public.stock_transfer_lines tl
  join public.stock_transfers t on t.id = tl.transfer_id and t.org_id = tl.org_id
  where tl.org_id = p_org_id and tl.sync_seq > v_cursor and tl.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.from_node_id = any(v_filter_nodes) or t.to_node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_discrepancies
  from public.stock_discrepancies t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_reorder_policies
  from public.node_reorder_policies t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_suppliers
  from public.suppliers t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_purchase_orders
  from public.purchase_orders t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.target_node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(pol) order by pol.sync_seq), '[]'::jsonb) into v_po_lines
  from public.purchase_order_lines pol
  join public.purchase_orders po on po.id = pol.po_id and po.org_id = pol.org_id
  where pol.org_id = p_org_id and pol.sync_seq > v_cursor and pol.sync_seq <= v_cutoff
    and (v_filter_nodes is null or po.target_node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_lots
  from public.inventory_lots t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_lot_balances
  from public.lot_balances t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_stocktakes
  from public.stocktake_sessions t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(stl) order by stl.sync_seq), '[]'::jsonb) into v_stocktake_lines
  from public.stocktake_lines stl
  join public.stocktake_sessions st on st.id = stl.session_id and st.org_id = stl.org_id
  where stl.org_id = p_org_id and stl.sync_seq > v_cursor and stl.sync_seq <= v_cutoff
    and (v_filter_nodes is null or st.node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_tombstones
  from public.sync_tombstones t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;

  return jsonb_build_object(
    'next_cursor', v_cutoff,
    'has_more', v_has_more,
    'changes', jsonb_build_object(
      'org_settings', v_org_settings,
      'product_categories', v_categories,
      'stock_nodes', v_nodes,
      'pos_terminals', v_terminals,
      'products', v_products,
      'product_uoms', v_uoms,
      'product_barcodes', v_barcodes,
      'stock_balances', v_balances,
      'stock_valuations', v_valuations,
      'stock_transfers', v_transfers,
      'stock_transfer_lines', v_transfer_lines,
      'stock_discrepancies', v_discrepancies,
      'node_reorder_policies', v_reorder_policies,
      'suppliers', v_suppliers,
      'purchase_orders', v_purchase_orders,
      'purchase_order_lines', v_po_lines,
      'inventory_lots', v_lots,
      'lot_balances', v_lot_balances,
      'stocktake_sessions', v_stocktakes,
      'stocktake_lines', v_stocktake_lines,
      'tombstones', v_tombstones
    )
  );
end;
$$;

revoke execute on function public.sync_pull_changes(uuid, bigint, uuid, int) from public, anon;
grant execute on function public.sync_pull_changes(uuid, bigint, uuid, int) to authenticated;

revoke execute on function public.get_inventory_valuation_summary(uuid, uuid) from public, anon;
revoke execute on function public.get_sales_analytics(uuid, int, uuid) from public, anon;
revoke execute on function public.get_top_products_analytics(uuid, int, int) from public, anon;
revoke execute on function public.get_shrinkage_summary(uuid, int) from public, anon;

grant execute on function public.get_inventory_valuation_summary(uuid, uuid) to authenticated;
grant execute on function public.get_sales_analytics(uuid, int, uuid) to authenticated;
grant execute on function public.get_top_products_analytics(uuid, int, int) to authenticated;
grant execute on function public.get_shrinkage_summary(uuid, int) to authenticated;
