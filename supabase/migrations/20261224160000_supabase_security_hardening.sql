-- Gene - Dec, 24, 2026: lock down grants, RLS scopes, triggers, and RPC validation for Supabase security

-- 1. Least-privilege schema, table, sequence, and function grants
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

revoke all on all tables in schema public from public, anon, authenticated;
revoke all on all sequences in schema public from public, anon, authenticated;
revoke all on all functions in schema public from public, anon;

-- Read-only tables: writes must go through validated security definer RPCs
grant select on
  public.organizations,
  public.stock_ledger,
  public.stock_balances,
  public.stock_transfers,
  public.stock_transfer_lines,
  public.pos_sales,
  public.pos_sale_lines,
  public.processed_events,
  public.stock_discrepancies
to authenticated;

-- RLS-managed master data (no truncate, references, or trigger privileges)
grant select, insert, update, delete on
  public.org_members,
  public.stock_nodes,
  public.pos_terminals,
  public.products,
  public.product_uoms,
  public.product_barcodes
to authenticated;

-- Run sequence trigger as definer so authenticated doesn't need direct sequence grants
create or replace function public.bump_sync_seq()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.sync_seq := nextval('public.gx_sync_seq');
  return new;
end;
$$;

alter default privileges in schema public revoke all on tables from public, anon;
alter default privileges in schema public revoke all on sequences from public, anon;
alter default privileges in schema public revoke all on functions from public, anon;

-- 2. Block truncate on the append-only stock ledger
drop trigger if exists stock_ledger_no_truncate_trg on public.stock_ledger;
create trigger stock_ledger_no_truncate_trg
  before truncate on public.stock_ledger
  for each statement execute function public.prevent_stock_ledger_mutation();

-- 3. Keep scoped_node_id from turning null on node delete (would silently grant org-wide access)
alter table public.org_members
  drop constraint if exists org_members_scoped_node_id_fkey;
alter table public.org_members
  add constraint org_members_scoped_node_id_fkey
  foreign key (scoped_node_id) references public.stock_nodes(id) on delete restrict;

-- 4. System vs physical node_type check and immutable key/org triggers
alter table public.stock_nodes
  drop constraint if exists stock_nodes_system_type_chk;
alter table public.stock_nodes
  add constraint stock_nodes_system_type_chk check (
    (is_system = true and node_type in ('in_transit', 'supplier', 'customer', 'quarantine', 'adjustment'))
    or
    (is_system = false and node_type in ('warehouse', 'sub_warehouse', 'location', 'department', 'pos_station'))
  );

create or replace function public.prevent_org_id_change()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.org_id <> old.org_id then
    raise exception 'IMMUTABLE_ORG_ID: org_id cannot be changed';
  end if;
  return new;
end;
$$;

drop trigger if exists stock_nodes_immutable_org_trg on public.stock_nodes;
create trigger stock_nodes_immutable_org_trg
  before update on public.stock_nodes
  for each row execute function public.prevent_org_id_change();

drop trigger if exists pos_terminals_immutable_org_trg on public.pos_terminals;
create trigger pos_terminals_immutable_org_trg
  before update on public.pos_terminals
  for each row execute function public.prevent_org_id_change();

drop trigger if exists products_immutable_org_trg on public.products;
create trigger products_immutable_org_trg
  before update on public.products
  for each row execute function public.prevent_org_id_change();

drop trigger if exists product_uoms_immutable_org_trg on public.product_uoms;
create trigger product_uoms_immutable_org_trg
  before update on public.product_uoms
  for each row execute function public.prevent_org_id_change();

drop trigger if exists product_barcodes_immutable_org_trg on public.product_barcodes;
create trigger product_barcodes_immutable_org_trg
  before update on public.product_barcodes
  for each row execute function public.prevent_org_id_change();

create or replace function public.validate_stock_node_parent()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_parent record;
  v_depth int;
  v_has_cycle boolean;
begin
  if tg_op = 'UPDATE' and new.is_system <> old.is_system then
    raise exception 'IMMUTABLE_SYSTEM_FLAG: is_system cannot be changed';
  end if;

  if new.parent_id is not null then
    select org_id, is_system into v_parent
    from public.stock_nodes
    where id = new.parent_id;

    if v_parent is null or v_parent.org_id <> new.org_id then
      raise exception 'INVALID_PARENT: parent_id must belong to the same organization';
    end if;

    if v_parent.is_system then
      raise exception 'INVALID_PARENT: parent cannot be a system node';
    end if;

    with recursive ancestors as (
      select n.id, n.parent_id, 1 as depth
      from public.stock_nodes n
      where n.id = new.parent_id
        and n.org_id = new.org_id
      union all
      select p.id, p.parent_id, a.depth + 1
      from public.stock_nodes p
      join ancestors a on p.id = a.parent_id
      where p.org_id = new.org_id
        and a.depth < 64
    )
    cycle id set is_cycle using path
    select
      coalesce(bool_or(id = new.id or is_cycle), false),
      coalesce(max(depth), 0)
    into v_has_cycle, v_depth
    from ancestors;

    if v_has_cycle then
      raise exception 'NODE_CYCLE_DETECTED: moving node % under % creates a cycle', new.id, new.parent_id;
    end if;

    if v_depth > 32 then
      raise exception 'MAX_TREE_DEPTH_EXCEEDED: hierarchy cannot exceed 32 levels';
    end if;
  end if;
  return new;
end;
$$;

create or replace function public.validate_pos_terminal_nodes()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_loc record;
  v_stock record;
  v_check_loc_active boolean;
  v_check_stock_active boolean;
