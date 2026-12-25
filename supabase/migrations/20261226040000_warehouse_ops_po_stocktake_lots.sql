-- Gene - Dec, 25, 2026: Milestone 5 warehouse operations (par levels, stocktakes, suppliers, purchase orders with GRN/landed cost, opt-in lots/FEFO)

-- 1. Extend sync_tombstones and stock_discrepancies check constraints
alter table public.stock_discrepancies
  drop constraint if exists stock_discrepancies_discrepancy_type_check;
alter table public.stock_discrepancies
  add constraint stock_discrepancies_discrepancy_type_check check (
    discrepancy_type in (
      'transfer_shortage',
      'transfer_damage',
      'negative_stock',
      'stocktake_variance'
    )
  );

alter table public.sync_tombstones
  drop constraint if exists sync_tombstones_table_name_check;
alter table public.sync_tombstones
  add constraint sync_tombstones_table_name_check check (
    table_name in (
      'stock_nodes',
      'pos_terminals',
      'products',
      'product_categories',
      'product_uoms',
      'product_barcodes',
      'suppliers'
    )
  );

-- 2. Per-node reorder / par level policies
create table if not exists public.node_reorder_policies (
  org_id uuid not null references public.organizations(id) on delete cascade,
  node_id uuid not null references public.stock_nodes(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  min_stock_base bigint not null default 0 check (min_stock_base >= 0),
  reorder_qty_base bigint not null default 0 check (reorder_qty_base >= 0),
  updated_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  primary key (org_id, node_id, product_id)
);

create index if not exists node_reorder_policies_org_sync_idx
  on public.node_reorder_policies (org_id, sync_seq);

alter table public.node_reorder_policies enable row level security;
revoke all on public.node_reorder_policies from public, anon, authenticated;
grant select on public.node_reorder_policies to authenticated;

drop policy if exists node_reorder_policies_select on public.node_reorder_policies;
create policy node_reorder_policies_select on public.node_reorder_policies
  for select to authenticated
  using ((select private.can_access_node(org_id, node_id)));

drop trigger if exists node_reorder_policies_sync_seq_trg on public.node_reorder_policies;
create trigger node_reorder_policies_sync_seq_trg
  before insert or update on public.node_reorder_policies
  for each row execute function public.bump_sync_seq();

-- 3. Stocktake / cycle-count sessions
create table if not exists public.stocktake_sessions (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  node_id uuid not null references public.stock_nodes(id) on delete restrict,
  session_no text not null,
  status text not null default 'committed'
    check (status in ('draft', 'counting', 'committed', 'cancelled')),
  notes text not null default '',
  created_by uuid null references auth.users(id) on delete set null,
  committed_by uuid null references auth.users(id) on delete set null,
  started_at timestamptz not null default now(),
  committed_at timestamptz null,
  sync_seq bigint not null default 0,
  unique (org_id, session_no)
);

create index if not exists stocktake_sessions_org_sync_idx
  on public.stocktake_sessions (org_id, sync_seq);

alter table public.stocktake_sessions enable row level security;
revoke all on public.stocktake_sessions from public, anon, authenticated;
grant select on public.stocktake_sessions to authenticated;

drop policy if exists stocktake_sessions_select on public.stocktake_sessions;
create policy stocktake_sessions_select on public.stocktake_sessions
  for select to authenticated
  using ((select private.can_access_node(org_id, node_id)));

drop trigger if exists stocktake_sessions_sync_seq_trg on public.stocktake_sessions;
create trigger stocktake_sessions_sync_seq_trg
  before insert or update on public.stocktake_sessions
  for each row execute function public.bump_sync_seq();

create table if not exists public.stocktake_lines (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  session_id uuid not null references public.stocktake_sessions(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete restrict,
  expected_base bigint not null default 0,
  counted_base bigint not null default 0 check (counted_base >= 0),
  variance_base bigint not null default 0,
  unit_cost_minor bigint not null default 0 check (unit_cost_minor >= 0),
  sync_seq bigint not null default 0,
  unique (session_id, product_id)
);

create index if not exists stocktake_lines_org_sync_idx
  on public.stocktake_lines (org_id, sync_seq);

alter table public.stocktake_lines enable row level security;
revoke all on public.stocktake_lines from public, anon, authenticated;
grant select on public.stocktake_lines to authenticated;

drop policy if exists stocktake_lines_select on public.stocktake_lines;
create policy stocktake_lines_select on public.stocktake_lines
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists stocktake_lines_sync_seq_trg on public.stocktake_lines;
create trigger stocktake_lines_sync_seq_trg
  before insert or update on public.stocktake_lines
  for each row execute function public.bump_sync_seq();

-- 4. Suppliers & Purchase Orders
create table if not exists public.suppliers (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  code text not null,
  name text not null,
  contact_name text not null default '',
  email text not null default '',
  phone text not null default '',
  address text not null default '',
  lead_time_days integer not null default 3 check (lead_time_days >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  unique (org_id, code)
);

create index if not exists suppliers_org_sync_idx
  on public.suppliers (org_id, sync_seq);

alter table public.suppliers enable row level security;
revoke all on public.suppliers from public, anon, authenticated;
grant select on public.suppliers to authenticated;

drop policy if exists suppliers_select on public.suppliers;
create policy suppliers_select on public.suppliers
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists suppliers_sync_seq_trg on public.suppliers;
create trigger suppliers_sync_seq_trg
  before insert or update on public.suppliers
  for each row execute function public.bump_sync_seq();

drop trigger if exists suppliers_tombstone_trg on public.suppliers;
create trigger suppliers_tombstone_trg
  after delete on public.suppliers
  for each row execute function public.record_sync_tombstone();

create table if not exists public.purchase_orders (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  supplier_id uuid not null references public.suppliers(id) on delete restrict,
  target_node_id uuid not null references public.stock_nodes(id) on delete restrict,
  po_no text not null,
  status text not null default 'draft'
    check (status in ('draft', 'ordered', 'partially_received', 'received', 'cancelled')),
  expected_at timestamptz null,
  shipping_cost_minor bigint not null default 0 check (shipping_cost_minor >= 0),
  other_cost_minor bigint not null default 0 check (other_cost_minor >= 0),
  notes text not null default '',
  created_by uuid null references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  ordered_at timestamptz null,
  received_at timestamptz null,
  sync_seq bigint not null default 0,
  unique (org_id, po_no)
);

create index if not exists purchase_orders_org_sync_idx
  on public.purchase_orders (org_id, sync_seq);

alter table public.purchase_orders enable row level security;
revoke all on public.purchase_orders from public, anon, authenticated;
grant select on public.purchase_orders to authenticated;

drop policy if exists purchase_orders_select on public.purchase_orders;
create policy purchase_orders_select on public.purchase_orders
  for select to authenticated
  using ((select private.can_access_node(org_id, target_node_id)));

drop trigger if exists purchase_orders_sync_seq_trg on public.purchase_orders;
create trigger purchase_orders_sync_seq_trg
  before insert or update on public.purchase_orders
  for each row execute function public.bump_sync_seq();

create table if not exists public.purchase_order_lines (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  po_id uuid not null references public.purchase_orders(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete restrict,
  input_uom_id uuid null references public.product_uoms(id) on delete set null,
  ordered_base bigint not null check (ordered_base > 0),
  received_base bigint not null default 0 check (received_base >= 0),
  unit_cost_minor bigint not null default 0 check (unit_cost_minor >= 0),
  sync_seq bigint not null default 0,
  unique (po_id, product_id)
);

create index if not exists purchase_order_lines_org_sync_idx
  on public.purchase_order_lines (org_id, sync_seq);

alter table public.purchase_order_lines enable row level security;
revoke all on public.purchase_order_lines from public, anon, authenticated;
grant select on public.purchase_order_lines to authenticated;

drop policy if exists purchase_order_lines_select on public.purchase_order_lines;
create policy purchase_order_lines_select on public.purchase_order_lines
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists purchase_order_lines_sync_seq_trg on public.purchase_order_lines;
create trigger purchase_order_lines_sync_seq_trg
  before insert or update on public.purchase_order_lines
  for each row execute function public.bump_sync_seq();

-- 5. Opt-in batch/lot & expiry tracking
create table if not exists public.inventory_lots (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete restrict,
  lot_code text not null,
  manufactured_at timestamptz null,
  expires_at timestamptz null,
  supplier_id uuid null references public.suppliers(id) on delete set null,
  notes text not null default '',
  is_quarantined boolean not null default false,
  created_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  unique (org_id, product_id, lot_code)
);

create index if not exists inventory_lots_org_sync_idx
  on public.inventory_lots (org_id, sync_seq);

alter table public.inventory_lots enable row level security;
revoke all on public.inventory_lots from public, anon, authenticated;
grant select on public.inventory_lots to authenticated;

drop policy if exists inventory_lots_select on public.inventory_lots;
create policy inventory_lots_select on public.inventory_lots
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists inventory_lots_sync_seq_trg on public.inventory_lots;
create trigger inventory_lots_sync_seq_trg
  before insert or update on public.inventory_lots
  for each row execute function public.bump_sync_seq();

create table if not exists public.lot_balances (
  org_id uuid not null references public.organizations(id) on delete cascade,
  node_id uuid not null references public.stock_nodes(id) on delete cascade,
  lot_id uuid not null references public.inventory_lots(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete restrict,
  on_hand_base bigint not null default 0,
  updated_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  primary key (org_id, node_id, lot_id)
);

create index if not exists lot_balances_org_sync_idx
  on public.lot_balances (org_id, sync_seq);

alter table public.lot_balances enable row level security;
revoke all on public.lot_balances from public, anon, authenticated;
grant select on public.lot_balances to authenticated;

drop policy if exists lot_balances_select on public.lot_balances;
create policy lot_balances_select on public.lot_balances
  for select to authenticated
  using ((select private.can_access_node(org_id, node_id)));

drop trigger if exists lot_balances_sync_seq_trg on public.lot_balances;
create trigger lot_balances_sync_seq_trg
  before insert or update on public.lot_balances
  for each row execute function public.bump_sync_seq();

-- 6. Admin RPCs for reorder policies, suppliers, and purchase orders
create or replace function public.upsert_reorder_policy(
  p_org_id uuid,
  p_node_id uuid,
  p_product_id uuid,
  p_min_stock_base bigint,
  p_reorder_qty_base bigint
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_row public.node_reorder_policies%rowtype;
begin
  if v_user_id is null
     or not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
     or not private.can_access_node(p_org_id, p_node_id) then
    raise exception 'FORBIDDEN: insufficient permission to update reorder policy';
  end if;

  if coalesce(p_min_stock_base, -1) < 0 or coalesce(p_reorder_qty_base, -1) < 0 then
    raise exception 'INVALID_INPUT: min_stock_base and reorder_qty_base must be >= 0';
  end if;

  insert into public.node_reorder_policies (
    org_id, node_id, product_id, min_stock_base, reorder_qty_base, updated_at
  ) values (
    p_org_id, p_node_id, p_product_id, p_min_stock_base, p_reorder_qty_base, now()
  )
  on conflict (org_id, node_id, product_id) do update
    set min_stock_base = excluded.min_stock_base,
        reorder_qty_base = excluded.reorder_qty_base,
        updated_at = now()
  returning * into v_row;

  return to_jsonb(v_row);
end;
$$;

create or replace function public.create_supplier(
  p_org_id uuid,
  p_code text,
  p_name text,
  p_contact_name text default '',
  p_email text default '',
  p_phone text default '',
  p_address text default '',
  p_lead_time_days integer default 3
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_code text := upper(trim(coalesce(p_code, '')));
  v_name text := trim(coalesce(p_name, ''));
  v_row public.suppliers%rowtype;
begin
  if v_user_id is null
     or not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager']) then
    raise exception 'FORBIDDEN: insufficient role to create supplier';
  end if;
  if v_code = '' or v_name = '' then
    raise exception 'INVALID_INPUT: supplier code and name are required';
  end if;
  insert into public.suppliers (
    org_id, code, name, contact_name, email, phone, address, lead_time_days
  ) values (
    p_org_id, v_code, v_name,
    trim(coalesce(p_contact_name, '')),
    trim(coalesce(p_email, '')),
    trim(coalesce(p_phone, '')),
    trim(coalesce(p_address, '')),
    greatest(0, coalesce(p_lead_time_days, 3))
  ) returning * into v_row;
  return to_jsonb(v_row);
end;
$$;

create or replace function public.update_supplier(
  p_org_id uuid,
  p_supplier_id uuid,
  p_name text,
  p_contact_name text default '',
  p_email text default '',
  p_phone text default '',
  p_address text default '',
  p_lead_time_days integer default 3,
  p_is_active boolean default true
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_row public.suppliers%rowtype;
begin
  if v_user_id is null
     or not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager']) then
    raise exception 'FORBIDDEN: insufficient role to update supplier';
  end if;
  update public.suppliers
  set
    name = coalesce(nullif(trim(p_name), ''), name),
    contact_name = trim(coalesce(p_contact_name, contact_name)),
    email = trim(coalesce(p_email, email)),
    phone = trim(coalesce(p_phone, phone)),
    address = trim(coalesce(p_address, address)),
    lead_time_days = greatest(0, coalesce(p_lead_time_days, lead_time_days)),
    is_active = coalesce(p_is_active, is_active)
  where id = p_supplier_id and org_id = p_org_id
  returning * into v_row;

  if not found then
    raise exception 'NOT_FOUND: supplier not found';
  end if;
  return to_jsonb(v_row);
end;
$$;

create or replace function public.create_purchase_order(
  p_org_id uuid,
  p_supplier_id uuid,
  p_target_node_id uuid,
  p_lines jsonb,
  p_expected_at timestamptz default null,
  p_shipping_cost_minor bigint default 0,
  p_other_cost_minor bigint default 0,
  p_notes text default '',
  p_status text default 'ordered'
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_po_id uuid := gen_random_uuid();
  v_po_no text;
  v_status text := case when p_status in ('draft', 'ordered') then p_status else 'ordered' end;
  v_po public.purchase_orders%rowtype;
  v_line jsonb;
  v_prod_id uuid;
  v_uom_id uuid;
  v_ordered_base bigint;
  v_unit_cost bigint;
  v_lines_out jsonb;
begin
  if v_user_id is null
     or not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
     or not private.can_access_node(p_org_id, p_target_node_id) then
    raise exception 'FORBIDDEN: insufficient permission to create purchase order';
  end if;

  if not exists (select 1 from public.suppliers where id = p_supplier_id and org_id = p_org_id and is_active = true) then
    raise exception 'SUPPLIER_NOT_FOUND: active supplier not found';
  end if;
  if not private.is_physical_org_node(p_org_id, p_target_node_id) then
    raise exception 'INVALID_NODE: target_node_id must be an active physical node';
  end if;
  if jsonb_typeof(p_lines) <> 'array' or jsonb_array_length(p_lines) = 0 then
    raise exception 'INVALID_PAYLOAD: purchase order requires at least one line';
  end if;

  v_po_no := 'PO-' || to_char(now() at time zone 'utc', 'YYYYMMDD') || '-' || upper(left(replace(v_po_id::text, '-', ''), 6));

  insert into public.purchase_orders (
    id, org_id, supplier_id, target_node_id, po_no, status,
    expected_at, shipping_cost_minor, other_cost_minor, notes,
    created_by, ordered_at
  ) values (
    v_po_id, p_org_id, p_supplier_id, p_target_node_id, v_po_no, v_status,
    p_expected_at, greatest(0, coalesce(p_shipping_cost_minor, 0)),
    greatest(0, coalesce(p_other_cost_minor, 0)), trim(coalesce(p_notes, '')),
    v_user_id, case when v_status = 'ordered' then now() else null end
  ) returning * into v_po;

  for v_line in select * from jsonb_array_elements(p_lines) loop
    v_prod_id := (v_line ->> 'product_id')::uuid;
    v_uom_id := nullif(v_line ->> 'input_uom_id', '')::uuid;
    v_ordered_base := coalesce((v_line ->> 'ordered_base')::bigint, 0);
    v_unit_cost := greatest(0, coalesce((v_line ->> 'unit_cost_minor')::bigint, 0));
    if v_ordered_base <= 0 then
      raise exception 'INVALID_QTY: ordered_base must be > 0';
    end if;
    insert into public.purchase_order_lines (
      org_id, po_id, product_id, input_uom_id, ordered_base, received_base, unit_cost_minor
    ) values (
      p_org_id, v_po_id, v_prod_id, v_uom_id, v_ordered_base, 0, v_unit_cost
    );
  end loop;

  select coalesce(jsonb_agg(to_jsonb(l)), '[]'::jsonb) into v_lines_out
  from public.purchase_order_lines l
  where l.po_id = v_po_id and l.org_id = p_org_id;

  return to_jsonb(v_po) || jsonb_build_object('lines', v_lines_out);
end;
$$;

create or replace function public.update_purchase_order_status(
  p_org_id uuid,
  p_po_id uuid,
  p_status text
)
returns jsonb
language plpgsql
security definer
volatile
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_po public.purchase_orders%rowtype;
begin
  if v_user_id is null
     or not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager']) then
    raise exception 'FORBIDDEN: insufficient role to update purchase order status';
  end if;

  select * into v_po from public.purchase_orders
  where id = p_po_id and org_id = p_org_id for update;
  if not found then
    raise exception 'PO_NOT_FOUND: purchase order not found';
  end if;
  if not private.can_access_node(p_org_id, v_po.target_node_id) then
    raise exception 'FORBIDDEN: target node is outside caller scope';
  end if;
  if p_status not in ('ordered', 'cancelled') then
    raise exception 'INVALID_STATUS: can only transition to ordered or cancelled directly';
  end if;
  if p_status = 'ordered' and v_po.status <> 'draft' then
    raise exception 'INVALID_STATE: only draft POs can be marked ordered';
  end if;
  if p_status = 'cancelled' and v_po.status not in ('draft', 'ordered') then
    raise exception 'INVALID_STATE: cannot cancel a PO after receiving has started';
  end if;

  update public.purchase_orders
  set status = p_status,
      ordered_at = case when p_status = 'ordered' then coalesce(ordered_at, now()) else ordered_at end
  where id = p_po_id and org_id = p_org_id
  returning * into v_po;

  return to_jsonb(v_po);
end;
$$;

-- 7. Sync event handlers: stocktake_commit, po_receive, lot_quarantine
create or replace function private.apply_stocktake_commit(
  p_org_id uuid,
  p_user_id uuid,
  p_device_id text,
  p_idem_key uuid,
  p_occurred_at timestamptz,
  p_payload jsonb,
  p_adjustment_id uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_node_id uuid := (p_payload ->> 'node_id')::uuid;
  v_session_id uuid := coalesce(nullif(p_payload ->> 'session_id', '')::uuid, gen_random_uuid());
  v_session_no text := coalesce(nullif(trim(p_payload ->> 'session_no'), ''), 'STK-' || upper(left(replace(v_session_id::text, '-', ''), 8)));
  v_line jsonb;
  v_prod_id uuid;
  v_counted bigint;
  v_expected bigint;
  v_variance bigint;
  v_unit_cost bigint;
begin
  if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
     or not private.can_access_node(p_org_id, v_node_id) then
    raise exception 'FORBIDDEN: insufficient permission to commit stocktake';
  end if;
  if not private.is_physical_org_node(p_org_id, v_node_id) then
    raise exception 'INVALID_NODE: stocktake node must be active physical node';
  end if;
  if jsonb_typeof(p_payload -> 'lines') <> 'array' or jsonb_array_length(p_payload -> 'lines') = 0 then
    raise exception 'INVALID_PAYLOAD: stocktake_commit requires at least one line';
  end if;

  insert into public.stocktake_sessions (
    id, org_id, node_id, session_no, status, notes,
    created_by, committed_by, started_at, committed_at
  ) values (
    v_session_id, p_org_id, v_node_id, v_session_no, 'committed',
    trim(coalesce(p_payload ->> 'notes', '')),
    p_user_id, p_user_id, p_occurred_at, p_occurred_at
  );

  for v_line in
    select elem from jsonb_array_elements(p_payload -> 'lines') as elem
    order by coalesce(elem ->> 'product_id', '')
  loop
    v_prod_id := (v_line ->> 'product_id')::uuid;
    v_counted := coalesce((v_line ->> 'counted_base')::bigint, 0);
    if v_counted < 0 then
      raise exception 'INVALID_COUNT: counted_base must be >= 0';
    end if;

    select coalesce(on_hand_base, 0) into v_expected
    from public.stock_balances
    where org_id = p_org_id and node_id = v_node_id and product_id = v_prod_id;
    v_expected := coalesce(v_expected, 0);

    select coalesce(cost_minor, 0) into v_unit_cost
    from public.products
    where id = v_prod_id and org_id = p_org_id;

    v_variance := v_counted - v_expected;

    insert into public.stocktake_lines (
      org_id, session_id, product_id, expected_base, counted_base, variance_base, unit_cost_minor
    ) values (
      p_org_id, v_session_id, v_prod_id, v_expected, v_counted, v_variance, coalesce(v_unit_cost, 0)
    );

    if v_variance > 0 then
      perform private.post_double_entry_movement(
        p_org_id => p_org_id,
        p_from_node_id => p_adjustment_id,
        p_to_node_id => v_node_id,
        p_product_id => v_prod_id,
        p_qty_base => v_variance,
        p_reason => 'adjustment',
        p_idempotency_key => p_idem_key,
        p_reference_type => 'stocktake',
        p_reference_id => v_session_id,
        p_created_by => p_user_id,
        p_device_id => p_device_id,
        p_occurred_at => p_occurred_at,
        p_note => 'Stocktake ' || v_session_no
      );
    elsif v_variance < 0 then
      perform private.post_double_entry_movement(
        p_org_id => p_org_id,
        p_from_node_id => v_node_id,
        p_to_node_id => p_adjustment_id,
        p_product_id => v_prod_id,
        p_qty_base => abs(v_variance),
        p_reason => 'adjustment',
        p_idempotency_key => p_idem_key,
        p_reference_type => 'stocktake',
        p_reference_id => v_session_id,
        p_created_by => p_user_id,
        p_device_id => p_device_id,
        p_occurred_at => p_occurred_at,
        p_record_negative_discrepancy => false,
        p_note => 'Stocktake ' || v_session_no
      );
    end if;

    if v_variance <> 0 then
      insert into public.stock_discrepancies (
        org_id, node_id, product_id, discrepancy_type,
        expected_base, actual_base, variance_base, reference_type, reference_id
      ) values (
        p_org_id, v_node_id, v_prod_id, 'stocktake_variance',
        v_expected, v_counted, v_variance, 'stocktake', v_session_id
      );
    end if;
  end loop;
end;
$$;

create or replace function private.apply_po_receive(
  p_org_id uuid,
  p_user_id uuid,
  p_device_id text,
  p_idem_key uuid,
  p_occurred_at timestamptz,
  p_payload jsonb,
  p_supplier_id uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_po_id uuid := (p_payload ->> 'po_id')::uuid;
  v_po public.purchase_orders%rowtype;
  v_line jsonb;
  v_po_line public.purchase_order_lines%rowtype;
  v_prod_id uuid;
  v_recv_base bigint;
  v_lot_code text;
  v_expires_at timestamptz;
  v_lot_id uuid;
  v_all_received boolean;
begin
  select * into v_po from public.purchase_orders
  where id = v_po_id and org_id = p_org_id for update;
  if not found then
    raise exception 'PO_NOT_FOUND: purchase order % not found', v_po_id;
  end if;
  if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
     or not private.can_access_node(p_org_id, v_po.target_node_id) then
    raise exception 'FORBIDDEN: insufficient permission to receive PO';
  end if;
  if v_po.status not in ('ordered', 'partially_received') then
    raise exception 'INVALID_PO_STATE: PO % has status %', v_po_id, v_po.status;
  end if;
  if jsonb_typeof(p_payload -> 'lines') <> 'array' or jsonb_array_length(p_payload -> 'lines') = 0 then
    raise exception 'INVALID_PAYLOAD: po_receive requires at least one line';
  end if;

  for v_line in
    select elem from jsonb_array_elements(p_payload -> 'lines') as elem
    order by coalesce(elem ->> 'product_id', '')
  loop
    v_prod_id := (v_line ->> 'product_id')::uuid;
    v_recv_base := coalesce((v_line ->> 'received_base')::bigint, 0);
    if v_recv_base <= 0 then
      continue;
    end if;

    select * into v_po_line from public.purchase_order_lines
    where po_id = v_po_id and org_id = p_org_id and product_id = v_prod_id
    for update;
    if not found then
      raise exception 'PO_LINE_NOT_FOUND: product % not on PO %', v_prod_id, v_po_id;
    end if;

    perform private.post_double_entry_movement(
      p_org_id => p_org_id,
      p_from_node_id => p_supplier_id,
      p_to_node_id => v_po.target_node_id,
      p_product_id => v_prod_id,
      p_qty_base => v_recv_base,
      p_reason => 'receive',
      p_idempotency_key => p_idem_key,
      p_reference_type => 'purchase_order',
      p_reference_id => v_po_id,
      p_created_by => p_user_id,
      p_device_id => p_device_id,
      p_occurred_at => p_occurred_at,
      p_note => 'GRN ' || v_po.po_no
    );

    update public.purchase_order_lines
    set received_base = received_base + v_recv_base
    where id = v_po_line.id;

    v_lot_code := nullif(trim(coalesce(v_line ->> 'lot_code', '')), '');
    v_expires_at := nullif(v_line ->> 'expires_at', '')::timestamptz;
    if v_lot_code is not null then
      insert into public.inventory_lots (
        org_id, product_id, lot_code, expires_at, supplier_id
      ) values (
        p_org_id, v_prod_id, upper(v_lot_code), v_expires_at, v_po.supplier_id
      )
      on conflict (org_id, product_id, lot_code) do update
        set expires_at = coalesce(excluded.expires_at, public.inventory_lots.expires_at)
      returning id into v_lot_id;

      insert into public.lot_balances (
        org_id, node_id, lot_id, product_id, on_hand_base, updated_at
      ) values (
        p_org_id, v_po.target_node_id, v_lot_id, v_prod_id, v_recv_base, now()
      )
      on conflict (org_id, node_id, lot_id) do update
        set on_hand_base = public.lot_balances.on_hand_base + excluded.on_hand_base,
            updated_at = now();
    end if;
  end loop;

  select bool_and(received_base >= ordered_base) into v_all_received
  from public.purchase_order_lines
  where po_id = v_po_id and org_id = p_org_id;

  update public.purchase_orders
  set status = case when coalesce(v_all_received, false) then 'received' else 'partially_received' end,
      received_at = case when coalesce(v_all_received, false) then p_occurred_at else received_at end
  where id = v_po_id and org_id = p_org_id;
end;
$$;

create or replace function private.apply_lot_quarantine(
  p_org_id uuid,
  p_user_id uuid,
  p_device_id text,
  p_idem_key uuid,
  p_occurred_at timestamptz,
  p_payload jsonb,
  p_quarantine_id uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_node_id uuid := (p_payload ->> 'node_id')::uuid;
  v_lot_id uuid := (p_payload ->> 'lot_id')::uuid;
  v_bal public.lot_balances%rowtype;
  v_lot public.inventory_lots%rowtype;
begin
  if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
     or not private.can_access_node(p_org_id, v_node_id) then
    raise exception 'FORBIDDEN: insufficient permission to quarantine lot';
  end if;

  select * into v_lot from public.inventory_lots
  where id = v_lot_id and org_id = p_org_id for update;
  if not found then
    raise exception 'LOT_NOT_FOUND: lot % not found', v_lot_id;
  end if;

  select * into v_bal from public.lot_balances
  where org_id = p_org_id and node_id = v_node_id and lot_id = v_lot_id
  for update;

  if found and v_bal.on_hand_base > 0 then
    perform private.post_double_entry_movement(
      p_org_id => p_org_id,
      p_from_node_id => v_node_id,
      p_to_node_id => p_quarantine_id,
      p_product_id => v_lot.product_id,
      p_qty_base => v_bal.on_hand_base,
      p_reason => 'adjustment',
      p_idempotency_key => p_idem_key,
      p_reference_type => 'lot_quarantine',
      p_reference_id => v_lot_id,
      p_created_by => p_user_id,
      p_device_id => p_device_id,
      p_occurred_at => p_occurred_at,
      p_note => coalesce(nullif(trim(p_payload ->> 'note'), ''), 'Quarantined lot ' || v_lot.lot_code)
    );

    update public.lot_balances
    set on_hand_base = 0, updated_at = now()
    where org_id = p_org_id and node_id = v_node_id and lot_id = v_lot_id;
  end if;

  update public.inventory_lots
  set is_quarantined = true
  where id = v_lot_id and org_id = p_org_id;
end;
$$;

revoke execute on function private.apply_stocktake_commit(uuid, uuid, text, uuid, timestamptz, jsonb, uuid) from public, anon, authenticated;
revoke execute on function private.apply_po_receive(uuid, uuid, text, uuid, timestamptz, jsonb, uuid) from public, anon, authenticated;
revoke execute on function private.apply_lot_quarantine(uuid, uuid, text, uuid, timestamptz, jsonb, uuid) from public, anon, authenticated;

-- 8. Update sync_push_batch to dispatch stocktake_commit, po_receive, and lot_quarantine
--    (wraps Milestone 4 logic cleanly via helper dispatch)
create or replace function private.dispatch_warehouse_ops_event(
  p_org_id uuid,
  p_user_id uuid,
  p_device_id text,
  p_idem_key uuid,
  p_event_type text,
  p_occurred_at timestamptz,
  p_payload jsonb,
  p_supplier_id uuid,
  p_quarantine_id uuid,
  p_adjustment_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_event_type = 'stocktake_commit' then
    perform private.apply_stocktake_commit(
      p_org_id, p_user_id, p_device_id, p_idem_key, p_occurred_at, p_payload, p_adjustment_id
    );
    return true;
  elsif p_event_type = 'po_receive' then
    perform private.apply_po_receive(
      p_org_id, p_user_id, p_device_id, p_idem_key, p_occurred_at, p_payload, p_supplier_id
    );
    return true;
  elsif p_event_type = 'lot_quarantine' then
    perform private.apply_lot_quarantine(
      p_org_id, p_user_id, p_device_id, p_idem_key, p_occurred_at, p_payload, p_quarantine_id
    );
    return true;
  end if;
  return false;
end;
$$;

revoke execute on function private.dispatch_warehouse_ops_event(uuid, uuid, text, uuid, text, timestamptz, jsonb, uuid, uuid, uuid) from public, anon, authenticated;

-- Re-create sync_push_batch with warehouse ops dispatch in the fallback branch
create or replace function public.sync_push_batch(
  p_org_id uuid,
  p_device_id text,
  p_events jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_device_id text := nullif(trim(coalesce(p_device_id, '')), '');
  v_results jsonb := '[]'::jsonb;
  v_event jsonb;
  v_raw_key text;
  v_idem_key uuid;
  v_event_type text;
  v_occurred_at timestamptz;
  v_payload jsonb;
  v_existing record;
  v_line jsonb;
  v_line_id uuid;
  v_prod_id uuid;
  v_uom_id uuid;
  v_seen_products uuid[];
  v_expected_line_count int;
  v_qty_base bigint;
  v_can_override_price boolean;
  v_supplier_id uuid;
  v_customer_id uuid;
  v_transit_id uuid;
  v_quarantine_id uuid;
  v_adjustment_id uuid;
  v_from_node_id uuid;
  v_to_node_id uuid;
  v_target_node_id uuid;
  v_transfer record;
  v_transfer_id uuid;
  v_transfer_line record;
  v_has_variance boolean;
  v_received_base bigint;
  v_damaged_base bigint;
  v_shortage_base bigint;
  v_terminal record;
  v_orig_sale record;
  v_orig_sale_id uuid;
  v_sold_base bigint;
  v_returned_base bigint;
  v_total_sold_base bigint;
  v_total_returned_base bigint;
  v_adj_reason text;
  v_delta_base bigint;
  v_seq bigint;
  v_handled boolean;
begin
  if v_user_id is null or not private.is_org_member(p_org_id) then
    raise exception 'FORBIDDEN: caller is not a member of org %', p_org_id;
  end if;
  if v_device_id is null or char_length(v_device_id) > 128 then
    raise exception 'INVALID_DEVICE_ID: device_id must be 1 to 128 characters';
  end if;
  if jsonb_typeof(p_events) <> 'array' then
    raise exception 'INVALID_PAYLOAD: p_events must be a JSON array';
  end if;
  if jsonb_array_length(p_events) > 200 then
    raise exception 'BATCH_TOO_LARGE: max 200 events per batch';
  end if;

  perform pg_advisory_xact_lock_shared(hashtextextended('gx_sync_org:' || p_org_id::text, 0));

  v_can_override_price := private.has_org_role(
    p_org_id,
    array['owner', 'admin', 'warehouse_manager', 'location_manager']
  );

  v_supplier_id := private.get_system_node_id(p_org_id, 'supplier');
  v_customer_id := private.get_system_node_id(p_org_id, 'customer');
  v_transit_id := private.get_system_node_id(p_org_id, 'in_transit');
  v_quarantine_id := private.get_system_node_id(p_org_id, 'quarantine');
  v_adjustment_id := private.get_system_node_id(p_org_id, 'adjustment');

  for v_event in select * from jsonb_array_elements(p_events) loop
    v_raw_key := v_event ->> 'idempotency_key';

    begin
      if v_raw_key is null or trim(v_raw_key) = '' then
        raise exception 'INVALID_IDEMPOTENCY_KEY: idempotency_key is required';
      end if;

      v_idem_key := v_raw_key::uuid;
      v_event_type := v_event ->> 'event_type';
      v_occurred_at := coalesce((v_event ->> 'occurred_at')::timestamptz, now());
      v_payload := coalesce(v_event -> 'payload', '{}'::jsonb);

      perform pg_advisory_xact_lock(
        hashtextextended(p_org_id::text || ':' || v_idem_key::text, 0)
      );

      select result_status, result_payload into v_existing
      from public.processed_events
      where org_id = p_org_id and idempotency_key = v_idem_key;

      if found then
        v_results := v_results || jsonb_build_array(
          jsonb_build_object(
            'idempotency_key', v_idem_key,
            'status', 'duplicate',
            'result_payload', v_existing.result_payload
          )
        );
        continue;
      end if;

      v_handled := private.dispatch_warehouse_ops_event(
        p_org_id, v_user_id, v_device_id, v_idem_key, v_event_type,
        v_occurred_at, v_payload, v_supplier_id, v_quarantine_id, v_adjustment_id
      );

      if v_handled then
        null;
      elsif v_event_type = 'receive_stock' then
        v_target_node_id := (v_payload ->> 'target_node_id')::uuid;
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or not private.can_access_node(p_org_id, v_target_node_id) then
          raise exception 'FORBIDDEN: insufficient permission to receive stock at target node';
        end if;
        if not private.is_physical_org_node(p_org_id, v_target_node_id) then
          raise exception 'INVALID_NODE: target_node_id must be an active physical node';
        end if;
        if jsonb_typeof(v_payload -> 'lines') <> 'array' or jsonb_array_length(v_payload -> 'lines') = 0 then
          raise exception 'INVALID_PAYLOAD: receive_stock requires at least one line';
        end if;
        if jsonb_array_length(v_payload -> 'lines') > 500 then
          raise exception 'LINES_TOO_LARGE: max 500 lines per event';
        end if;
        for v_line in
          select elem from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          v_uom_id := nullif(v_line ->> 'input_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id, v_prod_id, v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint, true
          );
          perform private.post_double_entry_movement(
            p_org_id => p_org_id, p_from_node_id => v_supplier_id, p_to_node_id => v_target_node_id,
            p_product_id => v_prod_id, p_qty_base => v_qty_base, p_reason => 'receive',
            p_idempotency_key => v_idem_key, p_input_uom_id => v_uom_id,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'receive',
            p_reference_id => nullif(v_payload ->> 'reference_id', '')::uuid,
            p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at
          );
        end loop;

      elsif v_event_type = 'transfer_request' then
        v_from_node_id := (v_payload ->> 'from_node_id')::uuid;
        v_to_node_id := (v_payload ->> 'to_node_id')::uuid;
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or not private.can_access_node(p_org_id, v_to_node_id) then
          raise exception 'FORBIDDEN: insufficient permission to request transfer';
        end if;
        if not private.is_physical_org_node(p_org_id, v_from_node_id)
           or not private.is_physical_org_node(p_org_id, v_to_node_id) then
          raise exception 'INVALID_NODE: transfer nodes must be active physical nodes';
        end if;
        if jsonb_typeof(v_payload -> 'lines') <> 'array' or jsonb_array_length(v_payload -> 'lines') = 0 then
          raise exception 'INVALID_PAYLOAD: transfer_request requires at least one line';
        end if;
        if jsonb_array_length(v_payload -> 'lines') > 500 then
          raise exception 'LINES_TOO_LARGE: max 500 lines per event';
        end if;
        v_transfer_id := coalesce(nullif(v_payload ->> 'transfer_id', '')::uuid, gen_random_uuid());
        insert into public.stock_transfers (
          id, org_id, transfer_no, from_node_id, to_node_id, status, notes, requested_by
        ) values (
          v_transfer_id, p_org_id,
          coalesce(nullif(v_payload ->> 'transfer_no', ''), 'REQ-' || left(replace(v_transfer_id::text, '-', ''), 12)),
          v_from_node_id, v_to_node_id, 'requested', v_payload ->> 'notes', v_user_id
        );
        v_seen_products := array[]::uuid[];
        for v_line in
          select elem from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          if v_prod_id = any(v_seen_products) then
            raise exception 'DUPLICATE_TRANSFER_LINE: duplicate product % in request', v_prod_id;
          end if;
          v_seen_products := array_append(v_seen_products, v_prod_id);
          v_uom_id := nullif(v_line ->> 'input_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id, v_prod_id, v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint, true
          );
          v_line_id := coalesce(nullif(v_line ->> 'line_id', '')::uuid, gen_random_uuid());
          insert into public.stock_transfer_lines (
            id, org_id, transfer_id, product_id, input_uom_id, requested_base, dispatched_base
          ) values (v_line_id, p_org_id, v_transfer_id, v_prod_id, v_uom_id, v_qty_base, 0);
        end loop;

      elsif v_event_type = 'transfer_cancel' then
        v_transfer_id := (v_payload ->> 'transfer_id')::uuid;
        select * into v_transfer from public.stock_transfers
        where id = v_transfer_id and org_id = p_org_id for update;
        if v_transfer is null then
          raise exception 'TRANSFER_NOT_FOUND: transfer % not found', v_transfer_id;
        end if;
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or (not private.can_access_node(p_org_id, v_transfer.from_node_id)
               and not private.can_access_node(p_org_id, v_transfer.to_node_id)) then
          raise exception 'FORBIDDEN: insufficient permission to cancel transfer';
        end if;
        if v_transfer.status not in ('draft', 'requested') then
          raise exception 'INVALID_TRANSFER_STATE: only draft or requested transfers can be cancelled';
        end if;
        update public.stock_transfers
        set status = 'cancelled', notes = coalesce(nullif(v_payload ->> 'reason', ''), notes)
        where id = v_transfer_id and org_id = p_org_id;

      elsif v_event_type = 'transfer_dispatch' then
        v_from_node_id := (v_payload ->> 'from_node_id')::uuid;
        v_to_node_id := (v_payload ->> 'to_node_id')::uuid;
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or not private.can_access_node(p_org_id, v_from_node_id) then
          raise exception 'FORBIDDEN: insufficient permission to dispatch transfer';
        end if;
        if not private.is_physical_org_node(p_org_id, v_from_node_id)
           or not private.is_physical_org_node(p_org_id, v_to_node_id) then
          raise exception 'INVALID_NODE: transfer nodes must be active physical nodes';
        end if;
        if jsonb_typeof(v_payload -> 'lines') <> 'array' or jsonb_array_length(v_payload -> 'lines') = 0 then
          raise exception 'INVALID_PAYLOAD: transfer_dispatch requires at least one line';
        end if;
        if jsonb_array_length(v_payload -> 'lines') > 500 then
          raise exception 'LINES_TOO_LARGE: max 500 lines per event';
        end if;
        v_transfer_id := coalesce(nullif(v_payload ->> 'transfer_id', '')::uuid, gen_random_uuid());
        select * into v_transfer from public.stock_transfers where id = v_transfer_id for update;
        if found then
          if v_transfer.org_id <> p_org_id or v_transfer.status not in ('draft', 'requested') then
            raise exception 'INVALID_TRANSFER_STATE: transfer % cannot be dispatched', v_transfer_id;
          end if;
          if v_transfer.from_node_id <> v_from_node_id or v_transfer.to_node_id <> v_to_node_id then
            raise exception 'TRANSFER_NODE_MISMATCH: dispatch nodes must match transfer %', v_transfer_id;
          end if;
          update public.stock_transfers
          set status = 'dispatched', dispatched_by = v_user_id, dispatched_at = v_occurred_at,
              notes = coalesce(v_payload ->> 'notes', notes)
          where id = v_transfer_id;
        else
          insert into public.stock_transfers (
            id, org_id, transfer_no, from_node_id, to_node_id, status, notes, dispatched_by, dispatched_at
          ) values (
            v_transfer_id, p_org_id,
            coalesce(nullif(v_payload ->> 'transfer_no', ''), 'TRF-' || left(replace(v_transfer_id::text, '-', ''), 12)),
            v_from_node_id, v_to_node_id, 'dispatched', v_payload ->> 'notes', v_user_id, v_occurred_at
          );
        end if;
        v_seen_products := array[]::uuid[];
        for v_line in
          select elem from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          if v_prod_id = any(v_seen_products) then
            raise exception 'DUPLICATE_TRANSFER_LINE: duplicate product % in dispatch', v_prod_id;
          end if;
          v_seen_products := array_append(v_seen_products, v_prod_id);
          v_uom_id := nullif(v_line ->> 'input_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id, v_prod_id, v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint, true
          );
          v_line_id := coalesce(nullif(v_line ->> 'line_id', '')::uuid, gen_random_uuid());
          insert into public.stock_transfer_lines (
            id, org_id, transfer_id, product_id, input_uom_id, requested_base, dispatched_base
          ) values (
            v_line_id, p_org_id, v_transfer_id, v_prod_id, v_uom_id,
            coalesce(nullif(v_line ->> 'requested_base', '')::bigint, v_qty_base), v_qty_base
          )
          on conflict (transfer_id, product_id) do update
            set dispatched_base = excluded.dispatched_base,
                input_uom_id = coalesce(excluded.input_uom_id, public.stock_transfer_lines.input_uom_id);
          perform private.post_double_entry_movement(
            p_org_id => p_org_id, p_from_node_id => v_from_node_id, p_to_node_id => v_transit_id,
            p_product_id => v_prod_id, p_qty_base => v_qty_base, p_reason => 'transfer_dispatch',
            p_idempotency_key => v_idem_key, p_input_uom_id => v_uom_id,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'stock_transfer', p_reference_id => v_transfer_id,
            p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at,
            p_enforce_non_negative => true
          );
        end loop;

      elsif v_event_type = 'transfer_receive' then
        v_transfer_id := (v_payload ->> 'transfer_id')::uuid;
        select * into v_transfer from public.stock_transfers
        where id = v_transfer_id and org_id = p_org_id for update;
        if v_transfer is null then
          raise exception 'TRANSFER_NOT_FOUND: transfer % not found', v_transfer_id;
        end if;
        if v_transfer.status <> 'dispatched' then
          raise exception 'INVALID_TRANSFER_STATE: transfer % has status %', v_transfer_id, v_transfer.status;
        end if;
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or not private.can_access_node(p_org_id, v_transfer.to_node_id) then
          raise exception 'FORBIDDEN: insufficient permission to receive transfer';
        end if;
        if jsonb_typeof(v_payload -> 'lines') <> 'array' or jsonb_array_length(v_payload -> 'lines') = 0 then
          raise exception 'INVALID_PAYLOAD: transfer_receive requires at least one line';
        end if;
        if jsonb_array_length(v_payload -> 'lines') > 500 then
          raise exception 'LINES_TOO_LARGE: max 500 lines per event';
        end if;
        v_has_variance := false;
        v_seen_products := array[]::uuid[];
        for v_line in
          select elem from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          if v_prod_id = any(v_seen_products) then
            raise exception 'DUPLICATE_TRANSFER_LINE: duplicate product % in receive payload', v_prod_id;
          end if;
          v_seen_products := array_append(v_seen_products, v_prod_id);
          select * into v_transfer_line from public.stock_transfer_lines
          where transfer_id = v_transfer_id and org_id = p_org_id and product_id = v_prod_id
          for update;
          if v_transfer_line is null then
            raise exception 'TRANSFER_LINE_NOT_FOUND: product % not on transfer %', v_prod_id, v_transfer_id;
          end if;
          v_received_base := coalesce((v_line ->> 'received_base')::bigint, 0);
          v_damaged_base := coalesce((v_line ->> 'damaged_base')::bigint, 0);
          if v_received_base < 0 or v_damaged_base < 0
             or (v_received_base + v_damaged_base) > v_transfer_line.dispatched_base then
            raise exception 'INVALID_RECEIVE_QTY: received (%) + damaged (%) exceeds dispatched (%)',
              v_received_base, v_damaged_base, v_transfer_line.dispatched_base;
          end if;
          v_shortage_base := v_transfer_line.dispatched_base - v_received_base - v_damaged_base;
          if v_received_base > 0 then
            perform private.post_double_entry_movement(
              p_org_id => p_org_id, p_from_node_id => v_transit_id, p_to_node_id => v_transfer.to_node_id,
              p_product_id => v_transfer_line.product_id, p_qty_base => v_received_base,
              p_reason => 'transfer_receive', p_idempotency_key => v_idem_key,
              p_reference_type => 'stock_transfer', p_reference_id => v_transfer_id,
              p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at
            );
          end if;
          if v_damaged_base > 0 then
            v_has_variance := true;
            perform private.post_double_entry_movement(
              p_org_id => p_org_id, p_from_node_id => v_transit_id, p_to_node_id => v_quarantine_id,
              p_product_id => v_transfer_line.product_id, p_qty_base => v_damaged_base,
              p_reason => 'transfer_damage', p_idempotency_key => v_idem_key,
              p_reference_type => 'stock_transfer', p_reference_id => v_transfer_id,
              p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at
            );
            insert into public.stock_discrepancies (
              org_id, node_id, product_id, discrepancy_type,
              expected_base, actual_base, variance_base, reference_type, reference_id
            ) values (
              p_org_id, v_transfer.to_node_id, v_transfer_line.product_id, 'transfer_damage',
              v_transfer_line.dispatched_base, v_received_base, -v_damaged_base, 'stock_transfer', v_transfer_id
            );
          end if;
          if v_shortage_base > 0 then
            v_has_variance := true;
            perform private.post_double_entry_movement(
              p_org_id => p_org_id, p_from_node_id => v_transit_id, p_to_node_id => v_adjustment_id,
              p_product_id => v_transfer_line.product_id, p_qty_base => v_shortage_base,
              p_reason => 'transfer_shortage', p_idempotency_key => v_idem_key,
              p_reference_type => 'stock_transfer', p_reference_id => v_transfer_id,
              p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at
            );
            insert into public.stock_discrepancies (
              org_id, node_id, product_id, discrepancy_type,
              expected_base, actual_base, variance_base, reference_type, reference_id
            ) values (
              p_org_id, v_transfer.to_node_id, v_transfer_line.product_id, 'transfer_shortage',
              v_transfer_line.dispatched_base, v_received_base, -v_shortage_base, 'stock_transfer', v_transfer_id
            );
          end if;
          update public.stock_transfer_lines
          set received_base = v_received_base, damaged_base = v_damaged_base
          where id = v_transfer_line.id;
        end loop;
        select count(*) into v_expected_line_count
        from public.stock_transfer_lines
        where transfer_id = v_transfer_id and org_id = p_org_id and dispatched_base > 0;
        if (
          select count(*) from public.stock_transfer_lines
          where transfer_id = v_transfer_id and org_id = p_org_id and dispatched_base > 0
            and product_id = any(v_seen_products)
        ) <> v_expected_line_count then
          raise exception 'INCOMPLETE_TRANSFER_RECEIVE: missing one or more dispatched lines on transfer %', v_transfer_id;
        end if;
        update public.stock_transfers
        set status = case when v_has_variance then 'partially_received' else 'received' end,
            received_by = v_user_id, received_at = v_occurred_at
        where id = v_transfer_id;

      elsif v_event_type = 'direct_transfer' then
        v_from_node_id := (v_payload ->> 'from_node_id')::uuid;
        v_to_node_id := (v_payload ->> 'to_node_id')::uuid;
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or not private.can_access_node(p_org_id, v_from_node_id)
           or not private.can_access_node(p_org_id, v_to_node_id) then
          raise exception 'FORBIDDEN: insufficient permission for direct transfer';
        end if;
        if not private.is_physical_org_node(p_org_id, v_from_node_id)
           or not private.is_physical_org_node(p_org_id, v_to_node_id) then
          raise exception 'INVALID_NODE: direct transfer nodes must be active physical nodes';
        end if;
        if jsonb_typeof(v_payload -> 'lines') <> 'array' or jsonb_array_length(v_payload -> 'lines') = 0 then
          raise exception 'INVALID_PAYLOAD: direct_transfer requires at least one line';
        end if;
        if jsonb_array_length(v_payload -> 'lines') > 500 then
          raise exception 'LINES_TOO_LARGE: max 500 lines per event';
        end if;
        for v_line in
          select elem from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          v_uom_id := nullif(v_line ->> 'input_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id, v_prod_id, v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint, true
          );
          perform private.post_double_entry_movement(
            p_org_id => p_org_id, p_from_node_id => v_from_node_id, p_to_node_id => v_to_node_id,
            p_product_id => v_prod_id, p_qty_base => v_qty_base, p_reason => 'direct_transfer',
            p_idempotency_key => v_idem_key, p_input_uom_id => v_uom_id,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'direct_transfer',
            p_reference_id => nullif(v_payload ->> 'transfer_id', '')::uuid,
            p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at,
            p_enforce_non_negative => true
          );
        end loop;

      elsif v_event_type = 'pos_sale' then
        perform private.apply_commercial_pos_sale(
          p_org_id, v_user_id, v_device_id, v_idem_key, v_occurred_at,
          v_payload, v_can_override_price, v_customer_id
        );

      elsif v_event_type = 'pos_return' then
        if jsonb_typeof(v_payload -> 'lines') <> 'array' or jsonb_array_length(v_payload -> 'lines') = 0 then
          raise exception 'INVALID_PAYLOAD: pos_return requires at least one line';
        end if;
        if jsonb_array_length(v_payload -> 'lines') > 500 then
          raise exception 'LINES_TOO_LARGE: max 500 lines per event';
        end if;
        select * into v_terminal from public.pos_terminals
        where id = (v_payload ->> 'pos_terminal_id')::uuid and org_id = p_org_id;
        if v_terminal is null then
          raise exception 'POS_NOT_FOUND: POS terminal not found';
        end if;
        if not private.can_access_node(p_org_id, v_terminal.stock_node_id) then
          raise exception 'FORBIDDEN: user cannot post return at POS stock node';
        end if;
        v_orig_sale_id := nullif(v_payload ->> 'original_sale_id', '')::uuid;
        if v_orig_sale_id is null then
          if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager']) then
            raise exception 'FORBIDDEN: cashiers must link returns to an original sale';
          end if;
        else
          select * into v_orig_sale from public.pos_sales
          where id = v_orig_sale_id and org_id = p_org_id for update;
          if v_orig_sale is null then
            raise exception 'SALE_NOT_FOUND: original sale % not found', v_orig_sale_id;
          end if;
          if not private.can_access_node(p_org_id, v_orig_sale.stock_node_id)
             and not private.can_access_node(p_org_id, v_orig_sale.location_node_id) then
            raise exception 'FORBIDDEN: user cannot refund sale outside their scope';
          end if;
          if v_orig_sale.status <> 'completed' then
            raise exception 'SALE_ALREADY_REFUNDED: sale % has status %', v_orig_sale_id, v_orig_sale.status;
          end if;
        end if;
        for v_line in
          select elem from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          v_uom_id := nullif(v_line ->> 'product_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id, v_prod_id, v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint, false
          );
          if not coalesce((v_line ->> 'is_damaged')::boolean, false)
             and not private.is_physical_org_node(p_org_id, v_terminal.stock_node_id) then
            raise exception 'INVALID_NODE: POS stock node must be active for sellable returns';
          end if;
          if v_orig_sale_id is not null then
            select coalesce(sum(qty_base), 0) into v_sold_base
            from public.pos_sale_lines
            where org_id = p_org_id and sale_id = v_orig_sale_id and product_id = v_prod_id;
            select coalesce(sum(delta_base) filter (where delta_base > 0), 0) into v_returned_base
            from public.stock_ledger
            where org_id = p_org_id and reference_type = 'pos_sale'
              and reference_id = v_orig_sale_id and reason = 'pos_return' and product_id = v_prod_id;
            if (v_returned_base + v_qty_base) > v_sold_base then
              raise exception 'RETURN_EXCEEDS_SOLD: product % return exceeds sold qty (%)', v_prod_id, v_sold_base;
            end if;
          end if;
          perform private.post_double_entry_movement(
            p_org_id => p_org_id, p_from_node_id => v_customer_id,
            p_to_node_id => case when coalesce((v_line ->> 'is_damaged')::boolean, false) then v_quarantine_id else v_terminal.stock_node_id end,
            p_product_id => v_prod_id, p_qty_base => v_qty_base, p_reason => 'pos_return',
            p_idempotency_key => v_idem_key, p_input_uom_id => v_uom_id,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'pos_sale', p_reference_id => v_orig_sale_id,
            p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at
          );
        end loop;
        if v_orig_sale_id is not null then
          select coalesce(sum(qty_base), 0) into v_total_sold_base
          from public.pos_sale_lines where org_id = p_org_id and sale_id = v_orig_sale_id;
          select coalesce(sum(delta_base) filter (where delta_base > 0), 0) into v_total_returned_base
          from public.stock_ledger
          where org_id = p_org_id and reference_type = 'pos_sale'
            and reference_id = v_orig_sale_id and reason = 'pos_return';
          if v_total_sold_base > 0 and v_total_returned_base >= v_total_sold_base then
            update public.pos_sales set status = 'refunded'
            where id = v_orig_sale_id and org_id = p_org_id and status = 'completed';
          end if;
        end if;

      elsif v_event_type = 'stock_adjustment' then
        v_target_node_id := (v_payload ->> 'target_node_id')::uuid;
        v_prod_id := (v_payload ->> 'product_id')::uuid;
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or not private.can_access_node(p_org_id, v_target_node_id) then
          raise exception 'FORBIDDEN: insufficient permission for stock adjustment';
        end if;
        if not private.is_physical_org_node(p_org_id, v_target_node_id) then
          raise exception 'INVALID_NODE: target_node_id must be an active physical node';
        end if;
        if not exists (select 1 from public.products where id = v_prod_id and org_id = p_org_id) then
          raise exception 'PRODUCT_NOT_FOUND: product % does not belong to org %', v_prod_id, p_org_id;
        end if;
        v_adj_reason := coalesce(nullif(v_payload ->> 'reason', ''), 'adjustment');
        if v_adj_reason not in ('adjustment', 'opening_balance') then
          raise exception 'INVALID_REASON: adjustment reason % is not allowed', v_adj_reason;
        end if;
        v_delta_base := (v_payload ->> 'delta_base')::bigint;
        if v_delta_base is null or v_delta_base = 0 or v_delta_base = -9223372036854775808 then
          raise exception 'INVALID_DELTA: delta_base must be a valid non-zero value';
        end if;
        if v_delta_base > 0 then
          perform private.post_double_entry_movement(
            p_org_id => p_org_id, p_from_node_id => v_adjustment_id, p_to_node_id => v_target_node_id,
            p_product_id => v_prod_id, p_qty_base => v_delta_base, p_reason => v_adj_reason,
            p_idempotency_key => v_idem_key, p_reference_type => 'adjustment',
            p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at,
            p_note => nullif(v_payload ->> 'note', '')
          );
        else
          perform private.post_double_entry_movement(
            p_org_id => p_org_id, p_from_node_id => v_target_node_id, p_to_node_id => v_adjustment_id,
            p_product_id => v_prod_id, p_qty_base => abs(v_delta_base), p_reason => v_adj_reason,
            p_idempotency_key => v_idem_key, p_reference_type => 'adjustment',
            p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at,
            p_record_negative_discrepancy => true, p_note => nullif(v_payload ->> 'note', '')
          );
        end if;

      else
        raise exception 'UNSUPPORTED_EVENT: unknown event_type %', v_event_type;
      end if;

      select last_value into v_seq from public.gx_sync_seq;
      insert into public.processed_events (
        org_id, idempotency_key, device_id, event_type, result_status, result_payload
      ) values (
        p_org_id, v_idem_key, v_device_id, v_event_type, 'applied',
        jsonb_build_object('server_sync_seq', v_seq)
      );

      v_results := v_results || jsonb_build_array(
        jsonb_build_object(
          'idempotency_key', v_idem_key,
          'status', 'applied',
          'server_sync_seq', v_seq
        )
      );

    exception when others then
      v_results := v_results || jsonb_build_array(
        jsonb_build_object(
          'idempotency_key', v_raw_key,
          'status', 'rejected',
          'error_code', sqlstate,
          'error_message', sqlerrm
        )
      );
    end;
  end loop;

  return v_results;
end;
$$;

-- 9. Extend sync_pull_changes to stream warehouse ops tables alongside catalog, balances, and governance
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

revoke execute on function public.upsert_reorder_policy(uuid, uuid, uuid, bigint, bigint) from public, anon;
revoke execute on function public.create_supplier(uuid, text, text, text, text, text, text, integer) from public, anon;
revoke execute on function public.update_supplier(uuid, uuid, text, text, text, text, text, integer, boolean) from public, anon;
revoke execute on function public.create_purchase_order(uuid, uuid, uuid, jsonb, timestamptz, bigint, bigint, text, text) from public, anon;
revoke execute on function public.update_purchase_order_status(uuid, uuid, text) from public, anon;
revoke execute on function public.sync_push_batch(uuid, text, jsonb) from public, anon;
revoke execute on function public.sync_pull_changes(uuid, bigint, uuid, int) from public, anon;

grant execute on function public.upsert_reorder_policy(uuid, uuid, uuid, bigint, bigint) to authenticated;
grant execute on function public.create_supplier(uuid, text, text, text, text, text, text, integer) to authenticated;
grant execute on function public.update_supplier(uuid, uuid, text, text, text, text, text, integer, boolean) to authenticated;
grant execute on function public.create_purchase_order(uuid, uuid, uuid, jsonb, timestamptz, bigint, bigint, text, text) to authenticated;
grant execute on function public.update_purchase_order_status(uuid, uuid, text) to authenticated;
grant execute on function public.sync_push_batch(uuid, text, jsonb) to authenticated;
grant execute on function public.sync_pull_changes(uuid, bigint, uuid, int) to authenticated;
