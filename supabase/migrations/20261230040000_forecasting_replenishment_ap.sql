-- Gene - Dec, 30, 2026: Milestone 11 v11 schema for preferred supplier, ABC intelligence, and 3-way AP procurement

-- 1. Extend products with preferred_supplier_id and update product RPCs
alter table public.products
  add column if not exists preferred_supplier_id uuid null references public.suppliers(id) on delete set null;

drop function if exists public.create_product_atomic(uuid, text, text, text, bigint, bigint, text, boolean, text);

create or replace function public.create_product_atomic(
  p_org_id uuid,
  p_sku text,
  p_name text,
  p_base_uom text default 'pcs',
  p_cost_minor bigint default 0,
  p_price_minor bigint default 0,
  p_barcode text default null,
  p_track_serials boolean default false,
  p_kit_mode text default 'none',
  p_preferred_supplier_id uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_sku text := upper(trim(coalesce(p_sku, '')));
  v_name text := trim(coalesce(p_name, ''));
  v_base_uom text := coalesce(nullif(trim(coalesce(p_base_uom, '')), ''), 'pcs');
  v_barcode text := nullif(trim(coalesce(p_barcode, '')), '');
  v_kit_mode text := coalesce(nullif(trim(coalesce(p_kit_mode, '')), ''), 'none');
  v_product public.products;
  v_uom_id uuid;
begin
  if v_user_id is null
     or not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager']) then
    raise exception 'FORBIDDEN: insufficient role to create product';
  end if;

  if v_sku = '' or v_name = '' then
    raise exception 'INVALID_INPUT: SKU and product name are required';
  end if;

  if p_cost_minor is null or p_cost_minor < 0 or p_price_minor is null or p_price_minor < 0 then
    raise exception 'INVALID_PRICE: cost and price must be >= 0';
  end if;

  if v_kit_mode not in ('none', 'virtual', 'assembled') then
    raise exception 'INVALID_KIT_MODE: unsupported kit_mode %', v_kit_mode;
  end if;

  if v_kit_mode = 'virtual' and coalesce(p_track_serials, false) then
    raise exception 'INVALID_KIT_MODE: virtual bundles cannot track serials';
  end if;

  if p_preferred_supplier_id is not null and not exists (
    select 1 from public.suppliers s where s.id = p_preferred_supplier_id and s.org_id = p_org_id
  ) then
    raise exception 'SUPPLIER_NOT_FOUND: preferred supplier % not found in org', p_preferred_supplier_id;
  end if;

  perform pg_advisory_xact_lock_shared(hashtextextended('gx_sync_org:' || p_org_id::text, 0));

  insert into public.products (
    org_id, sku, name, base_uom, cost_minor, price_minor, track_serials, kit_mode, preferred_supplier_id
  )
  values (
    p_org_id, v_sku, v_name, v_base_uom, p_cost_minor, p_price_minor,
    coalesce(p_track_serials, false), v_kit_mode, p_preferred_supplier_id
  )
  returning * into v_product;

  insert into public.product_uoms (
    org_id, product_id, uom_code, name, multiplier_to_base, sell_price_minor, is_default_receive, is_default_sell
  )
  values (
    p_org_id, v_product.id, v_base_uom, 'Single (' || v_base_uom || ')', 1, p_price_minor, false, true
  )
  returning id into v_uom_id;

  if v_barcode is not null then
    insert into public.product_barcodes (org_id, product_id, product_uom_id, barcode)
    values (p_org_id, v_product.id, v_uom_id, v_barcode);
  end if;

  return to_jsonb(v_product);
end;
$$;

revoke execute on function public.create_product_atomic(uuid, text, text, text, bigint, bigint, text, boolean, text, uuid) from public, anon;
grant execute on function public.create_product_atomic(uuid, text, text, text, bigint, bigint, text, boolean, text, uuid) to authenticated;

drop function if exists public.update_product(uuid, uuid, text, bigint, bigint, boolean, uuid, boolean, integer, boolean, boolean, bigint, bigint, text, boolean, text);

create or replace function public.update_product(
  p_org_id uuid,
  p_product_id uuid,
  p_name text,
  p_cost_minor bigint,
  p_price_minor bigint,
  p_is_active boolean,
  p_category_id uuid default null,
  p_clear_category boolean default false,
  p_tax_rate_bps integer default null,
  p_clear_tax_rate boolean default false,
  p_track_lots boolean default null,
  p_reorder_point_base bigint default null,
  p_reorder_qty_base bigint default null,
  p_description text default null,
  p_track_serials boolean default null,
  p_kit_mode text default null,
  p_preferred_supplier_id uuid default null,
  p_clear_preferred_supplier boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_existing public.products;
  v_updated public.products;
begin
  if v_user_id is null
     or not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager']) then
    raise exception 'FORBIDDEN: insufficient role to update product';
  end if;

  select * into v_existing
  from public.products
  where id = p_product_id and org_id = p_org_id
  for update;
  if not found then
    raise exception 'PRODUCT_NOT_FOUND: product % not found', p_product_id;
  end if;

  if p_cost_minor is null or p_cost_minor < 0 or p_price_minor is null or p_price_minor < 0 then
    raise exception 'INVALID_PRICE: cost and price must be >= 0';
  end if;

  if not coalesce(p_clear_preferred_supplier, false)
     and p_preferred_supplier_id is not null
     and not exists (
       select 1 from public.suppliers s where s.id = p_preferred_supplier_id and s.org_id = p_org_id
     ) then
    raise exception 'SUPPLIER_NOT_FOUND: preferred supplier % not found in org', p_preferred_supplier_id;
  end if;

  update public.products
  set
    name = coalesce(nullif(trim(coalesce(p_name, '')), ''), v_existing.name),
    cost_minor = p_cost_minor,
    price_minor = p_price_minor,
    is_active = coalesce(p_is_active, v_existing.is_active),
    category_id = case when coalesce(p_clear_category, false) then null else coalesce(p_category_id, v_existing.category_id) end,
    tax_rate_bps = case when coalesce(p_clear_tax_rate, false) then null else coalesce(p_tax_rate_bps, v_existing.tax_rate_bps) end,
    track_lots = coalesce(p_track_lots, v_existing.track_lots),
    reorder_point_base = coalesce(p_reorder_point_base, v_existing.reorder_point_base),
    reorder_qty_base = coalesce(p_reorder_qty_base, v_existing.reorder_qty_base),
    description = coalesce(p_description, v_existing.description),
    track_serials = coalesce(p_track_serials, v_existing.track_serials),
    kit_mode = coalesce(p_kit_mode, v_existing.kit_mode),
    preferred_supplier_id = case
      when coalesce(p_clear_preferred_supplier, false) then null
      else coalesce(p_preferred_supplier_id, v_existing.preferred_supplier_id)
    end
  where id = p_product_id and org_id = p_org_id
  returning * into v_updated;

  return to_jsonb(v_updated);
end;
$$;

revoke execute on function public.update_product(uuid, uuid, text, bigint, bigint, boolean, uuid, boolean, integer, boolean, boolean, bigint, bigint, text, boolean, text, uuid, boolean) from public, anon;
grant execute on function public.update_product(uuid, uuid, text, bigint, bigint, boolean, uuid, boolean, integer, boolean, boolean, bigint, bigint, text, boolean, text, uuid, boolean) to authenticated;

-- 2. Accounts Payable tables: supplier_invoices, supplier_invoice_lines, supplier_payments
create table if not exists public.supplier_invoices (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  supplier_id uuid not null references public.suppliers(id) on delete restrict,
  po_id uuid null references public.purchase_orders(id) on delete set null,
  invoice_no text not null,
  status text not null default 'open' check (
    status in ('draft', 'open', 'partially_paid', 'paid', 'disputed', 'voided')
  ),
  subtotal_minor bigint not null default 0,
  tax_minor bigint not null default 0,
  total_minor bigint not null default 0,
  paid_minor bigint not null default 0,
  match_variance_minor bigint not null default 0,
  issued_at timestamptz not null default now(),
  due_at timestamptz null,
  notes text not null default '',
  created_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  unique (org_id, supplier_id, invoice_no)
);

create index if not exists supplier_invoices_org_sync_idx
  on public.supplier_invoices (org_id, sync_seq);
create index if not exists supplier_invoices_org_status_due_idx
  on public.supplier_invoices (org_id, status, due_at);

alter table public.supplier_invoices enable row level security;
grant select on public.supplier_invoices to authenticated;

drop policy if exists supplier_invoices_select on public.supplier_invoices;
create policy supplier_invoices_select on public.supplier_invoices
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists supplier_invoices_sync_seq_trg on public.supplier_invoices;
create trigger supplier_invoices_sync_seq_trg
  before insert or update on public.supplier_invoices
  for each row execute function public.bump_sync_seq();

create table if not exists public.supplier_invoice_lines (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  invoice_id uuid not null references public.supplier_invoices(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete restrict,
  billed_qty_base bigint not null check (billed_qty_base > 0),
  unit_cost_minor bigint not null check (unit_cost_minor >= 0),
  line_total_minor bigint not null default 0,
  qty_variance_base bigint not null default 0,
  cost_variance_minor bigint not null default 0,
  sync_seq bigint not null default 0
);

create index if not exists supplier_invoice_lines_org_sync_idx
  on public.supplier_invoice_lines (org_id, sync_seq);
create index if not exists supplier_invoice_lines_invoice_idx
  on public.supplier_invoice_lines (org_id, invoice_id);

alter table public.supplier_invoice_lines enable row level security;
grant select on public.supplier_invoice_lines to authenticated;

drop policy if exists supplier_invoice_lines_select on public.supplier_invoice_lines;
create policy supplier_invoice_lines_select on public.supplier_invoice_lines
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists supplier_invoice_lines_sync_seq_trg on public.supplier_invoice_lines;
create trigger supplier_invoice_lines_sync_seq_trg
  before insert or update on public.supplier_invoice_lines
  for each row execute function public.bump_sync_seq();

create table if not exists public.supplier_payments (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  invoice_id uuid not null references public.supplier_invoices(id) on delete cascade,
  amount_minor bigint not null check (amount_minor > 0),
  payment_method text not null default 'bank_transfer',
  reference_no text not null default '',
  paid_at timestamptz not null default now(),
  notes text not null default '',
  created_by uuid null references auth.users(id) on delete set null,
  sync_seq bigint not null default 0
);

create index if not exists supplier_payments_org_sync_idx
  on public.supplier_payments (org_id, sync_seq);
create index if not exists supplier_payments_invoice_idx
  on public.supplier_payments (org_id, invoice_id);

alter table public.supplier_payments enable row level security;
grant select on public.supplier_payments to authenticated;

drop policy if exists supplier_payments_select on public.supplier_payments;
create policy supplier_payments_select on public.supplier_payments
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists supplier_payments_sync_seq_trg on public.supplier_payments;
create trigger supplier_payments_sync_seq_trg
  before insert or update on public.supplier_payments
  for each row execute function public.bump_sync_seq();

-- 3. Inventory Intelligence RPC: ABC Pareto, Velocity, Days-of-Supply, and Dead Stock
create or replace function public.get_inventory_intelligence(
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
  v_rows jsonb := '[]'::jsonb;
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

  if v_member.role not in ('owner', 'admin', 'warehouse_manager') then
    v_allowed_nodes := case
      when v_member.scoped_node_id is null then array[]::uuid[]
      else private.allowed_node_subtree(p_org_id, v_member.scoped_node_id)
    end;
  end if;

  v_filter_nodes := case
    when p_node_id is not null then
      case when v_allowed_nodes is not null then
        (select coalesce(array_agg(n), array[]::uuid[])
         from unnest(v_allowed_nodes) n
         where n = any(private.allowed_node_subtree(p_org_id, p_node_id)))
      else private.allowed_node_subtree(p_org_id, p_node_id) end
    else v_allowed_nodes
  end;

  with active_products as (
    select p.id as product_id, p.sku, p.name as product_name, p.base_uom, p.cost_minor
    from public.products p
    where p.org_id = p_org_id and p.is_active = true
  ),
  on_hand as (
    select
      b.product_id,
      coalesce(sum(greatest(0, b.on_hand_base)), 0)::bigint as on_hand_base
    from public.stock_balances b
    join public.stock_nodes n on n.id = b.node_id and n.org_id = b.org_id and n.is_system = false
    where b.org_id = p_org_id
      and (v_filter_nodes is null or b.node_id = any(v_filter_nodes))
    group by b.product_id
  ),
  sales_agg as (
    select
      sl.product_id,
      coalesce(sum(sl.qty_base), 0)::bigint as sold_base,
      coalesce(sum(sl.line_total_minor - sl.discount_minor), 0)::bigint as revenue_minor,
      coalesce(sum(sl.qty_base * coalesce(nullif(sl.unit_cost_minor, 0), p.cost_minor, 0)), 0)::bigint as cogs_minor
    from public.pos_sale_lines sl
    join public.pos_sales s on s.id = sl.sale_id and s.org_id = sl.org_id
    join public.products p on p.id = sl.product_id and p.org_id = sl.org_id
    where sl.org_id = p_org_id
      and s.status = 'completed'
      and s.sold_at >= v_since
      and (v_filter_nodes is null or s.location_node_id = any(v_filter_nodes) or s.stock_node_id = any(v_filter_nodes))
    group by sl.product_id
  ),
  combined as (
    select
      ap.product_id,
      ap.sku,
      ap.product_name,
      ap.base_uom,
      coalesce(oh.on_hand_base, 0)::bigint as on_hand_base,
      coalesce(sa.sold_base, 0)::bigint as sold_base,
      coalesce(sa.revenue_minor, 0)::bigint as revenue_minor,
      coalesce(sa.cogs_minor, 0)::bigint as cogs_minor,
      (coalesce(sa.revenue_minor, 0) - coalesce(sa.cogs_minor, 0))::bigint as gross_profit_minor,
      greatest(0::bigint, coalesce(sa.revenue_minor, 0) - coalesce(sa.cogs_minor, 0))::bigint as profit_contrib
    from active_products ap
    left join on_hand oh on oh.product_id = ap.product_id
    left join sales_agg sa on sa.product_id = ap.product_id
  ),
  pareto as (
    select
      c.*,
      (sum(c.profit_contrib) over ())::bigint as total_positive_profit,
      (sum(c.profit_contrib) over (
        order by c.profit_contrib desc, c.revenue_minor desc, c.sku asc
        rows between unbounded preceding and current row
      ))::bigint as curr_cum_profit,
      coalesce((sum(c.profit_contrib) over (
        order by c.profit_contrib desc, c.revenue_minor desc, c.sku asc
        rows between unbounded preceding and 1 preceding
      ))::bigint, 0::bigint) as prev_cum_profit
    from combined c
  ),
  classified as (
    select
      p.product_id,
      p.sku,
      p.product_name,
      p.base_uom,
      p.on_hand_base,
      p.sold_base,
      p.revenue_minor,
      p.cogs_minor,
      p.gross_profit_minor,
      case
        when p.total_positive_profit <= 0 then 0
        when p.profit_contrib <= 0 then 10000
        else (((p.curr_cum_profit * 10000) + (p.total_positive_profit / 2)) / p.total_positive_profit)::int
      end as cumulative_profit_bps,
      case
        when p.total_positive_profit <= 0 or p.profit_contrib <= 0 then 'C'
        when (((p.prev_cum_profit * 10000) + (p.total_positive_profit / 2)) / p.total_positive_profit) < 8000 then 'A'
        when (((p.prev_cum_profit * 10000) + (p.total_positive_profit / 2)) / p.total_positive_profit) < 9500 then 'B'
        else 'C'
      end as abc_class,
      (((p.sold_base * 1000) + (v_days / 2)) / v_days)::bigint as daily_velocity_milli,
      case
        when p.sold_base > 0 then ((p.on_hand_base * v_days) / p.sold_base)::int
        else null
      end as days_of_supply,
      (p.on_hand_base > 0 and p.sold_base = 0) as is_dead_stock
    from pareto p
  )
  select coalesce(
    jsonb_agg(
      to_jsonb(cl)
      order by greatest(0::bigint, cl.gross_profit_minor) desc, cl.revenue_minor desc, cl.sku asc
    ),
    '[]'::jsonb
  )
  into v_rows
  from classified cl;

  return v_rows;
end;
$$;

revoke execute on function public.get_inventory_intelligence(uuid, int, uuid) from public, anon;
grant execute on function public.get_inventory_intelligence(uuid, int, uuid) to authenticated;

-- 4. Accounts Payable 3-Way Match RPCs
create or replace function public.create_supplier_invoice(
  p_org_id uuid,
  p_supplier_id uuid,
  p_invoice_no text,
  p_lines jsonb,
  p_po_id uuid default null,
  p_tax_minor bigint default 0,
  p_issued_at timestamptz default null,
  p_due_at timestamptz default null,
  p_notes text default '',
  p_auto_dispute_on_variance boolean default true
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_invoice_no text := upper(trim(coalesce(p_invoice_no, '')));
  v_tax_minor bigint := greatest(0, coalesce(p_tax_minor, 0));
  v_po public.purchase_orders%rowtype;
  v_invoice public.supplier_invoices%rowtype;
  v_line jsonb;
  v_prod_id uuid;
  v_qty bigint;
  v_cost bigint;
  v_line_total bigint;
  v_po_received bigint;
  v_po_unit_cost bigint;
  v_qty_var bigint;
  v_cost_var bigint;
  v_subtotal bigint := 0;
  v_total_var bigint := 0;
  v_has_variance boolean := false;
  v_status text := 'open';
  v_lines_out jsonb;
begin
  if v_user_id is null
     or not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager']) then
    raise exception 'FORBIDDEN: insufficient role to create supplier invoice';
  end if;

  if v_invoice_no = '' then
    raise exception 'INVALID_INPUT: invoice_no is required';
  end if;

  if not exists (select 1 from public.suppliers where id = p_supplier_id and org_id = p_org_id) then
    raise exception 'SUPPLIER_NOT_FOUND: supplier % not found', p_supplier_id;
  end if;

  if jsonb_typeof(p_lines) <> 'array' or jsonb_array_length(p_lines) = 0 then
    raise exception 'INVALID_PAYLOAD: invoice requires at least one line';
  end if;

  if p_po_id is not null then
    select * into v_po
    from public.purchase_orders
    where id = p_po_id and org_id = p_org_id;
    if not found then
      raise exception 'PO_NOT_FOUND: purchase order % not found', p_po_id;
    end if;
    if v_po.supplier_id <> p_supplier_id then
      raise exception 'PO_SUPPLIER_MISMATCH: purchase order belongs to a different supplier';
    end if;
  end if;

  insert into public.supplier_invoices (
    org_id, supplier_id, po_id, invoice_no, status,
    subtotal_minor, tax_minor, total_minor, paid_minor, match_variance_minor,
    issued_at, due_at, notes
  ) values (
    p_org_id, p_supplier_id, p_po_id, v_invoice_no, 'open',
    0, v_tax_minor, v_tax_minor, 0, 0,
    coalesce(p_issued_at, now()), p_due_at, trim(coalesce(p_notes, ''))
  )
  returning * into v_invoice;

  for v_line in select * from jsonb_array_elements(p_lines) loop
    v_prod_id := (v_line ->> 'product_id')::uuid;
    v_qty := coalesce((v_line ->> 'billed_qty_base')::bigint, 0);
    v_cost := coalesce((v_line ->> 'unit_cost_minor')::bigint, 0);

    if v_qty <= 0 or v_cost < 0 then
      raise exception 'INVALID_LINE: billed_qty_base must be > 0 and unit_cost_minor >= 0';
    end if;
    if not exists (select 1 from public.products where id = v_prod_id and org_id = p_org_id) then
      raise exception 'PRODUCT_NOT_FOUND: product % not found', v_prod_id;
    end if;

    v_line_total := v_qty * v_cost;
    v_subtotal := v_subtotal + v_line_total;
    v_qty_var := 0;
    v_cost_var := 0;

    if p_po_id is not null then
      select
        coalesce(sum(pol.received_base), 0),
        coalesce(max(pol.unit_cost_minor), 0)
      into v_po_received, v_po_unit_cost
      from public.purchase_order_lines pol
      where pol.org_id = p_org_id
        and pol.po_id = p_po_id
        and pol.product_id = v_prod_id;

      v_qty_var := v_qty - coalesce(v_po_received, 0);
      v_cost_var := (v_cost - coalesce(v_po_unit_cost, 0)) * v_qty;
      v_total_var := v_total_var + (v_line_total - (coalesce(v_po_received, 0) * coalesce(v_po_unit_cost, 0)));

      if v_qty_var <> 0 or v_cost_var <> 0 then
        v_has_variance := true;
      end if;
    end if;

    insert into public.supplier_invoice_lines (
      org_id, invoice_id, product_id, billed_qty_base, unit_cost_minor,
      line_total_minor, qty_variance_base, cost_variance_minor
    ) values (
      p_org_id, v_invoice.id, v_prod_id, v_qty, v_cost,
      v_line_total, v_qty_var, v_cost_var
    );
  end loop;

  if p_po_id is not null and coalesce(p_auto_dispute_on_variance, true) and v_has_variance then
    v_status := 'disputed';
  end if;

  update public.supplier_invoices
  set
    status = v_status,
    subtotal_minor = v_subtotal,
    total_minor = v_subtotal + v_tax_minor,
    match_variance_minor = v_total_var
  where id = v_invoice.id and org_id = p_org_id
  returning * into v_invoice;

  perform private.record_audit_log(
    p_org_id,
    v_user_id,
    null,
    'supplier_invoice_created',
    'supplier_invoice',
    v_invoice.id::text,
    'Created vendor invoice ' || v_invoice.invoice_no || ' (' || v_invoice.status || ')',
    jsonb_build_object(
      'supplier_id', p_supplier_id,
      'po_id', p_po_id,
      'total_minor', v_invoice.total_minor,
      'match_variance_minor', v_invoice.match_variance_minor
    )
  );

  select coalesce(jsonb_agg(to_jsonb(l)), '[]'::jsonb) into v_lines_out
  from public.supplier_invoice_lines l
  where l.invoice_id = v_invoice.id and l.org_id = p_org_id;

  return to_jsonb(v_invoice) || jsonb_build_object('lines', v_lines_out);
end;
$$;

revoke execute on function public.create_supplier_invoice(uuid, uuid, text, jsonb, uuid, bigint, timestamptz, timestamptz, text, boolean) from public, anon;
grant execute on function public.create_supplier_invoice(uuid, uuid, text, jsonb, uuid, bigint, timestamptz, timestamptz, text, boolean) to authenticated;

create or replace function public.record_supplier_payment(
  p_org_id uuid,
  p_invoice_id uuid,
  p_amount_minor bigint,
  p_payment_method text default 'bank_transfer',
  p_reference_no text default '',
  p_paid_at timestamptz default null,
  p_notes text default ''
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_inv public.supplier_invoices%rowtype;
  v_pay public.supplier_payments%rowtype;
  v_next_paid bigint;
  v_next_status text;
begin
  if v_user_id is null
     or not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager']) then
    raise exception 'FORBIDDEN: insufficient role to record supplier payment';
  end if;

  if coalesce(p_amount_minor, 0) <= 0 then
    raise exception 'INVALID_AMOUNT: payment amount must be > 0';
  end if;

  select * into v_inv
  from public.supplier_invoices
  where id = p_invoice_id and org_id = p_org_id
  for update;
  if not found then
    raise exception 'INVOICE_NOT_FOUND: supplier invoice % not found', p_invoice_id;
  end if;

  if v_inv.status in ('voided', 'paid') then
    raise exception 'INVALID_STATE: cannot pay invoice in status %', v_inv.status;
  end if;

  v_next_paid := v_inv.paid_minor + p_amount_minor;
  if v_next_paid > v_inv.total_minor then
    raise exception 'OVERPAYMENT_REJECTED: payment % exceeds remaining balance %',
      p_amount_minor, (v_inv.total_minor - v_inv.paid_minor);
  end if;

  v_next_status := case
    when v_next_paid >= v_inv.total_minor then 'paid'
    else 'partially_paid'
  end;

  insert into public.supplier_payments (
    org_id, invoice_id, amount_minor, payment_method, reference_no, paid_at, notes, created_by
  ) values (
    p_org_id, p_invoice_id, p_amount_minor,
    coalesce(nullif(trim(coalesce(p_payment_method, '')), ''), 'bank_transfer'),
    trim(coalesce(p_reference_no, '')),
    coalesce(p_paid_at, now()),
    trim(coalesce(p_notes, '')),
    v_user_id
  )
  returning * into v_pay;

  update public.supplier_invoices
  set
    paid_minor = v_next_paid,
    status = v_next_status
  where id = p_invoice_id and org_id = p_org_id
  returning * into v_inv;

  perform private.record_audit_log(
    p_org_id,
    v_user_id,
    null,
    'supplier_payment_recorded',
    'supplier_invoice',
    v_inv.id::text,
    'Recorded payment ' || p_amount_minor || ' on ' || v_inv.invoice_no || ' (' || v_next_status || ')',
    jsonb_build_object('payment_id', v_pay.id, 'amount_minor', p_amount_minor, 'status', v_next_status)
  );

  return to_jsonb(v_inv) || jsonb_build_object('payment', to_jsonb(v_pay));
end;
$$;

revoke execute on function public.record_supplier_payment(uuid, uuid, bigint, text, text, timestamptz, text) from public, anon;
grant execute on function public.record_supplier_payment(uuid, uuid, bigint, text, text, timestamptz, text) to authenticated;

create or replace function public.void_supplier_invoice(
  p_org_id uuid,
  p_invoice_id uuid,
  p_reason text default ''
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_inv public.supplier_invoices%rowtype;
  v_reason text := trim(coalesce(p_reason, ''));
begin
  if v_user_id is null
     or not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager']) then
    raise exception 'FORBIDDEN: insufficient role to void supplier invoice';
  end if;

  select * into v_inv
  from public.supplier_invoices
  where id = p_invoice_id and org_id = p_org_id
  for update;
  if not found then
    raise exception 'INVOICE_NOT_FOUND: supplier invoice % not found', p_invoice_id;
  end if;

  if v_inv.status = 'voided' then
    raise exception 'INVALID_STATE: invoice is already voided';
  end if;
  if v_inv.paid_minor > 0 then
    raise exception 'CANNOT_VOID_PAID_INVOICE: invoice has recorded payments (% minor)', v_inv.paid_minor;
  end if;

  update public.supplier_invoices
  set
    status = 'voided',
    notes = case
      when v_reason = '' then notes
      when notes = '' then 'Voided: ' || v_reason
      else notes || E'\nVoided: ' || v_reason
    end
  where id = p_invoice_id and org_id = p_org_id
  returning * into v_inv;

  perform private.record_audit_log(
    p_org_id,
    v_user_id,
    null,
    'supplier_invoice_voided',
    'supplier_invoice',
    v_inv.id::text,
    'Voided supplier invoice ' || v_inv.invoice_no,
    jsonb_build_object('reason', v_reason)
  );

  return to_jsonb(v_inv);
end;
$$;

revoke execute on function public.void_supplier_invoice(uuid, uuid, text) from public, anon;
grant execute on function public.void_supplier_invoice(uuid, uuid, text) to authenticated;

-- 5. Update sync_pull_changes to stream supplier_invoices, supplier_invoice_lines, and supplier_payments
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
  v_pos_shifts jsonb;
  v_pos_shift_cash_movements jsonb;
  v_pos_sales jsonb;
  v_customers jsonb;
  v_customer_credit_ledger jsonb;
  v_customer_loyalty_ledger jsonb;
  v_product_tier_prices jsonb;
  v_promotions jsonb;
  v_inventory_serials jsonb;
  v_product_bom_components jsonb;
  v_org_member_pins jsonb;
  v_audit_logs jsonb;
  v_supplier_invoices jsonb;
  v_supplier_invoice_lines jsonb;
  v_supplier_payments jsonb;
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
    select sh.sync_seq from public.pos_shifts sh
      join public.pos_terminals t on t.id = sh.pos_terminal_id and t.org_id = sh.org_id
      where sh.org_id = p_org_id and sh.sync_seq > v_cursor
        and (v_filter_nodes is null or t.location_node_id = any(v_filter_nodes) or t.stock_node_id = any(v_filter_nodes))
    union all
    select m.sync_seq from public.pos_shift_cash_movements m
      join public.pos_shifts sh on sh.id = m.shift_id and sh.org_id = m.org_id
      join public.pos_terminals t on t.id = sh.pos_terminal_id and t.org_id = sh.org_id
      where m.org_id = p_org_id and m.sync_seq > v_cursor
        and (v_filter_nodes is null or t.location_node_id = any(v_filter_nodes) or t.stock_node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.pos_sales
      where org_id = p_org_id and sync_seq > v_cursor
        and (v_filter_nodes is null or location_node_id = any(v_filter_nodes) or stock_node_id = any(v_filter_nodes))
    union all
    select sync_seq from public.customers where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.customer_credit_ledger where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.customer_loyalty_ledger where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.product_tier_prices where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.promotions where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.inventory_serials where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.product_bom_components where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.org_member_pins where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.audit_logs where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.supplier_invoices where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.supplier_invoice_lines where org_id = p_org_id and sync_seq > v_cursor
    union all
    select sync_seq from public.supplier_payments where org_id = p_org_id and sync_seq > v_cursor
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
        'pos_shifts', '[]'::jsonb,
        'pos_shift_cash_movements', '[]'::jsonb,
        'pos_sales', '[]'::jsonb,
        'customers', '[]'::jsonb,
        'customer_credit_ledger', '[]'::jsonb,
        'customer_loyalty_ledger', '[]'::jsonb,
        'product_tier_prices', '[]'::jsonb,
        'promotions', '[]'::jsonb,
        'inventory_serials', '[]'::jsonb,
        'product_bom_components', '[]'::jsonb,
        'org_member_pins', '[]'::jsonb,
        'audit_logs', '[]'::jsonb,
        'supplier_invoices', '[]'::jsonb,
        'supplier_invoice_lines', '[]'::jsonb,
        'supplier_payments', '[]'::jsonb,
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
  select coalesce(jsonb_agg(to_jsonb(sh) order by sh.sync_seq), '[]'::jsonb) into v_pos_shifts
  from public.pos_shifts sh
  join public.pos_terminals t on t.id = sh.pos_terminal_id and t.org_id = sh.org_id
  where sh.org_id = p_org_id and sh.sync_seq > v_cursor and sh.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.location_node_id = any(v_filter_nodes) or t.stock_node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(m) order by m.sync_seq), '[]'::jsonb) into v_pos_shift_cash_movements
  from public.pos_shift_cash_movements m
  join public.pos_shifts sh on sh.id = m.shift_id and sh.org_id = m.org_id
  join public.pos_terminals t on t.id = sh.pos_terminal_id and t.org_id = sh.org_id
  where m.org_id = p_org_id and m.sync_seq > v_cursor and m.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.location_node_id = any(v_filter_nodes) or t.stock_node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg((to_jsonb(s) || jsonb_build_object(
    'lines', coalesce((
      select jsonb_agg(to_jsonb(sl) order by sl.id)
      from public.pos_sale_lines sl
      where sl.sale_id = s.id and sl.org_id = p_org_id
    ), '[]'::jsonb),
    'payments', coalesce((
      select jsonb_agg(to_jsonb(sp) order by sp.created_at, sp.id)
      from public.pos_sale_payments sp
      where sp.sale_id = s.id and sp.org_id = p_org_id
    ), '[]'::jsonb)
  )) order by s.sync_seq), '[]'::jsonb) into v_pos_sales
  from public.pos_sales s
  where s.org_id = p_org_id and s.sync_seq > v_cursor and s.sync_seq <= v_cutoff
    and (v_filter_nodes is null or s.location_node_id = any(v_filter_nodes) or s.stock_node_id = any(v_filter_nodes));
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_customers
  from public.customers t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_customer_credit_ledger
  from public.customer_credit_ledger t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_customer_loyalty_ledger
  from public.customer_loyalty_ledger t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_product_tier_prices
  from public.product_tier_prices t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_promotions
  from public.promotions t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_inventory_serials
  from public.inventory_serials t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_product_bom_components
  from public.product_bom_components t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_org_member_pins
  from public.org_member_pins t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_audit_logs
  from public.audit_logs t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_supplier_invoices
  from public.supplier_invoices t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_supplier_invoice_lines
  from public.supplier_invoice_lines t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_supplier_payments
  from public.supplier_payments t where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', t.id,
    'org_id', t.org_id,
    'table_name', t.table_name,
    'record_id', coalesce(t.record_key, t.record_id::text),
    'deleted_at', t.deleted_at,
    'sync_seq', t.sync_seq
  ) order by t.sync_seq), '[]'::jsonb) into v_tombstones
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
      'pos_shifts', v_pos_shifts,
      'pos_shift_cash_movements', v_pos_shift_cash_movements,
      'pos_sales', v_pos_sales,
      'customers', v_customers,
      'customer_credit_ledger', v_customer_credit_ledger,
      'customer_loyalty_ledger', v_customer_loyalty_ledger,
      'product_tier_prices', v_product_tier_prices,
      'promotions', v_promotions,
      'inventory_serials', v_inventory_serials,
      'product_bom_components', v_product_bom_components,
      'org_member_pins', v_org_member_pins,
      'audit_logs', v_audit_logs,
      'supplier_invoices', v_supplier_invoices,
      'supplier_invoice_lines', v_supplier_invoice_lines,
      'supplier_payments', v_supplier_payments,
      'tombstones', v_tombstones
    )
  );
end;
$$;

revoke execute on function public.sync_pull_changes(uuid, bigint, uuid, int) from public, anon;
grant execute on function public.sync_pull_changes(uuid, bigint, uuid, int) to authenticated;