begin
  v_check_loc_active := (tg_op = 'INSERT') or (new.location_node_id is distinct from old.location_node_id);
  v_check_stock_active := (tg_op = 'INSERT') or (new.stock_node_id is distinct from old.stock_node_id);

  select org_id, is_system, is_active into v_loc
  from public.stock_nodes
  where id = new.location_node_id;

  if v_loc is null or v_loc.org_id <> new.org_id or v_loc.is_system then
    raise exception 'location_node_id must be a physical node in the same org';
  end if;

  if v_check_loc_active and not v_loc.is_active then
    raise exception 'INVALID_NODE: location_node_id must be active';
  end if;

  select org_id, is_system, is_active into v_stock
  from public.stock_nodes
  where id = new.stock_node_id;

  if v_stock is null or v_stock.org_id <> new.org_id or v_stock.is_system then
    raise exception 'stock_node_id must be a physical node in the same org';
  end if;

  if v_check_stock_active and not v_stock.is_active then
    raise exception 'INVALID_NODE: stock_node_id must be active';
  end if;

  return new;
end;
$$;

create or replace function public.validate_product_uom_org()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' and new.product_id <> old.product_id then
    raise exception 'IMMUTABLE_PRODUCT_ID: product_id cannot be changed';
  end if;

  if not exists (
    select 1
    from public.products p
    where p.id = new.product_id
      and p.org_id = new.org_id
  ) then
    raise exception 'INVALID_PRODUCT: product % does not belong to org %', new.product_id, new.org_id;
  end if;
  return new;
end;
$$;

create or replace function public.validate_org_member_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_org_id uuid := coalesce(new.org_id, old.org_id);
  v_caller uuid := (select auth.uid());
  v_has_members boolean;
  v_touches_owner boolean;
begin
  if tg_op = 'DELETE' then
    if not exists (select 1 from public.organizations where id = old.org_id) then
      return old;
    end if;
  end if;

  if tg_op = 'UPDATE' and (new.org_id <> old.org_id or new.user_id <> old.user_id) then
    raise exception 'IMMUTABLE_MEMBER_KEY: org_id and user_id cannot be changed';
  end if;

  if tg_op in ('INSERT', 'UPDATE') and new.scoped_node_id is not null then
    if not exists (
      select 1
      from public.stock_nodes n
      where n.id = new.scoped_node_id
        and n.org_id = new.org_id
        and n.is_system = false
    ) then
      raise exception 'INVALID_SCOPE: scoped_node_id must be a physical node in the same org';
    end if;
  end if;

  select exists (
    select 1 from public.org_members where org_id = v_org_id
  ) into v_has_members;

  if v_caller is not null and v_has_members then
    v_touches_owner := (tg_op = 'INSERT' and new.role = 'owner')
      or (tg_op = 'UPDATE' and (old.role = 'owner' or new.role = 'owner'))
      or (tg_op = 'DELETE' and old.role = 'owner');

    if v_touches_owner and not private.has_org_role(v_org_id, array['owner']) then
      raise exception 'FORBIDDEN: only an owner can grant, change, or remove owner role';
    end if;
  end if;

  if (tg_op = 'DELETE' and old.role = 'owner')
     or (tg_op = 'UPDATE' and old.role = 'owner' and new.role <> 'owner') then
    if not exists (
      select 1
      from public.org_members m
      where m.org_id = old.org_id
        and m.role = 'owner'
        and m.user_id <> old.user_id
    ) then
      raise exception 'LAST_OWNER_PROTECTED: organization must keep at least one owner';
    end if;
  end if;

  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

-- Revoke direct execute on trigger functions from clients
revoke execute on function public.bump_sync_seq() from public, anon, authenticated;
revoke execute on function public.touch_updated_at() from public, anon, authenticated;
revoke execute on function public.validate_stock_node_parent() from public, anon, authenticated;
revoke execute on function public.validate_pos_terminal_nodes() from public, anon, authenticated;
revoke execute on function public.prevent_stock_ledger_mutation() from public, anon, authenticated;
revoke execute on function public.validate_product_uom_org() from public, anon, authenticated;
revoke execute on function public.validate_product_barcode_integrity() from public, anon, authenticated;
revoke execute on function public.validate_org_member_change() from public, anon, authenticated;
revoke execute on function public.prevent_org_id_change() from public, anon, authenticated;

-- 5. Close RLS read leaks and replace overlapping FOR ALL policies with per-command policies
drop policy if exists pos_terminals_select on public.pos_terminals;
drop policy if exists pos_terminals_manage on public.pos_terminals;
drop policy if exists pos_terminals_insert on public.pos_terminals;
drop policy if exists pos_terminals_update on public.pos_terminals;
drop policy if exists pos_terminals_delete on public.pos_terminals;

create policy pos_terminals_select on public.pos_terminals
  for select to authenticated
  using (
    (select private.is_org_member(org_id))
    and (
      (select private.can_access_node(org_id, location_node_id))
      or (select private.can_access_node(org_id, stock_node_id))
    )
  );

