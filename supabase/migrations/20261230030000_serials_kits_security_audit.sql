-- Gene - Dec, 30, 2026: Milestone 9 & 10 v10 schema for serialized inventory, kits/BOMs, floor PINs, and audit logs

-- 1. Extend products with serial tracking and kit mode
alter table public.products
  add column if not exists track_serials boolean not null default false,
  add column if not exists kit_mode text not null default 'none';

alter table public.products
  drop constraint if exists products_kit_mode_chk;
alter table public.products
  add constraint products_kit_mode_chk
  check (kit_mode in ('none', 'virtual', 'assembled'));

alter table public.products
  drop constraint if exists products_virtual_kit_tracking_chk;
alter table public.products
  add constraint products_virtual_kit_tracking_chk
  check (not (kit_mode = 'virtual' and (track_lots or track_serials)));

drop function if exists public.create_product_atomic(uuid, text, text, text, bigint, bigint, text);

create or replace function public.create_product_atomic(
  p_org_id uuid,
  p_sku text,
  p_name text,
  p_base_uom text default 'pcs',
  p_cost_minor bigint default 0,
  p_price_minor bigint default 0,
  p_barcode text default null,
  p_track_serials boolean default false,
  p_kit_mode text default 'none'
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

  perform pg_advisory_xact_lock_shared(hashtextextended('gx_sync_org:' || p_org_id::text, 0));

  insert into public.products (
    org_id, sku, name, base_uom, cost_minor, price_minor, track_serials, kit_mode
  )
  values (
    p_org_id, v_sku, v_name, v_base_uom, p_cost_minor, p_price_minor,
    coalesce(p_track_serials, false), v_kit_mode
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

revoke execute on function public.create_product_atomic(uuid, text, text, text, bigint, bigint, text, boolean, text) from public, anon;
grant execute on function public.create_product_atomic(uuid, text, text, text, bigint, bigint, text, boolean, text) to authenticated;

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
  p_kit_mode text default null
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
    kit_mode = coalesce(p_kit_mode, v_existing.kit_mode)
  where id = p_product_id and org_id = p_org_id
  returning * into v_updated;

  return to_jsonb(v_updated);
end;
$$;

revoke execute on function public.update_product(uuid, uuid, text, bigint, bigint, boolean, uuid, boolean, integer, boolean, boolean, bigint, bigint, text, boolean, text) from public, anon;
grant execute on function public.update_product(uuid, uuid, text, bigint, bigint, boolean, uuid, boolean, integer, boolean, boolean, bigint, bigint, text, boolean, text) to authenticated;

-- 2. New v10 tables: inventory_serials, product_bom_components, org_member_pins, audit_logs
create table if not exists public.inventory_serials (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  serial_no text not null,
  node_id uuid null references public.stock_nodes(id) on delete set null,
  lot_id uuid null references public.inventory_lots(id) on delete set null,
  status text not null default 'in_stock' check (
    status in ('in_stock', 'in_transit', 'sold', 'quarantined', 'scrapped')
  ),
  unit_cost_minor bigint not null default 0 check (unit_cost_minor >= 0),
  last_sale_id uuid null references public.pos_sales(id) on delete set null,
  warranty_expires_at timestamptz null,
  notes text not null default '',
  updated_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  unique (org_id, product_id, serial_no)
);

create index if not exists inventory_serials_org_sync_idx
  on public.inventory_serials (org_id, sync_seq);
create index if not exists inventory_serials_lookup_idx
  on public.inventory_serials (org_id, product_id, status, node_id);

alter table public.inventory_serials enable row level security;
grant select on public.inventory_serials to authenticated;

drop policy if exists inventory_serials_select on public.inventory_serials;
create policy inventory_serials_select on public.inventory_serials
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists inventory_serials_sync_seq_trg on public.inventory_serials;
create trigger inventory_serials_sync_seq_trg
  before insert or update on public.inventory_serials
  for each row execute function public.bump_sync_seq();

create table if not exists public.product_bom_components (
  org_id uuid not null references public.organizations(id) on delete cascade,
  parent_product_id uuid not null references public.products(id) on delete cascade,
  component_product_id uuid not null references public.products(id) on delete restrict,
  qty_base bigint not null check (qty_base > 0),
  sync_seq bigint not null default 0,
  primary key (org_id, parent_product_id, component_product_id),
  check (parent_product_id <> component_product_id)
);

create index if not exists product_bom_components_org_sync_idx
  on public.product_bom_components (org_id, sync_seq);

alter table public.product_bom_components enable row level security;
grant select on public.product_bom_components to authenticated;

drop policy if exists product_bom_components_select on public.product_bom_components;
create policy product_bom_components_select on public.product_bom_components
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists product_bom_components_sync_seq_trg on public.product_bom_components;
create trigger product_bom_components_sync_seq_trg
  before insert or update on public.product_bom_components
  for each row execute function public.bump_sync_seq();

create table if not exists public.org_member_pins (
  org_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null,
  pin_salt text not null,
  pin_hash_sha256 text not null,
  updated_at timestamptz not null default now(),
  sync_seq bigint not null default 0,
  primary key (org_id, user_id)
);

create index if not exists org_member_pins_org_sync_idx
  on public.org_member_pins (org_id, sync_seq);

alter table public.org_member_pins enable row level security;
grant select on public.org_member_pins to authenticated;

drop policy if exists org_member_pins_select on public.org_member_pins;
create policy org_member_pins_select on public.org_member_pins
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists org_member_pins_sync_seq_trg on public.org_member_pins;
create trigger org_member_pins_sync_seq_trg
  before insert or update on public.org_member_pins
  for each row execute function public.bump_sync_seq();

create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  actor_user_id uuid null references auth.users(id) on delete set null,
  authorizer_user_id uuid null references auth.users(id) on delete set null,
  action text not null,
  entity_type text not null,
  entity_id text not null,
  summary text not null default '',
  metadata jsonb not null default '{}'::jsonb,
  occurred_at timestamptz not null default now(),
  sync_seq bigint not null default 0
);

create index if not exists audit_logs_org_sync_idx
  on public.audit_logs (org_id, sync_seq);
create index if not exists audit_logs_org_occurred_idx
  on public.audit_logs (org_id, occurred_at desc);

alter table public.audit_logs enable row level security;
grant select on public.audit_logs to authenticated;

drop policy if exists audit_logs_select on public.audit_logs;
create policy audit_logs_select on public.audit_logs
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists audit_logs_sync_seq_trg on public.audit_logs;
create trigger audit_logs_sync_seq_trg
  before insert or update on public.audit_logs
  for each row execute function public.bump_sync_seq();

-- 3. Extend sync_tombstones, stock_ledger, pos_sales, pos_sale_lines, and stock_transfer_lines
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
      'suppliers',
      'customers',
      'product_tier_prices',
      'promotions',
      'product_bom_components',
      'org_member_pins'
    )
  );

create or replace function public.record_bom_component_tombstone()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.organizations where id = old.org_id) then
    insert into public.sync_tombstones (org_id, table_name, record_id, record_key)
    values (
      old.org_id,
      'product_bom_components',
      null,
      old.parent_product_id::text || ':' || old.component_product_id::text
    );
  end if;
  return old;
end;
$$;

revoke execute on function public.record_bom_component_tombstone() from public, anon, authenticated;

drop trigger if exists product_bom_components_tombstone_trg on public.product_bom_components;
create trigger product_bom_components_tombstone_trg
  after delete on public.product_bom_components
  for each row execute function public.record_bom_component_tombstone();

create or replace function public.record_org_member_pin_tombstone()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.organizations where id = old.org_id) then
    insert into public.sync_tombstones (org_id, table_name, record_id, record_key)
    values (
      old.org_id,
      'org_member_pins',
      null,
      old.user_id::text
    );
  end if;
  return old;
end;
$$;

revoke execute on function public.record_org_member_pin_tombstone() from public, anon, authenticated;

drop trigger if exists org_member_pins_tombstone_trg on public.org_member_pins;
create trigger org_member_pins_tombstone_trg
  after delete on public.org_member_pins
  for each row execute function public.record_org_member_pin_tombstone();

do $$
declare
  v_con text;
begin
  for v_con in
    select c.conname
    from pg_constraint c
    join pg_class r on r.oid = c.conrelid
    join pg_namespace n on n.oid = r.relnamespace
    where n.nspname = 'public'
      and r.relname = 'stock_ledger'
      and c.contype = 'c'
      and pg_get_constraintdef(c.oid) like '%reason%'
  loop
    execute format('alter table public.stock_ledger drop constraint if exists %I', v_con);
  end loop;
end
$$;

alter table public.stock_ledger
  add constraint stock_ledger_reason_check
    check (
      reason in (
        'receive',
        'transfer_dispatch',
        'transfer_receive',
        'transfer_damage',
        'transfer_shortage',
        'direct_transfer',
        'pos_sale',
        'pos_return',
        'pos_void',
        'adjustment',
        'opening_balance',
        'kit_assembly'
      )
    );

alter table public.pos_sale_lines
  add column if not exists serial_nos jsonb not null default '[]'::jsonb;

alter table public.stock_transfer_lines
  add column if not exists serial_nos jsonb not null default '[]'::jsonb;

alter table public.pos_sales
  add column if not exists authorizer_user_id uuid null references auth.users(id) on delete set null;

