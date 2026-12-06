-- Core multi-tenant inventory schema for gx_sync
-- Quantities are stored as exact integer base units (bigint).
-- Prices and costs are stored as exact integer minor currency units (bigint).

create extension if not exists pgcrypto;

create schema if not exists private;
revoke all on schema private from public;

-- Monotonic sequence used by cursor-based sync pulls across all syncable tables
create sequence if not exists public.gx_sync_seq;

create or replace function public.bump_sync_seq()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.sync_seq := nextval('public.gx_sync_seq');
  return new;
end;
$$;

create or replace function public.touch_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- 1. Tenancy & roles

create table public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  created_at timestamptz not null default now()
);

create table public.stock_nodes (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  parent_id uuid null references public.stock_nodes(id) on delete restrict,
  node_type text not null check (
    node_type in (
      'warehouse',
      'sub_warehouse',
      'location',
      'department',
      'pos_station',
      'in_transit',
      'supplier',
      'customer',
      'quarantine',
      'adjustment'
    )
  ),
  code text not null,
  name text not null,
  is_system boolean not null default false,
  allow_negative_stock boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  unique (org_id, code),
  check (parent_id is null or parent_id <> id)
);

create index stock_nodes_org_sync_idx on public.stock_nodes (org_id, sync_seq);
create index stock_nodes_parent_idx on public.stock_nodes (parent_id);
create index stock_nodes_org_type_idx on public.stock_nodes (org_id, node_type);

create or replace function public.validate_stock_node_parent()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_parent_org uuid;
begin
  if new.parent_id is not null then
    select org_id into v_parent_org
    from public.stock_nodes
    where id = new.parent_id;

    if v_parent_org is null or v_parent_org <> new.org_id then
      raise exception 'parent_id must belong to the same organization';
    end if;
  end if;
  return new;
end;
$$;

create trigger stock_nodes_validate_parent_trg
  before insert or update on public.stock_nodes
  for each row execute function public.validate_stock_node_parent();

create trigger stock_nodes_updated_at_trg
  before update on public.stock_nodes
  for each row execute function public.touch_updated_at();

create trigger stock_nodes_sync_seq_trg
  before insert or update on public.stock_nodes
  for each row execute function public.bump_sync_seq();

create table public.org_members (
  org_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null,
  role text not null check (
    role in ('owner', 'admin', 'warehouse_manager', 'location_manager', 'cashier')
  ),
  scoped_node_id uuid null references public.stock_nodes(id) on delete set null,
  created_at timestamptz not null default now(),
  primary key (org_id, user_id)
);

create index org_members_user_org_idx on public.org_members (user_id, org_id);
create index org_members_scoped_node_idx on public.org_members (scoped_node_id);

-- 2. Hybrid POS terminals (location_node_id for reporting, stock_node_id for stock deduction)

create table public.pos_terminals (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  location_node_id uuid not null references public.stock_nodes(id) on delete restrict,
  stock_node_id uuid not null references public.stock_nodes(id) on delete restrict,
  code text not null,
  name text not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  unique (org_id, code)
);

create index pos_terminals_org_sync_idx on public.pos_terminals (org_id, sync_seq);
create index pos_terminals_location_idx on public.pos_terminals (location_node_id);
create index pos_terminals_stock_node_idx on public.pos_terminals (stock_node_id);

create or replace function public.validate_pos_terminal_nodes()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_loc record;
  v_stock record;
begin
  select org_id, is_system into v_loc
  from public.stock_nodes
  where id = new.location_node_id;

  if v_loc is null or v_loc.org_id <> new.org_id or v_loc.is_system then
    raise exception 'location_node_id must be a physical node in the same org';
  end if;

  select org_id, is_system into v_stock
  from public.stock_nodes
  where id = new.stock_node_id;

  if v_stock is null or v_stock.org_id <> new.org_id or v_stock.is_system then
    raise exception 'stock_node_id must be a physical node in the same org';
  end if;

  return new;
end;
$$;

create trigger pos_terminals_validate_nodes_trg
  before insert or update on public.pos_terminals
  for each row execute function public.validate_pos_terminal_nodes();

create trigger pos_terminals_updated_at_trg
  before update on public.pos_terminals
  for each row execute function public.touch_updated_at();

create trigger pos_terminals_sync_seq_trg
  before insert or update on public.pos_terminals
  for each row execute function public.bump_sync_seq();

-- 3. Product catalog, pack/UOM multipliers, and barcodes