create policy pos_terminals_insert on public.pos_terminals
  for insert to authenticated
  with check (
    (select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager']))
    and (select private.can_access_node(org_id, location_node_id))
    and (select private.can_access_node(org_id, stock_node_id))
  );

create policy pos_terminals_update on public.pos_terminals
  for update to authenticated
  using (
    (select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager']))
    and (select private.can_access_node(org_id, location_node_id))
    and (select private.can_access_node(org_id, stock_node_id))
  )
  with check (
    (select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager']))
    and (select private.can_access_node(org_id, location_node_id))
    and (select private.can_access_node(org_id, stock_node_id))
  );

create policy pos_terminals_delete on public.pos_terminals
  for delete to authenticated
  using (
    (select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager']))
    and (select private.can_access_node(org_id, location_node_id))
    and (select private.can_access_node(org_id, stock_node_id))
  );

drop policy if exists org_members_select on public.org_members;
drop policy if exists org_members_manage on public.org_members;
drop policy if exists org_members_insert on public.org_members;
drop policy if exists org_members_update on public.org_members;
drop policy if exists org_members_delete on public.org_members;

create policy org_members_select on public.org_members
  for select to authenticated
  using (
    user_id = (select auth.uid())
    or (select private.has_org_role(org_id, array['owner', 'admin']))
  );

create policy org_members_insert on public.org_members
  for insert to authenticated
  with check ((select private.has_org_role(org_id, array['owner', 'admin'])));

create policy org_members_update on public.org_members
  for update to authenticated
  using ((select private.has_org_role(org_id, array['owner', 'admin'])))
  with check ((select private.has_org_role(org_id, array['owner', 'admin'])));

create policy org_members_delete on public.org_members
  for delete to authenticated
  using ((select private.has_org_role(org_id, array['owner', 'admin'])));

drop policy if exists processed_events_select on public.processed_events;
create policy processed_events_select on public.processed_events
  for select to authenticated
  using ((select private.has_org_role(org_id, array['owner', 'admin'])));

drop policy if exists stock_nodes_manage on public.stock_nodes;
drop policy if exists stock_nodes_insert on public.stock_nodes;
drop policy if exists stock_nodes_update on public.stock_nodes;
drop policy if exists stock_nodes_delete on public.stock_nodes;

create policy stock_nodes_insert on public.stock_nodes
  for insert to authenticated
  with check (
    not is_system
    and (select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager']))
  );

create policy stock_nodes_update on public.stock_nodes
  for update to authenticated
  using (
    not is_system
    and (select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager']))
  )
  with check (
    not is_system
    and (select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager']))
  );

create policy stock_nodes_delete on public.stock_nodes
  for delete to authenticated
  using (
    not is_system
    and (select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager']))
  );

drop policy if exists products_manage on public.products;
drop policy if exists products_insert on public.products;
drop policy if exists products_update on public.products;
drop policy if exists products_delete on public.products;

create policy products_insert on public.products
  for insert to authenticated
  with check ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])));

create policy products_update on public.products
  for update to authenticated
  using ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])))
  with check ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])));

create policy products_delete on public.products
  for delete to authenticated
  using ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])));

drop policy if exists product_uoms_manage on public.product_uoms;
drop policy if exists product_uoms_insert on public.product_uoms;
drop policy if exists product_uoms_update on public.product_uoms;
drop policy if exists product_uoms_delete on public.product_uoms;

create policy product_uoms_insert on public.product_uoms
  for insert to authenticated
  with check ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])));

create policy product_uoms_update on public.product_uoms
  for update to authenticated
  using ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])))
  with check ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])));

create policy product_uoms_delete on public.product_uoms
  for delete to authenticated
  using ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])));

drop policy if exists product_barcodes_manage on public.product_barcodes;
drop policy if exists product_barcodes_insert on public.product_barcodes;
drop policy if exists product_barcodes_update on public.product_barcodes;
drop policy if exists product_barcodes_delete on public.product_barcodes;

create policy product_barcodes_insert on public.product_barcodes
  for insert to authenticated
  with check ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])));

create policy product_barcodes_update on public.product_barcodes
  for update to authenticated
  using ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])))
  with check ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])));

create policy product_barcodes_delete on public.product_barcodes
  for delete to authenticated
  using ((select private.has_org_role(org_id, array['owner', 'admin', 'warehouse_manager'])));

-- 6. Hardened RPC validation