-- 4. Audit log helper, triggers, PIN RPCs, serial lookup/update RPC, and BOM RPC
create or replace function private.record_audit_log(
  p_org_id uuid,
  p_actor_user_id uuid,
  p_authorizer_user_id uuid,
  p_action text,
  p_entity_type text,
  p_entity_id text,
  p_summary text,
  p_metadata jsonb default '{}'::jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.audit_logs (
    org_id, actor_user_id, authorizer_user_id,
    action, entity_type, entity_id, summary, metadata
  ) values (
    p_org_id,
    p_actor_user_id,
    p_authorizer_user_id,
    p_action,
    p_entity_type,
    coalesce(p_entity_id, ''),
    coalesce(p_summary, ''),
    coalesce(p_metadata, '{}'::jsonb)
  );
end;
$$;

revoke execute on function private.record_audit_log(uuid, uuid, uuid, text, text, text, text, jsonb) from public, anon, authenticated;

create or replace function public.audit_org_member_update()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if old.role is distinct from new.role then
    update public.org_member_pins
    set role = new.role, updated_at = now()
    where org_id = new.org_id and user_id = new.user_id;
  end if;

  if old.role is distinct from new.role or old.scoped_node_id is distinct from new.scoped_node_id then
    perform private.record_audit_log(
      new.org_id,
      (select auth.uid()),
      null,
      'member_role_updated',
      'org_member',
      new.user_id::text,
      'Updated member role from ' || old.role || ' to ' || new.role,
      jsonb_build_object(
        'old_role', old.role,
        'new_role', new.role,
        'old_scoped_node_id', old.scoped_node_id,
        'new_scoped_node_id', new.scoped_node_id
      )
    );
  end if;
  return new;
end;
$$;

revoke execute on function public.audit_org_member_update() from public, anon, authenticated;

drop trigger if exists org_members_audit_trg on public.org_members;
create trigger org_members_audit_trg
  after update on public.org_members
  for each row execute function public.audit_org_member_update();

create or replace function public.audit_org_settings_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := (select auth.uid());
begin
  if v_actor is not null then
    perform private.record_audit_log(
      new.org_id,
      v_actor,
      null,
      'org_settings_updated',
      'org_settings',
      new.org_id::text,
      'Updated organization settings (' || new.currency_code || ', tax ' || new.default_tax_rate_bps || ' bps)',
      jsonb_build_object(
        'currency_code', new.currency_code,
        'default_tax_rate_bps', new.default_tax_rate_bps,
        'tax_inclusive', new.tax_inclusive
      )
    );
  end if;
  return new;
end;
$$;

revoke execute on function public.audit_org_settings_change() from public, anon, authenticated;

drop trigger if exists org_settings_audit_trg on public.org_settings;
create trigger org_settings_audit_trg
  after update on public.org_settings
  for each row execute function public.audit_org_settings_change();

create or replace function public.resolve_stock_discrepancy(
  p_org_id uuid,
  p_discrepancy_id uuid,
  p_resolution_note text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_disc public.stock_discrepancies;
begin
  if v_user_id is null
     or not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager']) then
    raise exception 'FORBIDDEN: insufficient role to resolve discrepancy';
  end if;

  select * into v_disc
  from public.stock_discrepancies
  where id = p_discrepancy_id
    and org_id = p_org_id
  for update;

  if v_disc is null then
    raise exception 'DISCREPANCY_NOT_FOUND: discrepancy % not found', p_discrepancy_id;
  end if;

  if not private.can_access_node(p_org_id, v_disc.node_id) then
    raise exception 'FORBIDDEN: user cannot resolve discrepancy for node %', v_disc.node_id;
  end if;

  if v_disc.status <> 'open' then
    raise exception 'INVALID_STATE: discrepancy % is already %', p_discrepancy_id, v_disc.status;
  end if;

  update public.stock_discrepancies
  set status = 'resolved',
      resolution_note = coalesce(nullif(trim(p_resolution_note), ''), 'Reviewed and resolved'),
      resolved_by = v_user_id,
      resolved_at = now()
  where id = p_discrepancy_id
    and org_id = p_org_id
  returning * into v_disc;

  perform private.record_audit_log(
    p_org_id,
    v_user_id,
    null,
    'discrepancy_resolved',
    'stock_discrepancy',
    p_discrepancy_id::text,
    'Resolved ' || v_disc.discrepancy_type || ': ' || v_disc.resolution_note,
    jsonb_build_object('node_id', v_disc.node_id, 'product_id', v_disc.product_id)
  );

  return to_jsonb(v_disc);
end;
$$;

revoke execute on function public.resolve_stock_discrepancy(uuid, uuid, text) from public, anon;
grant execute on function public.resolve_stock_discrepancy(uuid, uuid, text) to authenticated;

create or replace function public.set_org_member_pin(
  p_org_id uuid,
  p_target_user_id uuid,
  p_pin_salt text,
  p_pin_hash_sha256 text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_salt text := trim(coalesce(p_pin_salt, ''));
  v_hash text := lower(trim(coalesce(p_pin_hash_sha256, '')));
  v_member_role text;
  v_pin public.org_member_pins;
begin
  if v_user_id is null or not private.is_org_member(p_org_id) then
    raise exception 'FORBIDDEN: caller is not a member of org %', p_org_id;
  end if;

  if p_target_user_id <> v_user_id
     and not private.has_org_role(p_org_id, array['owner', 'admin']) then
    raise exception 'FORBIDDEN: only owners/admins can set another member PIN';
  end if;

  select role into v_member_role
  from public.org_members
  where org_id = p_org_id and user_id = p_target_user_id;

  if not found then
    raise exception 'MEMBER_NOT_FOUND: user % is not a member of org %', p_target_user_id, p_org_id;
  end if;

  if v_salt = '' then
    raise exception 'INVALID_INPUT: pin_salt is required';
  end if;
  if v_hash !~ '^[0-9a-f]{64}$' then
    raise exception 'INVALID_INPUT: pin_hash_sha256 must be 64-char hex';
  end if;

  insert into public.org_member_pins (
    org_id, user_id, role, pin_salt, pin_hash_sha256, updated_at
  ) values (
    p_org_id, p_target_user_id, v_member_role, v_salt, v_hash, now()
  )
  on conflict (org_id, user_id) do update
    set role = excluded.role,
        pin_salt = excluded.pin_salt,
        pin_hash_sha256 = excluded.pin_hash_sha256,
        updated_at = now()
  returning * into v_pin;

  perform private.record_audit_log(
    p_org_id,
    v_user_id,
    null,
    'pin_set',
    'org_member',
    p_target_user_id::text,
    'Updated floor PIN for member role ' || v_member_role,
    jsonb_build_object('target_user_id', p_target_user_id, 'role', v_member_role)
  );

  return to_jsonb(v_pin);
end;
$$;

create or replace function public.clear_org_member_pin(
  p_org_id uuid,
  p_target_user_id uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
begin
  if v_user_id is null or not private.is_org_member(p_org_id) then
    raise exception 'FORBIDDEN: caller is not a member of org %', p_org_id;
  end if;

  if p_target_user_id <> v_user_id
     and not private.has_org_role(p_org_id, array['owner', 'admin']) then
    raise exception 'FORBIDDEN: only owners/admins can clear another member PIN';
  end if;

  delete from public.org_member_pins
  where org_id = p_org_id and user_id = p_target_user_id;

  perform private.record_audit_log(
    p_org_id,
    v_user_id,
    null,
    'pin_cleared',
    'org_member',
    p_target_user_id::text,
    'Cleared floor PIN',
    jsonb_build_object('target_user_id', p_target_user_id)
  );
end;
$$;

create or replace function public.list_audit_logs(
  p_org_id uuid,
  p_action text default null,
  p_limit int default 100
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_limit int := greatest(1, least(coalesce(p_limit, 100), 500));
  v_action text := nullif(trim(coalesce(p_action, '')), '');
begin
  if v_user_id is null or not private.is_org_member(p_org_id) then
    raise exception 'FORBIDDEN: caller is not a member of org %', p_org_id;
  end if;

  return coalesce((
    select jsonb_agg(to_jsonb(a))
    from (
      select *
      from public.audit_logs
      where org_id = p_org_id
        and (v_action is null or action = v_action)
      order by occurred_at desc, sync_seq desc
      limit v_limit
    ) a
  ), '[]'::jsonb);
end;
$$;

create or replace function public.update_inventory_serial(
  p_org_id uuid,
  p_serial_id uuid,
  p_status text default null,
  p_warranty_expires_at timestamptz default null,
  p_clear_warranty boolean default false,
  p_notes text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_existing public.inventory_serials;
  v_updated public.inventory_serials;
  v_next_status text;
begin
  if v_user_id is null
     or not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager']) then
    raise exception 'FORBIDDEN: insufficient role to update serial';
  end if;

  select * into v_existing
  from public.inventory_serials
  where id = p_serial_id and org_id = p_org_id
  for update;
  if not found then
    raise exception 'SERIAL_NOT_FOUND: serial % not found', p_serial_id;
  end if;

  v_next_status := coalesce(nullif(trim(coalesce(p_status, '')), ''), v_existing.status);
  if v_next_status not in ('in_stock', 'in_transit', 'sold', 'quarantined', 'scrapped') then
    raise exception 'INVALID_STATUS: unsupported serial status %', v_next_status;
  end if;

  update public.inventory_serials
  set
    status = v_next_status,
    node_id = case
      when v_next_status in ('quarantined', 'scrapped', 'in_transit', 'sold') and v_next_status <> v_existing.status
        then null
      else node_id
    end,
    warranty_expires_at = case
      when coalesce(p_clear_warranty, false) then null
      else coalesce(p_warranty_expires_at, v_existing.warranty_expires_at)
    end,
    notes = coalesce(p_notes, v_existing.notes),
    updated_at = now()
  where id = p_serial_id and org_id = p_org_id
  returning * into v_updated;

  if v_existing.status is distinct from v_updated.status then
    perform private.record_audit_log(
      p_org_id,
      v_user_id,
      null,
      'serial_status_updated',
      'inventory_serial',
      v_updated.id::text,
      'Updated serial ' || v_updated.serial_no || ' status from ' || v_existing.status || ' to ' || v_updated.status,
      jsonb_build_object('serial_no', v_updated.serial_no, 'old_status', v_existing.status, 'new_status', v_updated.status)
    );
  end if;

  return to_jsonb(v_updated);
end;
$$;

create or replace function public.upsert_product_bom(
  p_org_id uuid,
  p_parent_product_id uuid,
  p_components jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_parent public.products;
  v_comp jsonb;
  v_comp_id uuid;
  v_qty bigint;
  v_seen_ids uuid[] := array[]::uuid[];
  v_has_cycle boolean := false;
begin
  if v_user_id is null
     or not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager']) then
    raise exception 'FORBIDDEN: insufficient role to manage BOM';
  end if;

  select * into v_parent
  from public.products
  where id = p_parent_product_id and org_id = p_org_id;
  if not found then
    raise exception 'PRODUCT_NOT_FOUND: parent product % not found', p_parent_product_id;
  end if;

  if jsonb_typeof(coalesce(p_components, '[]'::jsonb)) <> 'array' then
    raise exception 'INVALID_PAYLOAD: p_components must be a JSON array';
  end if;

  if jsonb_array_length(coalesce(p_components, '[]'::jsonb)) > 0
     and v_parent.kit_mode not in ('virtual', 'assembled') then
    raise exception 'INVALID_KIT_MODE: product % must be virtual or assembled to carry BOM components', v_parent.sku;
  end if;

  for v_comp in select * from jsonb_array_elements(coalesce(p_components, '[]'::jsonb)) loop
    v_comp_id := (v_comp ->> 'component_product_id')::uuid;
    v_qty := coalesce((v_comp ->> 'qty_base')::bigint, 0);

    if v_comp_id = p_parent_product_id then
      raise exception 'BOM_CYCLE_DETECTED: product cannot contain itself';
    end if;
    if v_qty <= 0 then
      raise exception 'INVALID_QTY: BOM component qty_base must be > 0';
    end if;
    if v_comp_id = any(v_seen_ids) then
      raise exception 'DUPLICATE_BOM_COMPONENT: duplicate component % in BOM', v_comp_id;
    end if;
    if not exists (select 1 from public.products where id = v_comp_id and org_id = p_org_id) then
      raise exception 'PRODUCT_NOT_FOUND: component product % not found in org', v_comp_id;
    end if;
    v_seen_ids := array_append(v_seen_ids, v_comp_id);
  end loop;

  if array_length(v_seen_ids, 1) > 0 then
    with recursive bom_walk as (
      select c.component_product_id as node_id
      from public.product_bom_components c
      where c.org_id = p_org_id
        and c.parent_product_id = any(v_seen_ids)
      union
      select nxt.component_product_id
      from public.product_bom_components nxt
      join bom_walk bw on bw.node_id = nxt.parent_product_id
      where nxt.org_id = p_org_id
    )
    select exists (
      select 1 from bom_walk where node_id = p_parent_product_id
    ) into v_has_cycle;

    if v_has_cycle then
      raise exception 'BOM_CYCLE_DETECTED: circular BOM dependency detected for product %', p_parent_product_id;
    end if;
  end if;

  delete from public.product_bom_components
  where org_id = p_org_id
    and parent_product_id = p_parent_product_id
    and not (component_product_id = any(v_seen_ids));

  for v_comp in select * from jsonb_array_elements(coalesce(p_components, '[]'::jsonb)) loop
    v_comp_id := (v_comp ->> 'component_product_id')::uuid;
    v_qty := (v_comp ->> 'qty_base')::bigint;

    insert into public.product_bom_components (
      org_id, parent_product_id, component_product_id, qty_base
    ) values (
      p_org_id, p_parent_product_id, v_comp_id, v_qty
    )
    on conflict (org_id, parent_product_id, component_product_id) do update
      set qty_base = excluded.qty_base;
  end loop;

  perform private.record_audit_log(
    p_org_id,
    v_user_id,
    null,
    'bom_updated',
    'product',
    p_parent_product_id::text,
    'Updated BOM for ' || v_parent.sku || ' (' || coalesce(array_length(v_seen_ids, 1), 0) || ' components)',
    jsonb_build_object('component_count', coalesce(array_length(v_seen_ids, 1), 0))
  );

  return coalesce((
    select jsonb_agg(to_jsonb(b) order by b.component_product_id)
    from public.product_bom_components b
    where b.org_id = p_org_id and b.parent_product_id = p_parent_product_id
  ), '[]'::jsonb);
end;
$$;

revoke execute on function public.set_org_member_pin(uuid, uuid, text, text) from public, anon;
revoke execute on function public.clear_org_member_pin(uuid, uuid) from public, anon;
revoke execute on function public.list_audit_logs(uuid, text, int) from public, anon;
revoke execute on function public.update_inventory_serial(uuid, uuid, text, timestamptz, boolean, text) from public, anon;
revoke execute on function public.upsert_product_bom(uuid, uuid, jsonb) from public, anon;

grant execute on function public.set_org_member_pin(uuid, uuid, text, text) to authenticated;
grant execute on function public.clear_org_member_pin(uuid, uuid) to authenticated;
grant execute on function public.list_audit_logs(uuid, text, int) to authenticated;
grant execute on function public.update_inventory_serial(uuid, uuid, text, timestamptz, boolean, text) to authenticated;
grant execute on function public.upsert_product_bom(uuid, uuid, jsonb) to authenticated;

-- 5. Helper to validate and normalize serial_nos JSON arrays
create or replace function private.extract_serial_nos(p_raw jsonb)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  v_arr text[] := array[]::text[];
  v_elem text;
  v_clean text;
begin
  if p_raw is null or jsonb_typeof(p_raw) = 'null' then
    return v_arr;
  end if;
  if jsonb_typeof(p_raw) <> 'array' then
    raise exception 'INVALID_PAYLOAD: serial_nos must be a JSON array';
  end if;

  for v_elem in select jsonb_array_elements_text(p_raw) loop
    v_clean := trim(coalesce(v_elem, ''));
    if v_clean = '' then
      raise exception 'INVALID_SERIAL: serial number cannot be empty';
    end if;
    if v_clean = any(v_arr) then
      raise exception 'DUPLICATE_SERIAL: duplicate serial % in payload', v_clean;
    end if;
    v_arr := array_append(v_arr, v_clean);
  end loop;

  return v_arr;
end;
$$;

revoke execute on function private.extract_serial_nos(jsonb) from public, anon, authenticated;

-- 6. Extend private.apply_po_receive with serial number enforcement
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
  v_prod public.products%rowtype;
  v_prod_id uuid;
  v_recv_base bigint;
  v_lot_code text;
  v_expires_at timestamptz;
  v_lot_id uuid;
  v_serials text[];
  v_serial text;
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

    select * into v_prod from public.products
    where id = v_prod_id and org_id = p_org_id;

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

    v_lot_id := null;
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

    if coalesce(v_prod.track_serials, false) then
      v_serials := private.extract_serial_nos(v_line -> 'serial_nos');
      if coalesce(array_length(v_serials, 1), 0) <> v_recv_base then
        raise exception 'SERIAL_COUNT_MISMATCH: expected % serials for product %, got %',
          v_recv_base, v_prod_id, coalesce(array_length(v_serials, 1), 0);
      end if;

      foreach v_serial in array v_serials loop
        if exists (
          select 1 from public.inventory_serials
          where org_id = p_org_id and product_id = v_prod_id and serial_no = v_serial
        ) then
          raise exception 'DUPLICATE_SERIAL: serial % already exists for product %', v_serial, v_prod_id;
        end if;

        insert into public.inventory_serials (
          org_id, product_id, serial_no, node_id, lot_id, status, unit_cost_minor, updated_at
        ) values (
          p_org_id, v_prod_id, v_serial, v_po.target_node_id, v_lot_id, 'in_stock', v_po_line.unit_cost_minor, now()
        );
      end loop;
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

revoke execute on function private.apply_po_receive(uuid, uuid, text, uuid, timestamptz, jsonb, uuid) from public, anon, authenticated;

-- 7. Extend private.apply_commercial_pos_sale with serials, virtual kit explosion + COGS rollup, and authorizer audit
create or replace function private.apply_commercial_pos_sale(
  p_org_id uuid,
  p_user_id uuid,
  p_device_id text,
  p_idem_key uuid,
  p_occurred_at timestamptz,
  p_payload jsonb,
  p_can_override_price boolean,
  p_customer_id uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_terminal record;
  v_sale_id uuid;
  v_receipt_no text;
  v_shift_id uuid;
  v_shift public.pos_shifts%rowtype;
  v_authorizer_user_id uuid;
  v_effective_override boolean := p_can_override_price;
  v_sale_customer_id uuid;
  v_cust public.customers%rowtype;
  v_customer_name text;
  v_promo_code text;
  v_promo public.promotions%rowtype;
  v_promo_discount_minor bigint := 0;
  v_eligible_subtotal_minor bigint := 0;
  v_loyalty_redeemed bigint := 0;
  v_loyalty_earned bigint := 0;
  v_loyalty_earn_rate int := 1;
  v_loyalty_point_value int := 1;
  v_loyalty_discount_minor bigint := 0;
  v_manual_discount_minor bigint := 0;
  v_line jsonb;
  v_prod public.products%rowtype;
  v_prod_id uuid;
  v_prod_cat_id uuid;
  v_uom_id uuid;
  v_qty_base bigint;
  v_input_qty bigint;
  v_catalog_price_minor bigint;
  v_tier_price_minor bigint;
  v_expected_price_minor bigint;
  v_unit_price_minor bigint;
  v_line_total_minor bigint;
  v_line_discount_minor bigint;
  v_line_tax_minor bigint;
  v_line_unit_cost_minor bigint;
  v_serials text[];
  v_serial text;
  v_ser_row public.inventory_serials%rowtype;
  v_bom record;
  v_bom_count int;
  v_subtotal_minor bigint := 0;
  v_discount_minor bigint;
  v_tax_minor bigint;
  v_tax_inclusive boolean;
  v_expected_total_minor bigint;
  v_declared_total_minor bigint;
  v_max_cashier_discount_bps int := 0;
  v_payment jsonb;
  v_pay_method text;
  v_pay_amount bigint;
  v_tendered_minor bigint := 0;
  v_cash_paid_minor bigint := 0;
  v_store_credit_used bigint := 0;
  v_change_minor bigint := 0;
  v_next_credit bigint;
  v_next_points bigint;
begin
  if jsonb_typeof(p_payload -> 'lines') <> 'array' or jsonb_array_length(p_payload -> 'lines') = 0 then
    raise exception 'INVALID_PAYLOAD: pos_sale requires at least one line';
  end if;
  if jsonb_array_length(p_payload -> 'lines') > 500 then
    raise exception 'LINES_TOO_LARGE: max 500 lines per event';
  end if;

  select * into v_terminal
  from public.pos_terminals
  where id = (p_payload ->> 'pos_terminal_id')::uuid
    and org_id = p_org_id
    and is_active = true;

  if v_terminal is null then
    raise exception 'POS_NOT_FOUND: active POS terminal not found';
  end if;
  if not private.can_access_node(p_org_id, v_terminal.stock_node_id) then
    raise exception 'FORBIDDEN: user cannot sell from POS stock node';
  end if;
  if not private.is_physical_org_node(p_org_id, v_terminal.stock_node_id) then
    raise exception 'INVALID_NODE: POS stock node must be active';
  end if;

  v_authorizer_user_id := nullif(p_payload ->> 'authorizer_user_id', '')::uuid;
  if v_authorizer_user_id is not null then
    if not exists (
      select 1 from public.org_members
      where org_id = p_org_id
        and user_id = v_authorizer_user_id
        and role in ('owner', 'admin', 'warehouse_manager', 'location_manager')
    ) then
      raise exception 'FORBIDDEN: authorizer % lacks override role', v_authorizer_user_id;
    end if;
    v_effective_override := true;
  end if;

  v_shift_id := nullif(p_payload ->> 'shift_id', '')::uuid;
  if v_shift_id is not null then
    select * into v_shift
    from public.pos_shifts
    where id = v_shift_id
      and org_id = p_org_id
      and pos_terminal_id = v_terminal.id
    for update;
    if not found then
      raise exception 'SHIFT_NOT_FOUND: POS shift % not found for terminal', v_shift_id;
    end if;
  end if;

  select
    coalesce(max_cashier_discount_bps, 1000),
    coalesce(loyalty_earn_pts_per_major, 1),
    coalesce(loyalty_point_value_minor, 1)
  into v_max_cashier_discount_bps, v_loyalty_earn_rate, v_loyalty_point_value
  from public.org_settings
  where org_id = p_org_id;

  v_max_cashier_discount_bps := coalesce(v_max_cashier_discount_bps, 1000);
  v_loyalty_earn_rate := coalesce(v_loyalty_earn_rate, 1);
  v_loyalty_point_value := coalesce(v_loyalty_point_value, 1);

  v_sale_customer_id := nullif(p_payload ->> 'customer_id', '')::uuid;
  v_promo_code := nullif(upper(trim(coalesce(p_payload ->> 'promo_code', ''))), '');
  v_loyalty_redeemed := greatest(0, coalesce(nullif(p_payload ->> 'loyalty_points_redeemed', '')::bigint, 0));

  if v_sale_customer_id is not null then
    select * into v_cust
    from public.customers
    where id = v_sale_customer_id and org_id = p_org_id
    for update;
    if not found then
      raise exception 'CUSTOMER_NOT_FOUND: customer % not found in org', v_sale_customer_id;
    end if;
    if not v_cust.is_active then
      raise exception 'CUSTOMER_INACTIVE: customer % is inactive', v_sale_customer_id;
    end if;
    if v_loyalty_redeemed > v_cust.loyalty_points then
      raise exception 'INSUFFICIENT_LOYALTY_POINTS: requested % points, available %', v_loyalty_redeemed, v_cust.loyalty_points;
    end if;
    v_customer_name := coalesce(nullif(trim(coalesce(p_payload ->> 'customer_name', '')), ''), v_cust.name);
  else
    if v_loyalty_redeemed > 0 then
      raise exception 'LOYALTY_REQUIRES_CUSTOMER: cannot redeem loyalty points without customer_id';
    end if;
    v_customer_name := nullif(trim(coalesce(p_payload ->> 'customer_name', '')), '');
  end if;

  if v_promo_code is not null then
    select * into v_promo
    from public.promotions
    where org_id = p_org_id
      and upper(code) = v_promo_code
      and is_active = true
      and (starts_at is null or starts_at <= p_occurred_at)
      and (ends_at is null or ends_at >= p_occurred_at);
    if not found then
      raise exception 'PROMO_NOT_FOUND: active promotion % not found', v_promo_code;
    end if;
  end if;

  v_sale_id := coalesce(nullif(p_payload ->> 'sale_id', '')::uuid, gen_random_uuid());
  v_receipt_no := coalesce(nullif(p_payload ->> 'receipt_no', ''), 'RCP-' || left(replace(v_sale_id::text, '-', ''), 12));
  v_discount_minor := greatest(0, coalesce(nullif(p_payload ->> 'discount_minor', '')::bigint, 0));
  v_tax_minor := greatest(0, coalesce(nullif(p_payload ->> 'tax_minor', '')::bigint, 0));
  v_tax_inclusive := coalesce((p_payload ->> 'tax_inclusive')::boolean, false);
  v_declared_total_minor := nullif(p_payload ->> 'total_minor', '')::bigint;

  insert into public.pos_sales (
    id, org_id, pos_terminal_id, location_node_id, stock_node_id,
    shift_id, receipt_no, subtotal_minor, discount_minor, tax_minor, tax_inclusive,
    total_minor, tendered_minor, change_minor, customer_id, customer_name, promo_code,
    loyalty_points_earned, loyalty_points_redeemed, authorizer_user_id, notes,
    status, idempotency_key, sold_by, device_id, sold_at
  )
  values (
    v_sale_id,
    p_org_id,
    v_terminal.id,
    v_terminal.location_node_id,
    v_terminal.stock_node_id,
    v_shift_id,
    v_receipt_no,
    0,
    v_discount_minor,
    v_tax_minor,
    v_tax_inclusive,
    coalesce(v_declared_total_minor, 0),
    0,
    0,
    v_sale_customer_id,
    v_customer_name,
    v_promo_code,
    0,
    v_loyalty_redeemed,
    v_authorizer_user_id,
    nullif(trim(coalesce(p_payload ->> 'notes', '')), ''),
    'completed',
    p_idem_key,
    p_user_id,
    p_device_id,
    p_occurred_at
  );

  for v_line in
    select elem
    from jsonb_array_elements(p_payload -> 'lines') as elem
    order by coalesce(elem ->> 'product_id', '')
  loop
    v_prod_id := (v_line ->> 'product_id')::uuid;
    select * into v_prod
    from public.products
    where id = v_prod_id and org_id = p_org_id;
    if not found then
      raise exception 'PRODUCT_NOT_FOUND: product % not found in org', v_prod_id;
    end if;

    v_uom_id := nullif(v_line ->> 'product_uom_id', '')::uuid;
    v_qty_base := private.resolve_qty_base(
      p_org_id,
      v_prod_id,
      v_uom_id,
      nullif(v_line ->> 'input_qty', '')::bigint,
      nullif(v_line ->> 'qty_base', '')::bigint,
      true
    );
    v_input_qty := coalesce(nullif(v_line ->> 'input_qty', '')::bigint, v_qty_base);

    v_tier_price_minor := null;
    if v_uom_id is not null then
      select coalesce(u.sell_price_minor, p.price_minor * u.multiplier_to_base), p.category_id
      into v_catalog_price_minor, v_prod_cat_id
      from public.product_uoms u
      join public.products p on p.id = u.product_id and p.org_id = u.org_id
      where u.id = v_uom_id
        and u.org_id = p_org_id
        and u.product_id = v_prod_id;

      if v_sale_customer_id is not null then
        select tp.price_minor into v_tier_price_minor
        from public.product_tier_prices tp
        where tp.org_id = p_org_id
          and tp.product_id = v_prod_id
          and tp.product_uom_id = v_uom_id
          and tp.tier_code = v_cust.tier_code;
      end if;
    else
      v_catalog_price_minor := v_prod.price_minor;
      v_prod_cat_id := v_prod.category_id;

      if v_sale_customer_id is not null then
        select tp.price_minor into v_tier_price_minor
        from public.product_tier_prices tp
        join public.product_uoms u on u.id = tp.product_uom_id and u.org_id = tp.org_id
        where tp.org_id = p_org_id
          and tp.product_id = v_prod_id
          and u.multiplier_to_base = 1
          and tp.tier_code = v_cust.tier_code
        limit 1;
      end if;
    end if;

    v_expected_price_minor := coalesce(v_tier_price_minor, v_catalog_price_minor);
    v_unit_price_minor := coalesce(nullif(v_line ->> 'unit_price_minor', '')::bigint, v_expected_price_minor);
    if v_unit_price_minor < 0 then
      raise exception 'INVALID_PRICE: unit_price_minor must be >= 0';
    end if;
    if v_unit_price_minor <> v_catalog_price_minor
       and (v_tier_price_minor is null or v_unit_price_minor <> v_tier_price_minor)
       and not v_effective_override then
      raise exception 'FORBIDDEN: cashiers cannot override catalog unit price (expected %, got %)',
        v_expected_price_minor, v_unit_price_minor;
    end if;

    if v_line ? 'line_total_minor' and v_line ->> 'line_total_minor' is not null then
      v_line_total_minor := (v_line ->> 'line_total_minor')::bigint;
      if v_line_total_minor <> (v_input_qty * v_unit_price_minor) then
        raise exception 'TOTAL_MISMATCH: line_total_minor % does not equal % * %',
          v_line_total_minor, v_input_qty, v_unit_price_minor;
      end if;
    else
      v_line_total_minor := v_input_qty * v_unit_price_minor;
    end if;

    v_line_discount_minor := greatest(0, coalesce(nullif(v_line ->> 'discount_minor', '')::bigint, 0));
    v_line_tax_minor := greatest(0, coalesce(nullif(v_line ->> 'tax_minor', '')::bigint, 0));
    v_subtotal_minor := v_subtotal_minor + v_line_total_minor;

    if v_promo_code is not null then
      if v_promo.category_id is null or v_promo.category_id = v_prod_cat_id then
        v_eligible_subtotal_minor := v_eligible_subtotal_minor + v_line_total_minor;
      end if;
    end if;

    v_serials := array[]::text[];
    v_line_unit_cost_minor := 0;

    if v_prod.kit_mode = 'virtual' then
      v_bom_count := 0;
      for v_bom in
        select
          b.component_product_id,
          b.qty_base as comp_qty_base,
          coalesce(sv.avg_unit_cost_minor, cp.cost_minor, 0) as comp_cost_minor
        from public.product_bom_components b
        join public.products cp on cp.id = b.component_product_id and cp.org_id = b.org_id
        left join public.stock_valuations sv
          on sv.org_id = b.org_id
         and sv.node_id = v_terminal.stock_node_id
         and sv.product_id = b.component_product_id
        where b.org_id = p_org_id
          and b.parent_product_id = v_prod_id
        order by b.component_product_id
      loop
        v_bom_count := v_bom_count + 1;
        v_line_unit_cost_minor := v_line_unit_cost_minor + (v_bom.comp_qty_base * greatest(0, v_bom.comp_cost_minor));
        perform private.post_double_entry_movement(
          p_org_id => p_org_id,
          p_from_node_id => v_terminal.stock_node_id,
          p_to_node_id => p_customer_id,
          p_product_id => v_bom.component_product_id,
          p_qty_base => v_bom.comp_qty_base * v_qty_base,
          p_reason => 'pos_sale',
          p_idempotency_key => p_idem_key,
          p_reference_type => 'pos_sale',
          p_reference_id => v_sale_id,
          p_created_by => p_user_id,
          p_device_id => p_device_id,
          p_occurred_at => p_occurred_at,
          p_enforce_non_negative => false,
          p_record_negative_discrepancy => true,
          p_note => 'Virtual kit ' || v_prod.sku
        );
      end loop;

      if v_bom_count = 0 then
        raise exception 'EMPTY_KIT_BOM: virtual kit % has no BOM components', v_prod.sku;
      end if;
    else
      select coalesce(sv.avg_unit_cost_minor, v_prod.cost_minor, 0)
      into v_line_unit_cost_minor
      from public.stock_valuations sv
      where sv.org_id = p_org_id
        and sv.node_id = v_terminal.stock_node_id
        and sv.product_id = v_prod_id;

      v_line_unit_cost_minor := greatest(0, coalesce(v_line_unit_cost_minor, v_prod.cost_minor, 0));

      if coalesce(v_prod.track_serials, false) then
        v_serials := private.extract_serial_nos(v_line -> 'serial_nos');
        if coalesce(array_length(v_serials, 1), 0) <> v_qty_base then
          raise exception 'SERIAL_COUNT_MISMATCH: expected % serials for product %, got %',
            v_qty_base, v_prod_id, coalesce(array_length(v_serials, 1), 0);
        end if;

        foreach v_serial in array v_serials loop
          select * into v_ser_row
          from public.inventory_serials
          where org_id = p_org_id
            and product_id = v_prod_id
            and serial_no = v_serial
            and status = 'in_stock'
            and node_id = v_terminal.stock_node_id
          for update;

          if not found then
            raise exception 'SERIAL_NOT_AVAILABLE: serial % is not in stock at POS node', v_serial;
          end if;

          update public.inventory_serials
          set status = 'sold',
              node_id = null,
              last_sale_id = v_sale_id,
              updated_at = now()
          where id = v_ser_row.id and org_id = p_org_id;
        end loop;
      end if;

      perform private.post_double_entry_movement(
        p_org_id => p_org_id,
        p_from_node_id => v_terminal.stock_node_id,
        p_to_node_id => p_customer_id,
        p_product_id => v_prod_id,
        p_qty_base => v_qty_base,
        p_reason => 'pos_sale',
        p_idempotency_key => p_idem_key,
        p_input_uom_id => v_uom_id,
        p_input_qty => v_input_qty,
        p_reference_type => 'pos_sale',
        p_reference_id => v_sale_id,
        p_created_by => p_user_id,
        p_device_id => p_device_id,
        p_occurred_at => p_occurred_at,
        p_enforce_non_negative => false,
        p_record_negative_discrepancy => true
      );
    end if;

    insert into public.pos_sale_lines (
      org_id, sale_id, product_id, product_uom_id,
      input_qty, qty_base, unit_price_minor, line_total_minor,
      discount_minor, tax_minor, unit_cost_minor, serial_nos
    )
    values (
      p_org_id,
      v_sale_id,
      v_prod_id,
      v_uom_id,
      v_input_qty,
      v_qty_base,
      v_unit_price_minor,
      v_line_total_minor,
      v_line_discount_minor,
      v_line_tax_minor,
      v_line_unit_cost_minor,
      to_jsonb(v_serials)
    );
  end loop;

  if v_promo_code is not null then
    if v_subtotal_minor < v_promo.min_subtotal_minor then
      raise exception 'PROMO_MIN_SUBTOTAL: subtotal % is below promo minimum %', v_subtotal_minor, v_promo.min_subtotal_minor;
    end if;
    if v_promo.promo_type = 'percent_bps' then
      v_promo_discount_minor := ((v_eligible_subtotal_minor * v_promo.value_int) + 5000) / 10000;
    else
      v_promo_discount_minor := least(v_eligible_subtotal_minor, v_promo.value_int);
    end if;
  end if;

  v_loyalty_discount_minor := v_loyalty_redeemed * v_loyalty_point_value;

  if v_discount_minor > v_subtotal_minor then
    raise exception 'INVALID_DISCOUNT: discount_minor % exceeds subtotal_minor %',
      v_discount_minor, v_subtotal_minor;
  end if;

  v_manual_discount_minor := greatest(0, v_discount_minor - v_promo_discount_minor - v_loyalty_discount_minor);
  if v_manual_discount_minor > 0 and not v_effective_override then
    if ((v_subtotal_minor * coalesce(v_max_cashier_discount_bps, 0)) + 5000) / 10000 < v_manual_discount_minor then
      raise exception 'FORBIDDEN: discount exceeds cashier discount cap';
    end if;
  end if;

  v_expected_total_minor := case
    when v_tax_inclusive then v_subtotal_minor - v_discount_minor
    else v_subtotal_minor - v_discount_minor + v_tax_minor
  end;

  if v_declared_total_minor is not null and v_declared_total_minor <> v_expected_total_minor then
    raise exception 'TOTAL_MISMATCH: sale total_minor % does not match expected %',
      v_declared_total_minor, v_expected_total_minor;
  end if;

  if jsonb_typeof(p_payload -> 'payments') = 'array' and jsonb_array_length(p_payload -> 'payments') > 0 then
    for v_payment in select * from jsonb_array_elements(p_payload -> 'payments') loop
      v_pay_method := coalesce(nullif(trim(v_payment ->> 'payment_method'), ''), 'cash');
      v_pay_amount := coalesce((v_payment ->> 'amount_minor')::bigint, 0);
      if v_pay_amount <= 0 then
        raise exception 'INVALID_PAYMENT: payment amount_minor must be > 0';
      end if;
      v_tendered_minor := v_tendered_minor + v_pay_amount;
      if v_pay_method = 'cash' then
        v_cash_paid_minor := v_cash_paid_minor + v_pay_amount;
      elsif v_pay_method = 'store_credit' then
        v_store_credit_used := v_store_credit_used + v_pay_amount;
      end if;
      insert into public.pos_sale_payments (
        org_id, sale_id, payment_method, amount_minor, reference_no
      ) values (
        p_org_id,
        v_sale_id,
        v_pay_method,
        v_pay_amount,
        nullif(trim(coalesce(v_payment ->> 'reference_no', '')), '')
      );
    end loop;

    if v_tendered_minor < v_expected_total_minor then
      raise exception 'INSUFFICIENT_PAYMENT: tendered % is less than total %',
        v_tendered_minor, v_expected_total_minor;
    end if;
    v_change_minor := v_tendered_minor - v_expected_total_minor;
  else
    v_tendered_minor := v_expected_total_minor;
    v_cash_paid_minor := v_expected_total_minor;
    v_change_minor := 0;
  end if;

  if v_store_credit_used > 0 then
    if v_sale_customer_id is null then
      raise exception 'STORE_CREDIT_REQUIRES_CUSTOMER: store_credit payment requires customer_id';
    end if;
    if (v_cust.store_credit_minor + v_cust.credit_limit_minor) < v_store_credit_used then
      raise exception 'INSUFFICIENT_STORE_CREDIT: available credit % is less than %',
        (v_cust.store_credit_minor + v_cust.credit_limit_minor), v_store_credit_used;
    end if;
    v_next_credit := v_cust.store_credit_minor - v_store_credit_used;
    update public.customers
    set store_credit_minor = v_next_credit, updated_at = now()
    where id = v_sale_customer_id and org_id = p_org_id;

    insert into public.customer_credit_ledger (
      org_id, customer_id, entry_type, delta_minor, balance_after_minor,
      reference_sale_id, note, created_by, occurred_at
    ) values (
      p_org_id, v_sale_customer_id, 'sale_redeem', -v_store_credit_used, v_next_credit,
      v_sale_id, 'POS sale ' || v_receipt_no, p_user_id, p_occurred_at
    );
  end if;

  if v_sale_customer_id is not null then
    v_loyalty_earned := (greatest(0, v_expected_total_minor) / 100) * v_loyalty_earn_rate;
    v_next_points := v_cust.loyalty_points;

    if v_loyalty_redeemed > 0 then
      v_next_points := v_next_points - v_loyalty_redeemed;
      insert into public.customer_loyalty_ledger (
        org_id, customer_id, entry_type, delta_points, points_after,
        reference_sale_id, note, occurred_at
      ) values (
        p_org_id, v_sale_customer_id, 'sale_redeem', -v_loyalty_redeemed, v_next_points,
        v_sale_id, 'POS sale ' || v_receipt_no, p_occurred_at
      );
    end if;

    if v_loyalty_earned > 0 then
      v_next_points := v_next_points + v_loyalty_earned;
      insert into public.customer_loyalty_ledger (
        org_id, customer_id, entry_type, delta_points, points_after,
        reference_sale_id, note, occurred_at
      ) values (
        p_org_id, v_sale_customer_id, 'sale_earn', v_loyalty_earned, v_next_points,
        v_sale_id, 'POS sale ' || v_receipt_no, p_occurred_at
      );
    end if;

    if v_loyalty_redeemed > 0 or v_loyalty_earned > 0 then
      update public.customers
      set loyalty_points = v_next_points, updated_at = now()
      where id = v_sale_customer_id and org_id = p_org_id;
    end if;
  end if;

  update public.pos_sales
  set
    subtotal_minor = v_subtotal_minor,
    total_minor = v_expected_total_minor,
    tendered_minor = v_tendered_minor,
    change_minor = v_change_minor,
    loyalty_points_earned = v_loyalty_earned,
    loyalty_points_redeemed = v_loyalty_redeemed
  where id = v_sale_id and org_id = p_org_id;

  if v_shift_id is not null then
    if v_shift.status = 'open' then
      update public.pos_shifts
      set expected_cash_minor = expected_cash_minor + (v_cash_paid_minor - v_change_minor)
      where id = v_shift_id and org_id = p_org_id;
    end if;
  end if;

  if v_authorizer_user_id is not null then
    perform private.record_audit_log(
      p_org_id,
      p_user_id,
      v_authorizer_user_id,
      'pos_override_sale',
      'pos_sale',
      v_sale_id::text,
      'Manager-authorized POS override on ' || v_receipt_no,
      jsonb_build_object('discount_minor', v_discount_minor, 'total_minor', v_expected_total_minor)
    );
  end if;
end;
$$;

revoke execute on function private.apply_commercial_pos_sale(uuid, uuid, text, uuid, timestamptz, jsonb, boolean, uuid) from public, anon, authenticated;

-- 8. Extend private.dispatch_pos_offline_event for virtual kit void, serial void restore, and audit log
create or replace function private.dispatch_pos_offline_event(
  p_org_id uuid,
  p_user_id uuid,
  p_device_id text,
  p_idem_key uuid,
  p_event_type text,
  p_occurred_at timestamptz,
  p_payload jsonb,
  p_customer_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_terminal public.pos_terminals%rowtype;
  v_shift public.pos_shifts%rowtype;
  v_sale public.pos_sales%rowtype;
  v_sale_line public.pos_sale_lines%rowtype;
  v_prod public.products%rowtype;
  v_bom record;
  v_cust public.customers%rowtype;
  v_shift_id uuid;
  v_terminal_id uuid;
  v_float_minor bigint;
  v_movement_id uuid;
  v_move_type text;
  v_amount_minor bigint;
  v_counted_minor bigint;
  v_sale_id uuid;
  v_reason text;
  v_authorizer_user_id uuid;
  v_serials text[];
  v_serial text;
  v_cash_net bigint := 0;
  v_sc_refund bigint := 0;
  v_next_credit bigint;
  v_next_points bigint;
  v_clawback bigint;
begin
  if p_event_type = 'pos_shift_open' then
    v_shift_id := coalesce(nullif(p_payload ->> 'shift_id', '')::uuid, gen_random_uuid());
    v_terminal_id := (p_payload ->> 'pos_terminal_id')::uuid;
    v_float_minor := coalesce(nullif(p_payload ->> 'opening_float_minor', '')::bigint, 0);

    if v_float_minor < 0 then
      raise exception 'INVALID_INPUT: opening_float_minor must be >= 0';
    end if;

    select * into v_terminal
    from public.pos_terminals
    where id = v_terminal_id and org_id = p_org_id and is_active = true;
    if not found then
      raise exception 'POS_NOT_FOUND: active POS terminal not found';
    end if;

    if not private.can_access_node(p_org_id, v_terminal.location_node_id)
       and not private.can_access_node(p_org_id, v_terminal.stock_node_id) then
      raise exception 'FORBIDDEN: terminal is outside caller scope';
    end if;

    if exists (
      select 1 from public.pos_shifts
      where org_id = p_org_id and pos_terminal_id = v_terminal_id and status = 'open'
    ) then
      raise exception 'SHIFT_ALREADY_OPEN: an open shift already exists on terminal %', v_terminal_id;
    end if;

    insert into public.pos_shifts (
      id, org_id, pos_terminal_id, cashier_user_id, status,
      opening_float_minor, expected_cash_minor, opened_at, notes
    ) values (
      v_shift_id, p_org_id, v_terminal_id, p_user_id, 'open',
      v_float_minor, v_float_minor, p_occurred_at, coalesce(trim(p_payload ->> 'notes'), '')
    );
    return true;

  elsif p_event_type = 'pos_cash_movement' then
    v_movement_id := coalesce(nullif(p_payload ->> 'movement_id', '')::uuid, gen_random_uuid());
    v_shift_id := (p_payload ->> 'shift_id')::uuid;
    v_move_type := p_payload ->> 'movement_type';
    v_amount_minor := coalesce(nullif(p_payload ->> 'amount_minor', '')::bigint, 0);

    if v_amount_minor <= 0 then
      raise exception 'INVALID_INPUT: amount_minor must be > 0';
    end if;
    if v_move_type not in ('paid_in', 'paid_out', 'safe_drop') then
      raise exception 'INVALID_INPUT: unsupported movement_type %', v_move_type;
    end if;

    select * into v_shift
    from public.pos_shifts
    where id = v_shift_id and org_id = p_org_id and status = 'open'
    for update;
    if not found then
      raise exception 'SHIFT_NOT_FOUND: open POS shift % not found', v_shift_id;
    end if;

    select * into v_terminal from public.pos_terminals where id = v_shift.pos_terminal_id;
    if not private.can_access_node(p_org_id, v_terminal.location_node_id)
       and not private.can_access_node(p_org_id, v_terminal.stock_node_id) then
      raise exception 'FORBIDDEN: shift terminal is outside caller scope';
    end if;

    insert into public.pos_shift_cash_movements (
      id, org_id, shift_id, movement_type, amount_minor, reason, created_by, occurred_at
    ) values (
      v_movement_id, p_org_id, v_shift_id, v_move_type, v_amount_minor,
      coalesce(trim(p_payload ->> 'reason'), ''), p_user_id, p_occurred_at
    );

    update public.pos_shifts
    set expected_cash_minor = expected_cash_minor + case when v_move_type = 'paid_in' then v_amount_minor else -v_amount_minor end
    where id = v_shift_id and org_id = p_org_id;
    return true;

  elsif p_event_type = 'pos_shift_close' then
    v_shift_id := (p_payload ->> 'shift_id')::uuid;
    v_counted_minor := nullif(p_payload ->> 'counted_cash_minor', '')::bigint;
    if v_counted_minor is null or v_counted_minor < 0 then
      raise exception 'INVALID_INPUT: counted_cash_minor must be >= 0';
    end if;

    select * into v_shift
    from public.pos_shifts
    where id = v_shift_id and org_id = p_org_id and status = 'open'
    for update;
    if not found then
      raise exception 'SHIFT_NOT_FOUND: open POS shift % not found', v_shift_id;
    end if;

    select * into v_terminal from public.pos_terminals where id = v_shift.pos_terminal_id;
    if not private.can_access_node(p_org_id, v_terminal.location_node_id)
       and not private.can_access_node(p_org_id, v_terminal.stock_node_id) then
      raise exception 'FORBIDDEN: shift terminal is outside caller scope';
    end if;

    update public.pos_shifts
    set
      status = 'closed',
      counted_cash_minor = v_counted_minor,
      cash_variance_minor = v_counted_minor - expected_cash_minor,
      closed_at = p_occurred_at,
      notes = case
        when length(trim(coalesce(p_payload ->> 'notes', ''))) > 0 then trim(p_payload ->> 'notes')
        else notes
      end
    where id = v_shift_id and org_id = p_org_id;
    return true;

  elsif p_event_type = 'pos_void' then
    v_sale_id := (p_payload ->> 'sale_id')::uuid;
    v_reason := nullif(trim(coalesce(p_payload ->> 'reason', '')), '');
    v_authorizer_user_id := nullif(p_payload ->> 'authorizer_user_id', '')::uuid;

    if v_authorizer_user_id is not null then
      if not exists (
        select 1 from public.org_members
        where org_id = p_org_id
          and user_id = v_authorizer_user_id
          and role in ('owner', 'admin', 'warehouse_manager', 'location_manager')
      ) then
        raise exception 'FORBIDDEN: authorizer % lacks void permission', v_authorizer_user_id;
      end if;
    elsif not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager']) then
      raise exception 'FORBIDDEN: insufficient permission to void POS sale';
    end if;

    select * into v_sale
    from public.pos_sales
    where id = v_sale_id and org_id = p_org_id
    for update;
    if not found then
      raise exception 'SALE_NOT_FOUND: POS sale % not found', v_sale_id;
    end if;

    if not private.can_access_node(p_org_id, v_sale.stock_node_id)
       and not private.can_access_node(p_org_id, v_sale.location_node_id) then
      raise exception 'FORBIDDEN: sale is outside caller scope';
    end if;

    if v_sale.status <> 'completed' then
      raise exception 'SALE_CANNOT_VOID: sale % has status %', v_sale_id, v_sale.status;
    end if;

    if exists (
      select 1 from public.pos_sale_lines
      where org_id = p_org_id and sale_id = v_sale_id and returned_base > 0
    ) then
      raise exception 'SALE_HAS_RETURNS: sale % already has returned items', v_sale_id;
    end if;

    for v_sale_line in
      select * from public.pos_sale_lines
      where org_id = p_org_id and sale_id = v_sale_id
      order by id
    loop
      select * into v_prod
      from public.products
      where id = v_sale_line.product_id and org_id = p_org_id;

      if v_prod.kit_mode = 'virtual' then
        for v_bom in
          select component_product_id, qty_base as comp_qty_base
          from public.product_bom_components
          where org_id = p_org_id and parent_product_id = v_sale_line.product_id
          order by component_product_id
        loop
          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => p_customer_id,
            p_to_node_id => v_sale.stock_node_id,
            p_product_id => v_bom.component_product_id,
            p_qty_base => v_bom.comp_qty_base * v_sale_line.qty_base,
            p_reason => 'pos_void',
            p_idempotency_key => p_idem_key,
            p_reference_type => 'pos_sale',
            p_reference_id => v_sale_id,
            p_created_by => p_user_id,
            p_device_id => p_device_id,
            p_occurred_at => p_occurred_at,
            p_note => coalesce(v_reason, 'Void virtual kit ' || v_prod.sku)
          );
        end loop;
      else
        if jsonb_array_length(coalesce(v_sale_line.serial_nos, '[]'::jsonb)) > 0 then
          v_serials := private.extract_serial_nos(v_sale_line.serial_nos);
          foreach v_serial in array v_serials loop
            update public.inventory_serials
            set status = 'in_stock',
                node_id = v_sale.stock_node_id,
                last_sale_id = null,
                updated_at = now()
            where org_id = p_org_id
              and product_id = v_sale_line.product_id
              and serial_no = v_serial
              and status = 'sold'
              and last_sale_id = v_sale_id;
          end loop;
        end if;

        perform private.post_double_entry_movement(
          p_org_id => p_org_id,
          p_from_node_id => p_customer_id,
          p_to_node_id => v_sale.stock_node_id,
          p_product_id => v_sale_line.product_id,
          p_qty_base => v_sale_line.qty_base,
          p_reason => 'pos_void',
          p_idempotency_key => p_idem_key,
          p_input_uom_id => v_sale_line.product_uom_id,
          p_input_qty => v_sale_line.input_qty,
          p_reference_type => 'pos_sale',
          p_reference_id => v_sale_id,
          p_created_by => p_user_id,
          p_device_id => p_device_id,
          p_occurred_at => p_occurred_at,
          p_note => v_reason
        );
      end if;
    end loop;

    if v_sale.shift_id is not null then
      select * into v_shift
      from public.pos_shifts
      where id = v_sale.shift_id and org_id = p_org_id and status = 'open'
      for update;
      if found then
        if exists (
          select 1 from public.pos_sale_payments
          where org_id = p_org_id and sale_id = v_sale_id
        ) then
          select greatest(0, coalesce(sum(amount_minor) filter (where payment_method = 'cash'), 0) - coalesce(v_sale.change_minor, 0))
          into v_cash_net
          from public.pos_sale_payments
          where org_id = p_org_id and sale_id = v_sale_id;
        else
          v_cash_net := v_sale.total_minor;
        end if;
        if v_cash_net > 0 then
          update public.pos_shifts
          set expected_cash_minor = expected_cash_minor - v_cash_net
          where id = v_shift.id and org_id = p_org_id;
        end if;
      end if;
    end if;

    if v_sale.customer_id is not null then
      select coalesce(sum(amount_minor), 0) into v_sc_refund
      from public.pos_sale_payments
      where org_id = p_org_id and sale_id = v_sale_id and payment_method = 'store_credit';

      if v_sc_refund > 0 or coalesce(v_sale.loyalty_points_redeemed, 0) > 0 or coalesce(v_sale.loyalty_points_earned, 0) > 0 then
        select * into v_cust
        from public.customers
        where id = v_sale.customer_id and org_id = p_org_id
        for update;

        if found then
          if v_sc_refund > 0 then
            v_next_credit := v_cust.store_credit_minor + v_sc_refund;
            update public.customers
            set store_credit_minor = v_next_credit, updated_at = now()
            where id = v_cust.id and org_id = p_org_id;

            insert into public.customer_credit_ledger (
              org_id, customer_id, entry_type, delta_minor, balance_after_minor,
              reference_sale_id, note, created_by, occurred_at
            ) values (
              p_org_id, v_cust.id, 'return_refund', v_sc_refund, v_next_credit,
              v_sale_id, coalesce(v_reason, 'Void POS sale ' || v_sale.receipt_no), p_user_id, p_occurred_at
            );
          end if;

          v_next_points := v_cust.loyalty_points;
          if coalesce(v_sale.loyalty_points_redeemed, 0) > 0 then
            v_next_points := v_next_points + v_sale.loyalty_points_redeemed;
            insert into public.customer_loyalty_ledger (
              org_id, customer_id, entry_type, delta_points, points_after,
              reference_sale_id, note, occurred_at
            ) values (
              p_org_id, v_cust.id, 'adjustment', v_sale.loyalty_points_redeemed, v_next_points,
              v_sale_id, 'Restore redeemed points on void ' || v_sale.receipt_no, p_occurred_at
            );
          end if;

          if coalesce(v_sale.loyalty_points_earned, 0) > 0 then
            v_clawback := least(v_next_points, v_sale.loyalty_points_earned);
            if v_clawback > 0 then
              v_next_points := v_next_points - v_clawback;
              insert into public.customer_loyalty_ledger (
                org_id, customer_id, entry_type, delta_points, points_after,
                reference_sale_id, note, occurred_at
              ) values (
                p_org_id, v_cust.id, 'return_clawback', -v_clawback, v_next_points,
                v_sale_id, 'Clawback earned points on void ' || v_sale.receipt_no, p_occurred_at
              );
            end if;
          end if;

          if v_next_points <> v_cust.loyalty_points then
            update public.customers
            set loyalty_points = v_next_points, updated_at = now()
            where id = v_cust.id and org_id = p_org_id;
          end if;
        end if;
      end if;
    end if;

    update public.pos_sales
    set
      status = 'voided',
      void_reason = v_reason,
      voided_at = p_occurred_at,
      voided_by = coalesce(v_authorizer_user_id, p_user_id)
    where id = v_sale_id and org_id = p_org_id;

    perform private.record_audit_log(
      p_org_id,
      p_user_id,
      coalesce(v_authorizer_user_id, p_user_id),
      'pos_void',
      'pos_sale',
      v_sale_id::text,
      'Voided receipt ' || v_sale.receipt_no || coalesce(': ' || v_reason, ''),
      jsonb_build_object('receipt_no', v_sale.receipt_no, 'total_minor', v_sale.total_minor)
    );
    return true;
  end if;

  return false;
end;
$$;

revoke execute on function private.dispatch_pos_offline_event(uuid, uuid, text, uuid, text, timestamptz, jsonb, uuid) from public, anon, authenticated;

-- 9. Helper for kit_assemble and kit_disassemble events
create or replace function private.dispatch_serial_kit_event(
  p_org_id uuid,
  p_user_id uuid,
  p_device_id text,
  p_idem_key uuid,
  p_event_type text,
  p_occurred_at timestamptz,
  p_payload jsonb,
  p_adjustment_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_node_id uuid;
  v_kit_id uuid;
  v_qty_base bigint;
  v_kit public.products%rowtype;
  v_bom record;
  v_bom_count int := 0;
  v_kit_unit_cost bigint := 0;
  v_prev_kit_qty bigint := 0;
  v_prev_kit_avg bigint := 0;
  v_new_kit_avg bigint := 0;
  v_denom bigint;
  v_notes text;
  v_serials text[];
  v_serial text;
  v_ser_row public.inventory_serials%rowtype;
begin
  if p_event_type not in ('kit_assemble', 'kit_disassemble') then
    return false;
  end if;

  v_node_id := (p_payload ->> 'node_id')::uuid;
  v_kit_id := (p_payload ->> 'kit_product_id')::uuid;
  v_qty_base := coalesce(nullif(p_payload ->> 'qty_base', '')::bigint, 0);
  v_notes := nullif(trim(coalesce(p_payload ->> 'notes', '')), '');

  if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
     or not private.can_access_node(p_org_id, v_node_id) then
    raise exception 'FORBIDDEN: insufficient permission for kit assembly';
  end if;

  if not private.is_physical_org_node(p_org_id, v_node_id) then
    raise exception 'INVALID_NODE: target node must be an active physical node';
  end if;

  if v_qty_base <= 0 then
    raise exception 'INVALID_QTY: kit qty_base must be > 0';
  end if;

  select * into v_kit
  from public.products
  where id = v_kit_id and org_id = p_org_id and is_active = true;
  if not found or v_kit.kit_mode <> 'assembled' then
    raise exception 'INVALID_KIT_PRODUCT: product % must be an active assembled kit', v_kit_id;
  end if;

  if p_event_type = 'kit_assemble' then
    for v_bom in
      select
        b.component_product_id,
        b.qty_base as comp_qty_base,
        coalesce(sv.avg_unit_cost_minor, cp.cost_minor, 0) as comp_cost_minor
      from public.product_bom_components b
      join public.products cp on cp.id = b.component_product_id and cp.org_id = b.org_id
      left join public.stock_valuations sv
        on sv.org_id = b.org_id
       and sv.node_id = v_node_id
       and sv.product_id = b.component_product_id
      where b.org_id = p_org_id and b.parent_product_id = v_kit_id
      order by b.component_product_id
    loop
      v_bom_count := v_bom_count + 1;
      v_kit_unit_cost := v_kit_unit_cost + (v_bom.comp_qty_base * greatest(0, v_bom.comp_cost_minor));

      perform private.post_double_entry_movement(
        p_org_id => p_org_id,
        p_from_node_id => v_node_id,
        p_to_node_id => p_adjustment_id,
        p_product_id => v_bom.component_product_id,
        p_qty_base => v_bom.comp_qty_base * v_qty_base,
        p_reason => 'kit_assembly',
        p_idempotency_key => p_idem_key,
        p_reference_type => 'kit_assemble',
        p_reference_id => v_kit_id,
        p_created_by => p_user_id,
        p_device_id => p_device_id,
        p_occurred_at => p_occurred_at,
        p_enforce_non_negative => true,
        p_note => coalesce(v_notes, 'Assemble ' || v_kit.sku)
      );
    end loop;

    if v_bom_count = 0 then
      raise exception 'EMPTY_KIT_BOM: assembled kit % has no BOM components', v_kit.sku;
    end if;

    select coalesce(on_hand_base, 0) into v_prev_kit_qty
    from public.stock_balances
    where org_id = p_org_id and node_id = v_node_id and product_id = v_kit_id;
    v_prev_kit_qty := coalesce(v_prev_kit_qty, 0);

    select coalesce(avg_unit_cost_minor, v_kit.cost_minor, 0) into v_prev_kit_avg
    from public.stock_valuations
    where org_id = p_org_id and node_id = v_node_id and product_id = v_kit_id;
    v_prev_kit_avg := greatest(0, coalesce(v_prev_kit_avg, v_kit.cost_minor, 0));

    perform private.post_double_entry_movement(
      p_org_id => p_org_id,
      p_from_node_id => p_adjustment_id,
      p_to_node_id => v_node_id,
      p_product_id => v_kit_id,
      p_qty_base => v_qty_base,
      p_reason => 'kit_assembly',
      p_idempotency_key => p_idem_key,
      p_reference_type => 'kit_assemble',
      p_reference_id => v_kit_id,
      p_created_by => p_user_id,
      p_device_id => p_device_id,
      p_occurred_at => p_occurred_at,
      p_note => coalesce(v_notes, 'Assemble ' || v_kit.sku)
    );

    if v_prev_kit_qty <= 0 then
      v_new_kit_avg := v_kit_unit_cost;
    else
      v_denom := v_prev_kit_qty + v_qty_base;
      v_new_kit_avg := ((v_prev_kit_qty * v_prev_kit_avg) + (v_qty_base * v_kit_unit_cost) + (v_denom / 2)) / v_denom;
    end if;

    update public.stock_valuations
    set avg_unit_cost_minor = v_new_kit_avg,
        total_value_minor = greatest(0, v_prev_kit_qty + v_qty_base) * v_new_kit_avg,
        updated_at = now()
    where org_id = p_org_id and node_id = v_node_id and product_id = v_kit_id;

    if coalesce(v_kit.track_serials, false) then
      v_serials := private.extract_serial_nos(p_payload -> 'serial_nos');
      if coalesce(array_length(v_serials, 1), 0) <> v_qty_base then
        raise exception 'SERIAL_COUNT_MISMATCH: expected % serials for assembled kit %, got %',
          v_qty_base, v_kit_id, coalesce(array_length(v_serials, 1), 0);
      end if;

      foreach v_serial in array v_serials loop
        if exists (
          select 1 from public.inventory_serials
          where org_id = p_org_id and product_id = v_kit_id and serial_no = v_serial
        ) then
          raise exception 'DUPLICATE_SERIAL: serial % already exists', v_serial;
        end if;
        insert into public.inventory_serials (
          org_id, product_id, serial_no, node_id, status, unit_cost_minor, updated_at
        ) values (
          p_org_id, v_kit_id, v_serial, v_node_id, 'in_stock', v_kit_unit_cost, now()
        );
      end loop;
    end if;

    perform private.record_audit_log(
      p_org_id, p_user_id, null, 'kit_assemble', 'product', v_kit_id::text,
      'Assembled ' || v_qty_base || 'x ' || v_kit.sku,
      jsonb_build_object('node_id', v_node_id, 'qty_base', v_qty_base, 'unit_cost_minor', v_kit_unit_cost)
    );
    return true;
  else
    select count(*) into v_bom_count
    from public.product_bom_components
    where org_id = p_org_id and parent_product_id = v_kit_id;
    if v_bom_count = 0 then
      raise exception 'EMPTY_KIT_BOM: assembled kit % has no BOM components', v_kit.sku;
    end if;

    if coalesce(v_kit.track_serials, false) then
      v_serials := private.extract_serial_nos(p_payload -> 'serial_nos');
      if coalesce(array_length(v_serials, 1), 0) <> v_qty_base then
        raise exception 'SERIAL_COUNT_MISMATCH: expected % serials for disassembled kit %, got %',
          v_qty_base, v_kit_id, coalesce(array_length(v_serials, 1), 0);
      end if;

      foreach v_serial in array v_serials loop
        select * into v_ser_row
        from public.inventory_serials
        where org_id = p_org_id
          and product_id = v_kit_id
          and serial_no = v_serial
          and status = 'in_stock'
          and node_id = v_node_id
        for update;
        if not found then
          raise exception 'SERIAL_NOT_AVAILABLE: serial % not in stock at node', v_serial;
        end if;
        update public.inventory_serials
        set status = 'scrapped', node_id = null, updated_at = now()
        where id = v_ser_row.id and org_id = p_org_id;
      end loop;
    end if;

    perform private.post_double_entry_movement(
      p_org_id => p_org_id,
      p_from_node_id => v_node_id,
      p_to_node_id => p_adjustment_id,
      p_product_id => v_kit_id,
      p_qty_base => v_qty_base,
      p_reason => 'kit_assembly',
      p_idempotency_key => p_idem_key,
      p_reference_type => 'kit_disassemble',
      p_reference_id => v_kit_id,
      p_created_by => p_user_id,
      p_device_id => p_device_id,
      p_occurred_at => p_occurred_at,
      p_enforce_non_negative => true,
      p_note => coalesce(v_notes, 'Disassemble ' || v_kit.sku)
    );

    for v_bom in
      select component_product_id, qty_base as comp_qty_base
      from public.product_bom_components
      where org_id = p_org_id and parent_product_id = v_kit_id
      order by component_product_id
    loop
      perform private.post_double_entry_movement(
        p_org_id => p_org_id,
        p_from_node_id => p_adjustment_id,
        p_to_node_id => v_node_id,
        p_product_id => v_bom.component_product_id,
        p_qty_base => v_bom.comp_qty_base * v_qty_base,
        p_reason => 'kit_assembly',
        p_idempotency_key => p_idem_key,
        p_reference_type => 'kit_disassemble',
        p_reference_id => v_kit_id,
        p_created_by => p_user_id,
        p_device_id => p_device_id,
        p_occurred_at => p_occurred_at,
        p_note => coalesce(v_notes, 'Disassemble ' || v_kit.sku)
      );
    end loop;

    perform private.record_audit_log(
      p_org_id, p_user_id, null, 'kit_disassemble', 'product', v_kit_id::text,
      'Disassembled ' || v_qty_base || 'x ' || v_kit.sku,
      jsonb_build_object('node_id', v_node_id, 'qty_base', v_qty_base)
    );
    return true;
  end if;
end;
$$;

revoke execute on function private.dispatch_serial_kit_event(uuid, uuid, text, uuid, text, timestamptz, jsonb, uuid) from public, anon, authenticated;

-- 10. Update sync_push_batch with serial validation across receive, transfer, direct_transfer, pos_return, and kit_assemble/disassemble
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
  v_prod public.products%rowtype;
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
  v_serials text[];
  v_damaged_serials text[];
  v_line_serials text[];
  v_serial text;
  v_ser_row public.inventory_serials%rowtype;
  v_is_damaged boolean;
  v_bom record;
  v_terminal record;
  v_orig_sale record;
  v_orig_sale_id uuid;
  v_remaining_base bigint;
  v_to_allocate bigint;
  v_take bigint;
  v_sale_line public.pos_sale_lines%rowtype;
  v_total_sold_base bigint;
  v_total_returned_base bigint;
  v_event_returned_base bigint;
  v_refund_method text;
  v_refund_minor bigint;
  v_orig_cash_net bigint;
  v_cash_refund_minor bigint;
  v_return_shift_id uuid;
  v_open_shift public.pos_shifts%rowtype;
  v_return_customer_id uuid;
  v_cust public.customers%rowtype;
  v_next_credit bigint;
  v_proportional_pts bigint;
  v_clawback_pts bigint;
  v_next_points bigint;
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

      if not v_handled then
        v_handled := private.dispatch_pos_offline_event(
          p_org_id, v_user_id, v_device_id, v_idem_key, v_event_type,
          v_occurred_at, v_payload, v_customer_id
        );
      end if;

      if not v_handled then
        v_handled := private.dispatch_serial_kit_event(
          p_org_id, v_user_id, v_device_id, v_idem_key, v_event_type,
          v_occurred_at, v_payload, v_adjustment_id
        );
      end if;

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
          select * into v_prod from public.products where id = v_prod_id and org_id = p_org_id;
          if not found then
            raise exception 'PRODUCT_NOT_FOUND: product % not found', v_prod_id;
          end if;
          v_uom_id := nullif(v_line ->> 'input_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id, v_prod_id, v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint, true
          );

          if coalesce(v_prod.track_serials, false) then
            v_serials := private.extract_serial_nos(v_line -> 'serial_nos');
            if coalesce(array_length(v_serials, 1), 0) <> v_qty_base then
              raise exception 'SERIAL_COUNT_MISMATCH: expected % serials for product %, got %',
                v_qty_base, v_prod_id, coalesce(array_length(v_serials, 1), 0);
            end if;
            foreach v_serial in array v_serials loop
              if exists (
                select 1 from public.inventory_serials
                where org_id = p_org_id and product_id = v_prod_id and serial_no = v_serial
              ) then
                raise exception 'DUPLICATE_SERIAL: serial % already exists for product %', v_serial, v_prod_id;
              end if;
              insert into public.inventory_serials (
                org_id, product_id, serial_no, node_id, status, unit_cost_minor, updated_at
              ) values (
                p_org_id, v_prod_id, v_serial, v_target_node_id, 'in_stock', greatest(0, coalesce(v_prod.cost_minor, 0)), now()
              );
            end loop;
          end if;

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
          select * into v_prod from public.products where id = v_prod_id and org_id = p_org_id;
          v_uom_id := nullif(v_line ->> 'input_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id, v_prod_id, v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint, true
          );

          v_serials := array[]::text[];
          if coalesce(v_prod.track_serials, false) then
            v_serials := private.extract_serial_nos(v_line -> 'serial_nos');
            if coalesce(array_length(v_serials, 1), 0) <> v_qty_base then
              raise exception 'SERIAL_COUNT_MISMATCH: expected % serials for product %, got %',
                v_qty_base, v_prod_id, coalesce(array_length(v_serials, 1), 0);
            end if;
            foreach v_serial in array v_serials loop
              select * into v_ser_row
              from public.inventory_serials
              where org_id = p_org_id
                and product_id = v_prod_id
                and serial_no = v_serial
                and status = 'in_stock'
                and node_id = v_from_node_id
              for update;
              if not found then
                raise exception 'SERIAL_NOT_AVAILABLE: serial % is not in stock at source node', v_serial;
              end if;
              update public.inventory_serials
              set status = 'in_transit', node_id = null, updated_at = now()
              where id = v_ser_row.id and org_id = p_org_id;
            end loop;
          end if;

          v_line_id := coalesce(nullif(v_line ->> 'line_id', '')::uuid, gen_random_uuid());
          insert into public.stock_transfer_lines (
            id, org_id, transfer_id, product_id, input_uom_id, requested_base, dispatched_base, serial_nos
          ) values (
            v_line_id, p_org_id, v_transfer_id, v_prod_id, v_uom_id,
            coalesce(nullif(v_line ->> 'requested_base', '')::bigint, v_qty_base),
            v_qty_base, to_jsonb(v_serials)
          )
          on conflict (transfer_id, product_id) do update
            set dispatched_base = excluded.dispatched_base,
                serial_nos = excluded.serial_nos,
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
          select * into v_prod from public.products where id = v_prod_id and org_id = p_org_id;
          v_received_base := coalesce((v_line ->> 'received_base')::bigint, 0);
          v_damaged_base := coalesce((v_line ->> 'damaged_base')::bigint, 0);
          if v_received_base < 0 or v_damaged_base < 0
             or (v_received_base + v_damaged_base) > v_transfer_line.dispatched_base then
            raise exception 'INVALID_RECEIVE_QTY: received (%) + damaged (%) exceeds dispatched (%)',
              v_received_base, v_damaged_base, v_transfer_line.dispatched_base;
          end if;
          v_shortage_base := v_transfer_line.dispatched_base - v_received_base - v_damaged_base;

          if coalesce(v_prod.track_serials, false) then
            v_serials := private.extract_serial_nos(v_line -> 'serial_nos');
            v_damaged_serials := private.extract_serial_nos(v_line -> 'damaged_serial_nos');
            if coalesce(array_length(v_serials, 1), 0) <> v_received_base then
              raise exception 'SERIAL_COUNT_MISMATCH: expected % received serials for product %, got %',
                v_received_base, v_prod_id, coalesce(array_length(v_serials, 1), 0);
            end if;
            if coalesce(array_length(v_damaged_serials, 1), 0) <> v_damaged_base then
              raise exception 'SERIAL_COUNT_MISMATCH: expected % damaged serials for product %, got %',
                v_damaged_base, v_prod_id, coalesce(array_length(v_damaged_serials, 1), 0);
            end if;

            v_line_serials := private.extract_serial_nos(v_transfer_line.serial_nos);

            foreach v_serial in array v_serials loop
              if v_serial = any(v_damaged_serials) then
                raise exception 'DUPLICATE_SERIAL: serial % cannot be both received and damaged', v_serial;
              end if;
              if array_length(v_line_serials, 1) > 0 and not (v_serial = any(v_line_serials)) then
                raise exception 'SERIAL_NOT_AVAILABLE: serial % was not dispatched on transfer', v_serial;
              end if;
              select * into v_ser_row
              from public.inventory_serials
              where org_id = p_org_id and product_id = v_prod_id and serial_no = v_serial and status = 'in_transit'
              for update;
              if not found then
                raise exception 'SERIAL_NOT_AVAILABLE: serial % is not in transit', v_serial;
              end if;
              update public.inventory_serials
              set status = 'in_stock', node_id = v_transfer.to_node_id, updated_at = now()
              where id = v_ser_row.id and org_id = p_org_id;
            end loop;

            foreach v_serial in array v_damaged_serials loop
              if array_length(v_line_serials, 1) > 0 and not (v_serial = any(v_line_serials)) then
                raise exception 'SERIAL_NOT_AVAILABLE: damaged serial % was not dispatched on transfer', v_serial;
              end if;
              select * into v_ser_row
              from public.inventory_serials
              where org_id = p_org_id and product_id = v_prod_id and serial_no = v_serial and status = 'in_transit'
              for update;
              if not found then
                raise exception 'SERIAL_NOT_AVAILABLE: damaged serial % is not in transit', v_serial;
              end if;
              update public.inventory_serials
              set status = 'quarantined', node_id = null, updated_at = now()
              where id = v_ser_row.id and org_id = p_org_id;
            end loop;

            if v_shortage_base > 0 and array_length(v_line_serials, 1) > 0 then
              foreach v_serial in array v_line_serials loop
                if not (v_serial = any(v_serials)) and not (v_serial = any(v_damaged_serials)) then
                  update public.inventory_serials
                  set status = 'scrapped', node_id = null, updated_at = now()
                  where org_id = p_org_id and product_id = v_prod_id and serial_no = v_serial and status = 'in_transit';
                end if;
              end loop;
            end if;
          end if;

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
          select * into v_prod from public.products where id = v_prod_id and org_id = p_org_id;
          v_uom_id := nullif(v_line ->> 'input_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id, v_prod_id, v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint, true
          );

          if coalesce(v_prod.track_serials, false) then
            v_serials := private.extract_serial_nos(v_line -> 'serial_nos');
            if coalesce(array_length(v_serials, 1), 0) <> v_qty_base then
              raise exception 'SERIAL_COUNT_MISMATCH: expected % serials for product %, got %',
                v_qty_base, v_prod_id, coalesce(array_length(v_serials, 1), 0);
            end if;
            foreach v_serial in array v_serials loop
              select * into v_ser_row
              from public.inventory_serials
              where org_id = p_org_id
                and product_id = v_prod_id
                and serial_no = v_serial
                and status = 'in_stock'
                and node_id = v_from_node_id
              for update;
              if not found then
                raise exception 'SERIAL_NOT_AVAILABLE: serial % is not in stock at source node', v_serial;
              end if;
              update public.inventory_serials
              set node_id = v_to_node_id, updated_at = now()
              where id = v_ser_row.id and org_id = p_org_id;
            end loop;
          end if;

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

        v_refund_method := coalesce(nullif(trim(v_payload ->> 'refund_method'), ''), 'original');
        if v_refund_method not in ('cash', 'original', 'store_credit') then
          raise exception 'INVALID_INPUT: unsupported refund_method %', v_refund_method;
        end if;
        v_return_shift_id := nullif(v_payload ->> 'shift_id', '')::uuid;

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
          if v_orig_sale.status not in ('completed', 'partially_refunded') then
            raise exception 'SALE_ALREADY_REFUNDED: sale % has status %', v_orig_sale_id, v_orig_sale.status;
          end if;
        end if;

        v_return_customer_id := coalesce(
          case when v_orig_sale_id is not null then v_orig_sale.customer_id else null end,
          nullif(v_payload ->> 'customer_id', '')::uuid
        );
        if v_refund_method = 'store_credit' and v_return_customer_id is null then
          raise exception 'STORE_CREDIT_REQUIRES_CUSTOMER: store_credit refund requires a customer';
        end if;

        v_event_returned_base := 0;
        for v_line in
          select elem from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          select * into v_prod from public.products where id = v_prod_id and org_id = p_org_id;
          v_uom_id := nullif(v_line ->> 'product_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id, v_prod_id, v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint, false
          );
          v_is_damaged := coalesce((v_line ->> 'is_damaged')::boolean, false);
          if not v_is_damaged
             and not private.is_physical_org_node(p_org_id, v_terminal.stock_node_id) then
            raise exception 'INVALID_NODE: POS stock node must be active for sellable returns';
          end if;

          if v_orig_sale_id is not null then
            select coalesce(sum(qty_base - returned_base), 0) into v_remaining_base
            from public.pos_sale_lines
            where org_id = p_org_id and sale_id = v_orig_sale_id and product_id = v_prod_id;

            if v_qty_base > v_remaining_base then
              raise exception 'RETURN_EXCEEDS_SOLD: product % return exceeds remaining returnable qty (%)', v_prod_id, v_remaining_base;
            end if;

            v_to_allocate := v_qty_base;
            for v_sale_line in
              select * from public.pos_sale_lines
              where org_id = p_org_id
                and sale_id = v_orig_sale_id
                and product_id = v_prod_id
                and returned_base < qty_base
              order by id
              for update
            loop
              exit when v_to_allocate <= 0;
              v_take := least(v_to_allocate, v_sale_line.qty_base - v_sale_line.returned_base);
              update public.pos_sale_lines
              set returned_base = returned_base + v_take
              where id = v_sale_line.id and org_id = p_org_id;
              v_to_allocate := v_to_allocate - v_take;
            end loop;
          end if;

          v_event_returned_base := v_event_returned_base + v_qty_base;

          if v_prod.kit_mode = 'virtual' then
            for v_bom in
              select component_product_id, qty_base as comp_qty_base
              from public.product_bom_components
              where org_id = p_org_id and parent_product_id = v_prod_id
              order by component_product_id
            loop
              perform private.post_double_entry_movement(
                p_org_id => p_org_id, p_from_node_id => v_customer_id,
                p_to_node_id => case when v_is_damaged then v_quarantine_id else v_terminal.stock_node_id end,
                p_product_id => v_bom.component_product_id, p_qty_base => v_bom.comp_qty_base * v_qty_base,
                p_reason => 'pos_return', p_idempotency_key => v_idem_key,
                p_reference_type => 'pos_sale', p_reference_id => v_orig_sale_id,
                p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at,
                p_note => 'Return virtual kit ' || v_prod.sku
              );
            end loop;
          else
            if coalesce(v_prod.track_serials, false) then
              v_serials := private.extract_serial_nos(v_line -> 'serial_nos');
              if coalesce(array_length(v_serials, 1), 0) <> v_qty_base then
                raise exception 'SERIAL_COUNT_MISMATCH: expected % serials for returned product %, got %',
                  v_qty_base, v_prod_id, coalesce(array_length(v_serials, 1), 0);
              end if;
              foreach v_serial in array v_serials loop
                select * into v_ser_row
                from public.inventory_serials
                where org_id = p_org_id
                  and product_id = v_prod_id
                  and serial_no = v_serial
                  and status = 'sold'
                  and (v_orig_sale_id is null or last_sale_id = v_orig_sale_id)
                for update;
                if not found then
                  raise exception 'SERIAL_NOT_AVAILABLE: serial % was not sold in this sale', v_serial;
                end if;
                update public.inventory_serials
                set status = case when v_is_damaged then 'quarantined' else 'in_stock' end,
                    node_id = case when v_is_damaged then null else v_terminal.stock_node_id end,
                    updated_at = now()
                where id = v_ser_row.id and org_id = p_org_id;
              end loop;
            end if;

            perform private.post_double_entry_movement(
              p_org_id => p_org_id, p_from_node_id => v_customer_id,
              p_to_node_id => case when v_is_damaged then v_quarantine_id else v_terminal.stock_node_id end,
              p_product_id => v_prod_id, p_qty_base => v_qty_base, p_reason => 'pos_return',
              p_idempotency_key => v_idem_key, p_input_uom_id => v_uom_id,
              p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
              p_reference_type => 'pos_sale', p_reference_id => v_orig_sale_id,
              p_created_by => v_user_id, p_device_id => v_device_id, p_occurred_at => v_occurred_at
            );
          end if;
        end loop;

        if v_orig_sale_id is not null then
          select coalesce(sum(qty_base), 0), coalesce(sum(returned_base), 0)
          into v_total_sold_base, v_total_returned_base
          from public.pos_sale_lines
          where org_id = p_org_id and sale_id = v_orig_sale_id;

          update public.pos_sales
          set status = case
            when v_total_sold_base > 0 and v_total_returned_base >= v_total_sold_base then 'refunded'
            else 'partially_refunded'
          end
          where id = v_orig_sale_id and org_id = p_org_id;

          v_refund_minor := 0;
          if v_total_sold_base > 0 and v_event_returned_base > 0 then
            v_refund_minor := ((v_orig_sale.total_minor * v_event_returned_base) + (v_total_sold_base / 2)) / v_total_sold_base;
          end if;

          if v_refund_method in ('cash', 'original') and v_refund_minor > 0 then
            v_cash_refund_minor := 0;

            if v_refund_method = 'cash' then
              v_cash_refund_minor := v_refund_minor;
            else
              if exists (
                select 1 from public.pos_sale_payments
                where org_id = p_org_id and sale_id = v_orig_sale_id
              ) then
                select greatest(0, coalesce(sum(amount_minor) filter (where payment_method = 'cash'), 0) - coalesce(v_orig_sale.change_minor, 0))
                into v_orig_cash_net
                from public.pos_sale_payments
                where org_id = p_org_id and sale_id = v_orig_sale_id;
              else
                v_orig_cash_net := v_orig_sale.total_minor;
              end if;
              if v_orig_cash_net > 0 and v_orig_sale.total_minor > 0 then
                v_cash_refund_minor := least(
                  v_orig_cash_net,
                  ((v_refund_minor * v_orig_cash_net) + (v_orig_sale.total_minor / 2)) / v_orig_sale.total_minor
                );
              end if;
            end if;

            if v_cash_refund_minor > 0 then
              if coalesce(v_return_shift_id, v_orig_sale.shift_id) is not null then
                select * into v_open_shift
                from public.pos_shifts
                where id = coalesce(v_return_shift_id, v_orig_sale.shift_id)
                  and org_id = p_org_id
                  and status = 'open'
                for update;
              else
                select * into v_open_shift
                from public.pos_shifts
                where org_id = p_org_id
                  and pos_terminal_id = v_terminal.id
                  and status = 'open'
                for update;
              end if;

              if found then
                update public.pos_shifts
                set expected_cash_minor = expected_cash_minor - v_cash_refund_minor
                where id = v_open_shift.id and org_id = p_org_id;
              end if;
            end if;
          elsif v_refund_method = 'store_credit' and v_refund_minor > 0 and v_return_customer_id is not null then
            select * into v_cust
            from public.customers
            where id = v_return_customer_id and org_id = p_org_id
            for update;
            if not found then
              raise exception 'CUSTOMER_NOT_FOUND: customer % not found in org', v_return_customer_id;
            end if;
            v_next_credit := v_cust.store_credit_minor + v_refund_minor;
            update public.customers
            set store_credit_minor = v_next_credit, updated_at = now()
            where id = v_cust.id and org_id = p_org_id;

            insert into public.customer_credit_ledger (
              org_id, customer_id, entry_type, delta_minor, balance_after_minor,
              reference_sale_id, note, created_by, occurred_at
            ) values (
              p_org_id, v_cust.id, 'return_refund', v_refund_minor, v_next_credit,
              v_orig_sale_id, 'Return refund ' || v_orig_sale.receipt_no, v_user_id, v_occurred_at
            );
          end if;

          if v_orig_sale.customer_id is not null
             and coalesce(v_orig_sale.loyalty_points_earned, 0) > 0
             and v_total_sold_base > 0
             and v_event_returned_base > 0 then
            select * into v_cust
            from public.customers
            where id = v_orig_sale.customer_id and org_id = p_org_id
            for update;
            if found then
              v_proportional_pts := ((v_orig_sale.loyalty_points_earned * v_event_returned_base) + (v_total_sold_base / 2)) / v_total_sold_base;
              v_clawback_pts := least(v_cust.loyalty_points, v_proportional_pts);
              if v_clawback_pts > 0 then
                v_next_points := v_cust.loyalty_points - v_clawback_pts;
                update public.customers
                set loyalty_points = v_next_points, updated_at = now()
                where id = v_cust.id and org_id = p_org_id;

                insert into public.customer_loyalty_ledger (
                  org_id, customer_id, entry_type, delta_points, points_after,
                  reference_sale_id, note, occurred_at
                ) values (
                  p_org_id, v_cust.id, 'return_clawback', -v_clawback_pts, v_next_points,
                  v_orig_sale_id, 'Return clawback ' || v_orig_sale.receipt_no, v_occurred_at
                );
              end if;
            end if;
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

revoke execute on function public.sync_push_batch(uuid, text, jsonb) from public, anon;
grant execute on function public.sync_push_batch(uuid, text, jsonb) to authenticated;

-- 11. Stream inventory_serials, product_bom_components, org_member_pins, and audit_logs in sync_pull_changes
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
      'tombstones', v_tombstones
    )
  );
end;
$$;

revoke execute on function public.sync_pull_changes(uuid, bigint, uuid, int) from public, anon;
grant execute on function public.sync_pull_changes(uuid, bigint, uuid, int) to authenticated;