create table public.products (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  sku text not null,
  name text not null,
  base_uom text not null default 'pcs',
  cost_minor bigint not null default 0 check (cost_minor >= 0),
  price_minor bigint not null default 0 check (price_minor >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  unique (org_id, sku)
);

create index products_org_sync_idx on public.products (org_id, sync_seq);

create trigger products_updated_at_trg
  before update on public.products
  for each row execute function public.touch_updated_at();

create trigger products_sync_seq_trg
  before insert or update on public.products
  for each row execute function public.bump_sync_seq();

create table public.product_uoms (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  uom_code text not null,
  name text not null,
  multiplier_to_base bigint not null check (multiplier_to_base > 0),
  sell_price_minor bigint null check (sell_price_minor is null or sell_price_minor >= 0),
  is_default_receive boolean not null default false,
  is_default_sell boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  unique (org_id, product_id, uom_code)
);

create index product_uoms_org_sync_idx on public.product_uoms (org_id, sync_seq);
create index product_uoms_product_idx on public.product_uoms (product_id);

create trigger product_uoms_updated_at_trg
  before update on public.product_uoms
  for each row execute function public.touch_updated_at();

create trigger product_uoms_sync_seq_trg
  before insert or update on public.product_uoms
  for each row execute function public.bump_sync_seq();

create table public.product_barcodes (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  product_uom_id uuid not null references public.product_uoms(id) on delete cascade,
  barcode text not null,
  created_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  unique (org_id, barcode)
);

create index product_barcodes_org_sync_idx on public.product_barcodes (org_id, sync_seq);
create index product_barcodes_product_idx on public.product_barcodes (product_id);
create index product_barcodes_uom_idx on public.product_barcodes (product_uom_id);

create trigger product_barcodes_sync_seq_trg
  before insert or update on public.product_barcodes
  for each row execute function public.bump_sync_seq();

-- 4. Append-only double-entry stock ledger & materialized balances

create table public.stock_ledger (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  movement_group_id uuid not null,
  node_id uuid not null references public.stock_nodes(id) on delete restrict,
  counterparty_node_id uuid not null references public.stock_nodes(id) on delete restrict,
  product_id uuid not null references public.products(id) on delete restrict,
  delta_base bigint not null check (delta_base <> 0),
  input_uom_id uuid null references public.product_uoms(id) on delete set null,
  input_qty bigint null,
  reason text not null check (
    reason in (
      'receive',
      'transfer_dispatch',
      'transfer_receive',
      'transfer_damage',
      'transfer_shortage',
      'direct_transfer',
      'pos_sale',
      'pos_return',
      'adjustment',
      'opening_balance'
    )
  ),
  reference_type text null,
  reference_id uuid null,
  idempotency_key uuid not null,
  created_by uuid null,
  device_id text null,
  occurred_at timestamptz not null default now(),
  recorded_at timestamptz not null default now(),
  sync_seq bigint not null default 0
);

create index stock_ledger_org_node_prod_idx on public.stock_ledger (org_id, node_id, product_id);
create index stock_ledger_org_sync_idx on public.stock_ledger (org_id, sync_seq);
create index stock_ledger_group_idx on public.stock_ledger (movement_group_id);
create index stock_ledger_counterparty_idx on public.stock_ledger (counterparty_node_id);
create index stock_ledger_product_idx on public.stock_ledger (product_id);
create index stock_ledger_input_uom_idx on public.stock_ledger (input_uom_id);

create or replace function public.prevent_stock_ledger_mutation()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'stock_ledger is append-only and cannot be modified or deleted';
end;
$$;

create trigger stock_ledger_immutable_trg
  before update or delete on public.stock_ledger
  for each row execute function public.prevent_stock_ledger_mutation();

create trigger stock_ledger_sync_seq_trg
  before insert on public.stock_ledger
  for each row execute function public.bump_sync_seq();

create table public.stock_balances (
  org_id uuid not null references public.organizations(id) on delete cascade,
  node_id uuid not null references public.stock_nodes(id) on delete restrict,
  product_id uuid not null references public.products(id) on delete restrict,
  on_hand_base bigint not null default 0,
  updated_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  primary key (org_id, node_id, product_id)
);

create index stock_balances_org_sync_idx on public.stock_balances (org_id, sync_seq);
create index stock_balances_node_idx on public.stock_balances (node_id);
create index stock_balances_product_idx on public.stock_balances (product_id);

create trigger stock_balances_sync_seq_trg
  before insert or update on public.stock_balances
  for each row execute function public.bump_sync_seq();

-- 5. Transfers (2-step with in-transit verification)

create table public.stock_transfers (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  transfer_no text not null,
  from_node_id uuid not null references public.stock_nodes(id) on delete restrict,
  to_node_id uuid not null references public.stock_nodes(id) on delete restrict,
  status text not null default 'draft' check (
    status in ('draft', 'requested', 'dispatched', 'received', 'partially_received', 'cancelled')
  ),
  notes text null,
  requested_by uuid null,
  dispatched_by uuid null,
  received_by uuid null,
  dispatched_at timestamptz null,
  received_at timestamptz null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  unique (org_id, transfer_no),
  check (from_node_id <> to_node_id)
);

create index stock_transfers_org_sync_idx on public.stock_transfers (org_id, sync_seq);
create index stock_transfers_from_idx on public.stock_transfers (from_node_id);
create index stock_transfers_to_idx on public.stock_transfers (to_node_id);

create trigger stock_transfers_updated_at_trg
  before update on public.stock_transfers
  for each row execute function public.touch_updated_at();

create trigger stock_transfers_sync_seq_trg
  before insert or update on public.stock_transfers
  for each row execute function public.bump_sync_seq();

create table public.stock_transfer_lines (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  transfer_id uuid not null references public.stock_transfers(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete restrict,
  input_uom_id uuid null references public.product_uoms(id) on delete set null,
  requested_base bigint not null default 0 check (requested_base >= 0),
  dispatched_base bigint not null default 0 check (dispatched_base >= 0),
  received_base bigint not null default 0 check (received_base >= 0),
  damaged_base bigint not null default 0 check (damaged_base >= 0),
  sync_seq bigint not null default 0,
  unique (transfer_id, product_id)
);

create index stock_transfer_lines_org_sync_idx on public.stock_transfer_lines (org_id, sync_seq);
create index stock_transfer_lines_transfer_idx on public.stock_transfer_lines (transfer_id);
create index stock_transfer_lines_product_idx on public.stock_transfer_lines (product_id);
create index stock_transfer_lines_uom_idx on public.stock_transfer_lines (input_uom_id);

create trigger stock_transfer_lines_sync_seq_trg
  before insert or update on public.stock_transfer_lines
  for each row execute function public.bump_sync_seq();

-- 6. POS sales (captures location_node_id + stock_node_id snapshot at sale time)

create table public.pos_sales (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  pos_terminal_id uuid not null references public.pos_terminals(id) on delete restrict,
  location_node_id uuid not null references public.stock_nodes(id) on delete restrict,
  stock_node_id uuid not null references public.stock_nodes(id) on delete restrict,
  receipt_no text not null,
  total_minor bigint not null default 0 check (total_minor >= 0),
  status text not null default 'completed' check (status in ('completed', 'voided', 'refunded')),
  idempotency_key uuid not null,
  sold_by uuid null,
  device_id text null,
  sold_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  unique (org_id, idempotency_key)
);

create index pos_sales_org_sync_idx on public.pos_sales (org_id, sync_seq);
create index pos_sales_terminal_idx on public.pos_sales (pos_terminal_id);
create index pos_sales_location_idx on public.pos_sales (location_node_id);
create index pos_sales_stock_node_idx on public.pos_sales (stock_node_id);

create trigger pos_sales_sync_seq_trg
  before insert or update on public.pos_sales
  for each row execute function public.bump_sync_seq();

create table public.pos_sale_lines (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  sale_id uuid not null references public.pos_sales(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete restrict,
  product_uom_id uuid null references public.product_uoms(id) on delete set null,
  input_qty bigint not null check (input_qty > 0),
  qty_base bigint not null check (qty_base > 0),
  unit_price_minor bigint not null check (unit_price_minor >= 0),
  line_total_minor bigint not null check (line_total_minor >= 0)
);

create index pos_sale_lines_org_idx on public.pos_sale_lines (org_id);
create index pos_sale_lines_sale_idx on public.pos_sale_lines (sale_id);
create index pos_sale_lines_product_idx on public.pos_sale_lines (product_id);
create index pos_sale_lines_uom_idx on public.pos_sale_lines (product_uom_id);

-- 7. Sync idempotency ledger & discrepancy alerts

create table public.processed_events (
  org_id uuid not null references public.organizations(id) on delete cascade,
  idempotency_key uuid not null,
  device_id text not null,
  event_type text not null,
  result_status text not null check (result_status in ('applied', 'rejected')),
  result_payload jsonb not null default '{}'::jsonb,
  processed_at timestamptz not null default now(),
  primary key (org_id, idempotency_key)
);

create table public.stock_discrepancies (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  node_id uuid not null references public.stock_nodes(id) on delete restrict,
  product_id uuid not null references public.products(id) on delete restrict,
  discrepancy_type text not null check (
    discrepancy_type in ('negative_stock', 'transfer_shortage', 'transfer_damage')
  ),
  expected_base bigint not null,
  actual_base bigint not null,
  variance_base bigint not null,
  reference_type text null,
  reference_id uuid null,
  status text not null default 'open' check (status in ('open', 'resolved')),
  resolution_note text null,
  resolved_by uuid null,
  resolved_at timestamptz null,
  created_at timestamptz not null default now(),
  sync_seq bigint not null default 0
);

create index stock_discrepancies_org_sync_idx on public.stock_discrepancies (org_id, sync_seq);
create index stock_discrepancies_node_idx on public.stock_discrepancies (node_id);
create index stock_discrepancies_product_idx on public.stock_discrepancies (product_id);
create index stock_discrepancies_open_idx on public.stock_discrepancies (org_id, status) where status = 'open';

create trigger stock_discrepancies_sync_seq_trg
  before insert or update on public.stock_discrepancies
  for each row execute function public.bump_sync_seq();