create or replace function public.create_organization_with_defaults(
  p_name text,
  p_slug text,
  p_main_warehouse_name text default 'Main Warehouse'
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_name text := trim(coalesce(p_name, ''));
  v_slug text := lower(trim(coalesce(p_slug, '')));
  v_wh_name text := coalesce(nullif(trim(coalesce(p_main_warehouse_name, '')), ''), 'Main Warehouse');
  v_org_id uuid;
  v_wh_id uuid;
  v_supplier_id uuid;
  v_customer_id uuid;
  v_transit_id uuid;
  v_quarantine_id uuid;
  v_adjustment_id uuid;
begin
  if v_user_id is null then
    raise exception 'UNAUTHORIZED: authentication required';
  end if;

  if char_length(v_name) < 1 or char_length(v_name) > 120 then
    raise exception 'INVALID_INPUT: organization name must be 1 to 120 characters';
  end if;

  if char_length(v_slug) < 2 or char_length(v_slug) > 64 or v_slug !~ '^[a-z0-9]+(?:-[a-z0-9]+)*$' then
    raise exception 'INVALID_SLUG: slug must be 2 to 64 lowercase letters, numbers, or hyphens';
  end if;

  if char_length(v_wh_name) > 120 then
    raise exception 'INVALID_INPUT: main warehouse name must be 120 characters or less';
  end if;

  insert into public.organizations (name, slug)
  values (v_name, v_slug)
  returning id into v_org_id;

  insert into public.org_members (org_id, user_id, role)
  values (v_org_id, v_user_id, 'owner');

  insert into public.stock_nodes (org_id, node_type, code, name, is_system, allow_negative_stock)
  values (v_org_id, 'supplier', 'SYS_SUPPLIER', 'External Suppliers', true, true)
  returning id into v_supplier_id;

  insert into public.stock_nodes (org_id, node_type, code, name, is_system, allow_negative_stock)
  values (v_org_id, 'customer', 'SYS_CUSTOMER', 'Customers', true, true)
  returning id into v_customer_id;

  insert into public.stock_nodes (org_id, node_type, code, name, is_system, allow_negative_stock)
  values (v_org_id, 'in_transit', 'SYS_IN_TRANSIT', 'In Transit', true, true)
  returning id into v_transit_id;

  insert into public.stock_nodes (org_id, node_type, code, name, is_system, allow_negative_stock)
  values (v_org_id, 'quarantine', 'SYS_QUARANTINE', 'Quarantine / Damaged', true, true)
  returning id into v_quarantine_id;

  insert into public.stock_nodes (org_id, node_type, code, name, is_system, allow_negative_stock)
  values (v_org_id, 'adjustment', 'SYS_ADJUSTMENT', 'Inventory Adjustments', true, true)
  returning id into v_adjustment_id;

  insert into public.stock_nodes (org_id, node_type, code, name, is_system, allow_negative_stock)
  values (v_org_id, 'warehouse', 'WH_MAIN', v_wh_name, false, false)
  returning id into v_wh_id;

  return jsonb_build_object(
    'org_id', v_org_id,
    'main_warehouse_id', v_wh_id,
    'system_nodes', jsonb_build_object(
      'supplier', v_supplier_id,
      'customer', v_customer_id,
      'in_transit', v_transit_id,
      'quarantine', v_quarantine_id,
      'adjustment', v_adjustment_id
    )
  );
end;
$$;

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
  v_seen_products uuid[];
  v_expected_line_count int;
  v_qty_base bigint;
  v_input_qty bigint;
  v_unit_price_minor bigint;
  v_line_total_minor bigint;
  v_expected_total_minor bigint;
  v_declared_total_minor bigint;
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
  v_sale_id uuid;
  v_orig_sale record;
  v_orig_sale_id uuid;
  v_sold_base bigint;
  v_returned_base bigint;
  v_adj_reason text;
  v_delta_base bigint;
  v_seq bigint;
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

      select result_status, result_payload into v_existing
      from public.processed_events
      where org_id = p_org_id
        and idempotency_key = v_idem_key;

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

      if v_event_type = 'receive_stock' then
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

        for v_line in select * from jsonb_array_elements(v_payload -> 'lines') loop
          v_qty_base := private.resolve_qty_base(
            p_org_id,
            (v_line ->> 'product_id')::uuid,
            nullif(v_line ->> 'input_uom_id', '')::uuid,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint,
            true
          );

          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => v_supplier_id,
            p_to_node_id => v_target_node_id,
            p_product_id => (v_line ->> 'product_id')::uuid,
            p_qty_base => v_qty_base,
            p_reason => 'receive',
            p_idempotency_key => v_idem_key,
            p_input_uom_id => nullif(v_line ->> 'input_uom_id', '')::uuid,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'receive',
            p_reference_id => nullif(v_payload ->> 'reference_id', '')::uuid,
            p_created_by => v_user_id,
            p_device_id => v_device_id,
            p_occurred_at => v_occurred_at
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
        )
        values (
          v_transfer_id,
          p_org_id,
          coalesce(nullif(v_payload ->> 'transfer_no', ''), 'REQ-' || left(v_transfer_id::text, 8)),
          v_from_node_id,
          v_to_node_id,
          'requested',
          v_payload ->> 'notes',
          v_user_id
        );

        v_seen_products := array[]::uuid[];
        for v_line in select * from jsonb_array_elements(v_payload -> 'lines') loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          if v_prod_id = any(v_seen_products) then
            raise exception 'DUPLICATE_TRANSFER_LINE: duplicate product % in request', v_prod_id;
          end if;
          v_seen_products := array_append(v_seen_products, v_prod_id);

          v_qty_base := private.resolve_qty_base(
            p_org_id,
            v_prod_id,
            nullif(v_line ->> 'input_uom_id', '')::uuid,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint,
            true
          );
          v_line_id := coalesce(nullif(v_line ->> 'line_id', '')::uuid, gen_random_uuid());

          insert into public.stock_transfer_lines (
            id, org_id, transfer_id, product_id, input_uom_id, requested_base, dispatched_base
          )
          values (
            v_line_id, p_org_id, v_transfer_id, v_prod_id,
            nullif(v_line ->> 'input_uom_id', '')::uuid, v_qty_base, 0
          );
        end loop;

      elsif v_event_type = 'transfer_cancel' then
        v_transfer_id := (v_payload ->> 'transfer_id')::uuid;
        select * into v_transfer
        from public.stock_transfers
        where id = v_transfer_id
          and org_id = p_org_id
        for update;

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
        set status = 'cancelled',
            notes = coalesce(nullif(v_payload ->> 'reason', ''), notes)
        where id = v_transfer_id
          and org_id = p_org_id;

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

        -- Lock and check existing transfer so dispatch can't hijack nodes on a requested transfer
        select * into v_transfer
        from public.stock_transfers
        where id = v_transfer_id
        for update;

        if found then
          if v_transfer.org_id <> p_org_id or v_transfer.status not in ('draft', 'requested') then
            raise exception 'INVALID_TRANSFER_STATE: transfer % cannot be dispatched', v_transfer_id;
          end if;
          if v_transfer.from_node_id <> v_from_node_id or v_transfer.to_node_id <> v_to_node_id then
            raise exception 'TRANSFER_NODE_MISMATCH: dispatch nodes must match transfer %', v_transfer_id;
          end if;
          update public.stock_transfers
          set status = 'dispatched',
              dispatched_by = v_user_id,
              dispatched_at = v_occurred_at,
              notes = coalesce(v_payload ->> 'notes', notes)
          where id = v_transfer_id;
        else
          insert into public.stock_transfers (
            id, org_id, transfer_no, from_node_id, to_node_id, status, notes,
            dispatched_by, dispatched_at
          )
          values (
            v_transfer_id,
            p_org_id,
            coalesce(nullif(v_payload ->> 'transfer_no', ''), 'TRF-' || left(v_transfer_id::text, 8)),
            v_from_node_id,
            v_to_node_id,
            'dispatched',
            v_payload ->> 'notes',
            v_user_id,
            v_occurred_at
          );
        end if;

        v_seen_products := array[]::uuid[];
        for v_line in select * from jsonb_array_elements(v_payload -> 'lines') loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          if v_prod_id = any(v_seen_products) then
            raise exception 'DUPLICATE_TRANSFER_LINE: duplicate product % in dispatch', v_prod_id;
          end if;
          v_seen_products := array_append(v_seen_products, v_prod_id);

          v_qty_base := private.resolve_qty_base(
            p_org_id,
            v_prod_id,
            nullif(v_line ->> 'input_uom_id', '')::uuid,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint,
            true
          );
          v_line_id := coalesce(nullif(v_line ->> 'line_id', '')::uuid, gen_random_uuid());

          insert into public.stock_transfer_lines (
            id, org_id, transfer_id, product_id, input_uom_id, requested_base, dispatched_base
          )
          values (
            v_line_id, p_org_id, v_transfer_id, v_prod_id,
            nullif(v_line ->> 'input_uom_id', '')::uuid,
            coalesce(nullif(v_line ->> 'requested_base', '')::bigint, v_qty_base),
            v_qty_base
          )
          on conflict (transfer_id, product_id) do update
            set dispatched_base = excluded.dispatched_base,
                input_uom_id = coalesce(excluded.input_uom_id, public.stock_transfer_lines.input_uom_id);

          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => v_from_node_id,
            p_to_node_id => v_transit_id,
            p_product_id => v_prod_id,
            p_qty_base => v_qty_base,
            p_reason => 'transfer_dispatch',
            p_idempotency_key => v_idem_key,
            p_input_uom_id => nullif(v_line ->> 'input_uom_id', '')::uuid,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'stock_transfer',
            p_reference_id => v_transfer_id,
            p_created_by => v_user_id,
            p_device_id => v_device_id,
            p_occurred_at => v_occurred_at,
            p_enforce_non_negative => true
          );
        end loop;

      elsif v_event_type = 'transfer_receive' then
        v_transfer_id := (v_payload ->> 'transfer_id')::uuid;

        select * into v_transfer
        from public.stock_transfers
        where id = v_transfer_id
          and org_id = p_org_id
        for update;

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

        for v_line in select * from jsonb_array_elements(v_payload -> 'lines') loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          if v_prod_id = any(v_seen_products) then
            raise exception 'DUPLICATE_TRANSFER_LINE: duplicate product % in receive payload', v_prod_id;
          end if;
          v_seen_products := array_append(v_seen_products, v_prod_id);

          select * into v_transfer_line
          from public.stock_transfer_lines
          where transfer_id = v_transfer_id
            and org_id = p_org_id
            and product_id = v_prod_id
          for update;

          if v_transfer_line is null then
            raise exception 'TRANSFER_LINE_NOT_FOUND: product % not on transfer %',
              v_prod_id, v_transfer_id;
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
              p_org_id => p_org_id,
              p_from_node_id => v_transit_id,
              p_to_node_id => v_transfer.to_node_id,
              p_product_id => v_transfer_line.product_id,
              p_qty_base => v_received_base,
              p_reason => 'transfer_receive',
              p_idempotency_key => v_idem_key,
              p_reference_type => 'stock_transfer',
              p_reference_id => v_transfer_id,
              p_created_by => v_user_id,
              p_device_id => v_device_id,
              p_occurred_at => v_occurred_at
            );
          end if;

          if v_damaged_base > 0 then
            v_has_variance := true;
            perform private.post_double_entry_movement(
              p_org_id => p_org_id,
              p_from_node_id => v_transit_id,
              p_to_node_id => v_quarantine_id,
              p_product_id => v_transfer_line.product_id,
              p_qty_base => v_damaged_base,
              p_reason => 'transfer_damage',
              p_idempotency_key => v_idem_key,
              p_reference_type => 'stock_transfer',
              p_reference_id => v_transfer_id,
              p_created_by => v_user_id,
              p_device_id => v_device_id,
              p_occurred_at => v_occurred_at
            );

            insert into public.stock_discrepancies (
              org_id, node_id, product_id, discrepancy_type,
              expected_base, actual_base, variance_base, reference_type, reference_id
            )
            values (
              p_org_id, v_transfer.to_node_id, v_transfer_line.product_id, 'transfer_damage',
              v_transfer_line.dispatched_base, v_received_base, -v_damaged_base,
              'stock_transfer', v_transfer_id
            );
          end if;

          if v_shortage_base > 0 then
            v_has_variance := true;
            perform private.post_double_entry_movement(
              p_org_id => p_org_id,
              p_from_node_id => v_transit_id,
              p_to_node_id => v_adjustment_id,
              p_product_id => v_transfer_line.product_id,
              p_qty_base => v_shortage_base,
              p_reason => 'transfer_shortage',
              p_idempotency_key => v_idem_key,
              p_reference_type => 'stock_transfer',
              p_reference_id => v_transfer_id,
              p_created_by => v_user_id,
              p_device_id => v_device_id,
              p_occurred_at => v_occurred_at
            );

            insert into public.stock_discrepancies (
              org_id, node_id, product_id, discrepancy_type,
              expected_base, actual_base, variance_base, reference_type, reference_id
            )
            values (
              p_org_id, v_transfer.to_node_id, v_transfer_line.product_id, 'transfer_shortage',
              v_transfer_line.dispatched_base, v_received_base, -v_shortage_base,
              'stock_transfer', v_transfer_id
            );
          end if;

          update public.stock_transfer_lines
          set received_base = v_received_base,
              damaged_base = v_damaged_base
          where id = v_transfer_line.id;
        end loop;

        select count(*) into v_expected_line_count
        from public.stock_transfer_lines
        where transfer_id = v_transfer_id
          and org_id = p_org_id;

        if coalesce(array_length(v_seen_products, 1), 0) <> v_expected_line_count then
          raise exception 'INCOMPLETE_TRANSFER_RECEIVE: received % of % lines on transfer %',
            coalesce(array_length(v_seen_products, 1), 0), v_expected_line_count, v_transfer_id;
        end if;

        update public.stock_transfers
        set status = case when v_has_variance then 'partially_received' else 'received' end,
            received_by = v_user_id,
            received_at = v_occurred_at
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

        for v_line in select * from jsonb_array_elements(v_payload -> 'lines') loop
          v_qty_base := private.resolve_qty_base(
            p_org_id,
            (v_line ->> 'product_id')::uuid,
            nullif(v_line ->> 'input_uom_id', '')::uuid,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint,
            true
          );

          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => v_from_node_id,
            p_to_node_id => v_to_node_id,
            p_product_id => (v_line ->> 'product_id')::uuid,
            p_qty_base => v_qty_base,
            p_reason => 'direct_transfer',
            p_idempotency_key => v_idem_key,
            p_input_uom_id => nullif(v_line ->> 'input_uom_id', '')::uuid,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'direct_transfer',
            p_reference_id => nullif(v_payload ->> 'transfer_id', '')::uuid,
            p_created_by => v_user_id,
            p_device_id => v_device_id,
            p_occurred_at => v_occurred_at,
            p_enforce_non_negative => true
          );
        end loop;

      elsif v_event_type = 'pos_sale' then
        if jsonb_typeof(v_payload -> 'lines') <> 'array' or jsonb_array_length(v_payload -> 'lines') = 0 then
          raise exception 'INVALID_PAYLOAD: pos_sale requires at least one line';
        end if;
        if jsonb_array_length(v_payload -> 'lines') > 500 then
          raise exception 'LINES_TOO_LARGE: max 500 lines per event';
        end if;

        select * into v_terminal
        from public.pos_terminals
        where id = (v_payload ->> 'pos_terminal_id')::uuid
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

        v_sale_id := coalesce(nullif(v_payload ->> 'sale_id', '')::uuid, gen_random_uuid());
        v_expected_total_minor := 0;
        v_declared_total_minor := nullif(v_payload ->> 'total_minor', '')::bigint;

        insert into public.pos_sales (
          id, org_id, pos_terminal_id, location_node_id, stock_node_id,
          receipt_no, total_minor, status, idempotency_key, sold_by, device_id, sold_at
        )
        values (
          v_sale_id,
          p_org_id,
          v_terminal.id,
          v_terminal.location_node_id,
          v_terminal.stock_node_id,
          coalesce(nullif(v_payload ->> 'receipt_no', ''), 'RCP-' || left(v_sale_id::text, 8)),
          coalesce(v_declared_total_minor, 0),
          'completed',
          v_idem_key,
          v_user_id,
          v_device_id,
          v_occurred_at
        );

        for v_line in select * from jsonb_array_elements(v_payload -> 'lines') loop
          v_qty_base := private.resolve_qty_base(
            p_org_id,
            (v_line ->> 'product_id')::uuid,
            nullif(v_line ->> 'product_uom_id', '')::uuid,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint,
            true
          );

          v_input_qty := coalesce(nullif(v_line ->> 'input_qty', '')::bigint, v_qty_base);
          v_unit_price_minor := coalesce((v_line ->> 'unit_price_minor')::bigint, 0);
          if v_unit_price_minor < 0 then
            raise exception 'INVALID_PRICE: unit_price_minor must be >= 0';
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

          v_expected_total_minor := v_expected_total_minor + v_line_total_minor;

          insert into public.pos_sale_lines (
            org_id, sale_id, product_id, product_uom_id,
            input_qty, qty_base, unit_price_minor, line_total_minor
          )
          values (
            p_org_id,
            v_sale_id,
            (v_line ->> 'product_id')::uuid,
            nullif(v_line ->> 'product_uom_id', '')::uuid,
            v_input_qty,
            v_qty_base,
            v_unit_price_minor,
            v_line_total_minor
          );

          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => v_terminal.stock_node_id,
            p_to_node_id => v_customer_id,
            p_product_id => (v_line ->> 'product_id')::uuid,
            p_qty_base => v_qty_base,
            p_reason => 'pos_sale',
            p_idempotency_key => v_idem_key,
            p_input_uom_id => nullif(v_line ->> 'product_uom_id', '')::uuid,
            p_input_qty => v_input_qty,
            p_reference_type => 'pos_sale',
            p_reference_id => v_sale_id,
            p_created_by => v_user_id,
            p_device_id => v_device_id,
            p_occurred_at => v_occurred_at,
            p_enforce_non_negative => false,
            p_record_negative_discrepancy => true
          );
        end loop;

        if v_declared_total_minor is not null and v_declared_total_minor <> v_expected_total_minor then
          raise exception 'TOTAL_MISMATCH: sale total_minor % does not match sum of lines %',
            v_declared_total_minor, v_expected_total_minor;
        end if;

        if v_declared_total_minor is null then
          update public.pos_sales
          set total_minor = v_expected_total_minor
          where id = v_sale_id and org_id = p_org_id;
        end if;

      elsif v_event_type = 'pos_return' then
        if jsonb_typeof(v_payload -> 'lines') <> 'array' or jsonb_array_length(v_payload -> 'lines') = 0 then
          raise exception 'INVALID_PAYLOAD: pos_return requires at least one line';
        end if;
        if jsonb_array_length(v_payload -> 'lines') > 500 then
          raise exception 'LINES_TOO_LARGE: max 500 lines per event';
        end if;

        select * into v_terminal
        from public.pos_terminals
        where id = (v_payload ->> 'pos_terminal_id')::uuid
          and org_id = p_org_id;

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
          select * into v_orig_sale
          from public.pos_sales
          where id = v_orig_sale_id
            and org_id = p_org_id
          for update;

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

        for v_line in select * from jsonb_array_elements(v_payload -> 'lines') loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id,
            v_prod_id,
            nullif(v_line ->> 'product_uom_id', '')::uuid,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint,
            false
          );

          if not coalesce((v_line ->> 'is_damaged')::boolean, false)
             and not private.is_physical_org_node(p_org_id, v_terminal.stock_node_id) then
            raise exception 'INVALID_NODE: POS stock node must be active for sellable returns';
          end if;

          if v_orig_sale_id is not null then
            select coalesce(sum(qty_base), 0) into v_sold_base
            from public.pos_sale_lines
            where org_id = p_org_id
              and sale_id = v_orig_sale_id
              and product_id = v_prod_id;

            -- Prior lines in this event are already in stock_ledger, so add only v_qty_base
            select coalesce(sum(delta_base) filter (where delta_base > 0), 0) into v_returned_base
            from public.stock_ledger
            where org_id = p_org_id
              and reference_type = 'pos_sale'
              and reference_id = v_orig_sale_id
              and reason = 'pos_return'
              and product_id = v_prod_id;

            if (v_returned_base + v_qty_base) > v_sold_base then
              raise exception 'RETURN_EXCEEDS_SOLD: product % return exceeds sold qty (%)',
                v_prod_id, v_sold_base;
            end if;
          end if;

          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => v_customer_id,
            p_to_node_id => case
              when coalesce((v_line ->> 'is_damaged')::boolean, false) then v_quarantine_id
              else v_terminal.stock_node_id
            end,
            p_product_id => v_prod_id,
            p_qty_base => v_qty_base,
            p_reason => 'pos_return',
            p_idempotency_key => v_idem_key,
            p_input_uom_id => nullif(v_line ->> 'product_uom_id', '')::uuid,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'pos_sale',
            p_reference_id => v_orig_sale_id,
            p_created_by => v_user_id,
            p_device_id => v_device_id,
            p_occurred_at => v_occurred_at
          );
        end loop;

        if coalesce((v_payload ->> 'mark_refunded')::boolean, false) and v_orig_sale_id is not null then
          update public.pos_sales
          set status = 'refunded'
          where id = v_orig_sale_id
            and org_id = p_org_id
            and status = 'completed';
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
        if not exists (
          select 1 from public.products
          where id = v_prod_id and org_id = p_org_id
        ) then
          raise exception 'PRODUCT_NOT_FOUND: product % does not belong to org %', v_prod_id, p_org_id;
        end if;

        v_adj_reason := coalesce(nullif(v_payload ->> 'reason', ''), 'adjustment');
        if v_adj_reason not in ('adjustment', 'opening_balance') then
          raise exception 'INVALID_REASON: adjustment reason % is not allowed', v_adj_reason;
        end if;

        v_delta_base := (v_payload ->> 'delta_base')::bigint;
        if v_delta_base is null or v_delta_base = 0 then
          raise exception 'INVALID_DELTA: delta_base must be non-zero';
        end if;
        if v_delta_base = -9223372036854775808 then
          raise exception 'INVALID_DELTA: delta_base out of range';
        end if;

        if v_delta_base > 0 then
          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => v_adjustment_id,
            p_to_node_id => v_target_node_id,
            p_product_id => v_prod_id,
            p_qty_base => v_delta_base,
            p_reason => v_adj_reason,
            p_idempotency_key => v_idem_key,
            p_reference_type => 'adjustment',
            p_created_by => v_user_id,
            p_device_id => v_device_id,
            p_occurred_at => v_occurred_at,
            p_note => nullif(v_payload ->> 'note', '')
          );
        else
          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => v_target_node_id,
            p_to_node_id => v_adjustment_id,
            p_product_id => v_prod_id,
            p_qty_base => abs(v_delta_base),
            p_reason => v_adj_reason,
            p_idempotency_key => v_idem_key,
            p_reference_type => 'adjustment',
            p_created_by => v_user_id,
            p_device_id => v_device_id,
            p_occurred_at => v_occurred_at,
            p_record_negative_discrepancy => true,
            p_note => nullif(v_payload ->> 'note', '')
          );
        end if;

      else
        raise exception 'UNSUPPORTED_EVENT: unknown event_type %', v_event_type;
      end if;

      select last_value into v_seq from public.gx_sync_seq;

      insert into public.processed_events (
        org_id, idempotency_key, device_id, event_type, result_status, result_payload
      )
      values (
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

create or replace function public.sync_pull_changes(
  p_org_id uuid,
  p_cursor bigint default 0,
  p_node_id uuid default null,
  p_limit int default 500
)
returns jsonb
language plpgsql
security definer
stable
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
  v_nodes jsonb;
  v_terminals jsonb;
  v_products jsonb;
  v_uoms jsonb;
  v_barcodes jsonb;
  v_balances jsonb;
  v_transfers jsonb;
  v_transfer_lines jsonb;
  v_discrepancies jsonb;
begin
  if v_user_id is null then
    raise exception 'FORBIDDEN: caller is not authenticated';
  end if;

  select role, scoped_node_id into v_member
  from public.org_members
  where org_id = p_org_id
    and user_id = v_user_id;

  if not found then
    raise exception 'FORBIDDEN: caller is not a member of org %', p_org_id;
  end if;

  if v_member.role not in ('owner', 'admin', 'warehouse_manager')
     and v_member.scoped_node_id is not null then
    v_allowed_nodes := private.allowed_node_subtree(p_org_id, v_member.scoped_node_id);
  end if;

  if p_node_id is not null then
    v_requested_nodes := private.allowed_node_subtree(p_org_id, p_node_id);
    if v_allowed_nodes is not null then
      select coalesce(array_agg(n), array[]::uuid[]) into v_filter_nodes
      from unnest(v_allowed_nodes) n
      where n = any(v_requested_nodes);
    else
      v_filter_nodes := v_requested_nodes;
    end if;
  else
    v_filter_nodes := v_allowed_nodes;
  end if;

  with all_seqs as (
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
  ),
  bounded as (
    select sync_seq from all_seqs order by sync_seq asc limit v_limit + 1
  ),
  page_slice as (
    select sync_seq from bounded order by sync_seq asc limit v_limit
  )
  select
    (select count(*) from bounded),
    (select max(sync_seq) from page_slice)
  into v_total_found, v_cutoff;

  if v_cutoff is null then
    return jsonb_build_object(
      'next_cursor', v_cursor,
      'has_more', false,
      'changes', jsonb_build_object(
        'stock_nodes', '[]'::jsonb,
        'pos_terminals', '[]'::jsonb,
        'products', '[]'::jsonb,
        'product_uoms', '[]'::jsonb,
        'product_barcodes', '[]'::jsonb,
        'stock_balances', '[]'::jsonb,
        'stock_transfers', '[]'::jsonb,
        'stock_transfer_lines', '[]'::jsonb,
        'stock_discrepancies', '[]'::jsonb
      )
    );
  end if;

  v_has_more := v_total_found > v_limit;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_nodes
  from public.stock_nodes t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_terminals
  from public.pos_terminals t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.location_node_id = any(v_filter_nodes) or t.stock_node_id = any(v_filter_nodes));

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_products
  from public.products t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_uoms
  from public.product_uoms t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_barcodes
  from public.product_barcodes t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_balances
  from public.stock_balances t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.node_id = any(v_filter_nodes));

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_transfers
  from public.stock_transfers t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.from_node_id = any(v_filter_nodes) or t.to_node_id = any(v_filter_nodes));

  select coalesce(jsonb_agg(to_jsonb(tl) order by tl.sync_seq), '[]'::jsonb) into v_transfer_lines
  from public.stock_transfer_lines tl
  join public.stock_transfers t on t.id = tl.transfer_id and t.org_id = tl.org_id
  where tl.org_id = p_org_id and tl.sync_seq > v_cursor and tl.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.from_node_id = any(v_filter_nodes) or t.to_node_id = any(v_filter_nodes));

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_discrepancies
  from public.stock_discrepancies t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff
    and (v_filter_nodes is null or t.node_id = any(v_filter_nodes));

  return jsonb_build_object(
    'next_cursor', v_cutoff,
    'has_more', v_has_more,
    'changes', jsonb_build_object(
      'stock_nodes', v_nodes,
      'pos_terminals', v_terminals,
      'products', v_products,
      'product_uoms', v_uoms,
      'product_barcodes', v_barcodes,
      'stock_balances', v_balances,
      'stock_transfers', v_transfers,
      'stock_transfer_lines', v_transfer_lines,
      'stock_discrepancies', v_discrepancies
    )
  );
end;
$$;

-- Restrict public RPC execute rights strictly to authenticated callers
revoke execute on function public.create_organization_with_defaults(text, text, text) from public, anon;
revoke execute on function public.sync_push_batch(uuid, text, jsonb) from public, anon;
revoke execute on function public.sync_pull_changes(uuid, bigint, uuid, int) from public, anon;
revoke execute on function public.resolve_stock_discrepancy(uuid, uuid, text) from public, anon;
revoke execute on function public.create_pos_terminal_atomic(uuid, uuid, text, text, boolean) from public, anon;
revoke execute on function public.create_product_atomic(uuid, text, text, text, bigint, bigint, text) from public, anon;
revoke execute on function public.add_product_uom_atomic(uuid, uuid, text, text, bigint, bigint, boolean, boolean, text) from public, anon;
revoke execute on function public.list_stock_ledger(uuid, uuid, uuid, text, int) from public, anon;
revoke execute on function public.list_pos_sales(uuid, uuid, int) from public, anon;

grant execute on function public.create_organization_with_defaults(text, text, text) to authenticated;
grant execute on function public.sync_push_batch(uuid, text, jsonb) to authenticated;
grant execute on function public.sync_pull_changes(uuid, bigint, uuid, int) to authenticated;
grant execute on function public.resolve_stock_discrepancy(uuid, uuid, text) to authenticated;
grant execute on function public.create_pos_terminal_atomic(uuid, uuid, text, text, boolean) to authenticated;
grant execute on function public.create_product_atomic(uuid, text, text, text, bigint, bigint, text) to authenticated;
grant execute on function public.add_product_uom_atomic(uuid, uuid, text, text, bigint, bigint, boolean, boolean, text) to authenticated;
grant execute on function public.list_stock_ledger(uuid, uuid, uuid, text, int) to authenticated;
grant execute on function public.list_pos_sales(uuid, uuid, int) to authenticated;
