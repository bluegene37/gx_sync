-- Gene - Dec, 25, 2026: fix UOM FK isolation, sync concurrency, tombstones, POS pricing, scoped role fail-closed checks, and ledger indexing

-- 1. Composite (org_id, product_id, id) FKs for UOM references
alter table public.product_uoms
  drop constraint if exists product_uoms_org_prod_id_uq;
alter table public.product_uoms
  add constraint product_uoms_org_prod_id_uq unique (org_id, product_id, id);

alter table public.stock_ledger
  drop constraint if exists stock_ledger_input_uom_id_fkey;
alter table public.stock_ledger
  add constraint stock_ledger_input_uom_id_fkey
  foreign key (org_id, product_id, input_uom_id)
  references public.product_uoms (org_id, product_id, id)
  match simple
  on delete set null (input_uom_id);

alter table public.stock_transfer_lines
  drop constraint if exists stock_transfer_lines_input_uom_id_fkey;
alter table public.stock_transfer_lines
  add constraint stock_transfer_lines_input_uom_id_fkey
  foreign key (org_id, product_id, input_uom_id)
  references public.product_uoms (org_id, product_id, id)
  match simple
  on delete set null (input_uom_id);

alter table public.pos_sale_lines
  drop constraint if exists pos_sale_lines_product_uom_id_fkey;
alter table public.pos_sale_lines
  add constraint pos_sale_lines_product_uom_id_fkey
  foreign key (org_id, product_id, product_uom_id)
  references public.product_uoms (org_id, product_id, id)
  match simple
  on delete set null (product_uom_id);

-- 2. Partial index for POS return lookups on stock_ledger
create index if not exists stock_ledger_ref_idx
  on public.stock_ledger (org_id, reference_type, reference_id, product_id)
  where reference_id is not null;

-- 3. Per-org shared advisory lock in bump_sync_seq so sync_pull_changes never skips uncommitted writers
create or replace function public.bump_sync_seq()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform pg_advisory_xact_lock_shared(hashtextextended('gx_sync_org:' || new.org_id::text, 0));
  new.sync_seq := nextval('public.gx_sync_seq');
  return new;
end;
$$;

revoke execute on function public.bump_sync_seq() from public, anon, authenticated;

-- 4. Tombstone table + triggers so hard deletes on master tables sync to Drift clients
create table if not exists public.sync_tombstones (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id) on delete cascade,
  table_name text not null check (
    table_name in (
      'stock_nodes',
      'pos_terminals',
      'products',
      'product_uoms',
      'product_barcodes'
    )
  ),
  record_id uuid not null,
  deleted_at timestamptz not null default now(),
  sync_seq bigint not null default 0
);

create index if not exists sync_tombstones_org_sync_idx
  on public.sync_tombstones (org_id, sync_seq);

alter table public.sync_tombstones enable row level security;

revoke all on public.sync_tombstones from public, anon, authenticated;
grant select on public.sync_tombstones to authenticated;

drop policy if exists sync_tombstones_select on public.sync_tombstones;
create policy sync_tombstones_select on public.sync_tombstones
  for select to authenticated
  using ((select private.is_org_member(org_id)));

drop trigger if exists sync_tombstones_sync_seq_trg on public.sync_tombstones;
create trigger sync_tombstones_sync_seq_trg
  before insert on public.sync_tombstones
  for each row execute function public.bump_sync_seq();

create or replace function public.record_sync_tombstone()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Skip tombstone inserts when the parent organization itself is being cascade-deleted
  if exists (select 1 from public.organizations where id = old.org_id) then
    insert into public.sync_tombstones (org_id, table_name, record_id)
    values (old.org_id, tg_table_name, old.id);
  end if;
  return old;
end;
$$;

revoke execute on function public.record_sync_tombstone() from public, anon, authenticated;

drop trigger if exists stock_nodes_tombstone_trg on public.stock_nodes;
create trigger stock_nodes_tombstone_trg
  after delete on public.stock_nodes
  for each row execute function public.record_sync_tombstone();

drop trigger if exists pos_terminals_tombstone_trg on public.pos_terminals;
create trigger pos_terminals_tombstone_trg
  after delete on public.pos_terminals
  for each row execute function public.record_sync_tombstone();

drop trigger if exists products_tombstone_trg on public.products;
create trigger products_tombstone_trg
  after delete on public.products
  for each row execute function public.record_sync_tombstone();

drop trigger if exists product_uoms_tombstone_trg on public.product_uoms;
create trigger product_uoms_tombstone_trg
  after delete on public.product_uoms
  for each row execute function public.record_sync_tombstone();

drop trigger if exists product_barcodes_tombstone_trg on public.product_barcodes;
create trigger product_barcodes_tombstone_trg
  after delete on public.product_barcodes
  for each row execute function public.record_sync_tombstone();

-- 5. Fail-closed node access for scoped roles and require scoped_node_id on cashier/location_manager
create or replace function private.can_access_node(p_org_id uuid, p_node_id uuid)
returns boolean
language sql
security definer
stable
set search_path = ''
as $$
  with recursive member_scope as (
    select m.role, m.scoped_node_id
    from public.org_members m
    where m.org_id = p_org_id
      and m.user_id = (select auth.uid())
  ),
  allowed_nodes as (
    select n.id
    from public.stock_nodes n
    join member_scope ms on ms.scoped_node_id = n.id
    where n.org_id = p_org_id
    union all
    select child.id
    from public.stock_nodes child
    join allowed_nodes an on child.parent_id = an.id
    where child.org_id = p_org_id
  )
  cycle id set is_cycle using path
  select exists (
    select 1 from member_scope ms
    where ms.role in ('owner', 'admin', 'warehouse_manager')
  ) or exists (
    select 1 from allowed_nodes an
    where an.id = p_node_id
      and not an.is_cycle
  );
$$;

revoke execute on function private.can_access_node(uuid, uuid) from public, anon;
grant execute on function private.can_access_node(uuid, uuid) to authenticated;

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

  if tg_op in ('INSERT', 'UPDATE') then
    if new.role in ('location_manager', 'cashier') and new.scoped_node_id is null then
      raise exception 'INVALID_SCOPE: location_manager and cashier must be assigned a scoped_node_id';
    end if;

    if new.scoped_node_id is not null then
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

revoke execute on function public.validate_org_member_change() from public, anon, authenticated;

-- 6. Block deactivating nodes with active children/terminals, and lock UOM multiplier once referenced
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

  if tg_op = 'UPDATE' and old.is_active = true and new.is_active = false then
    if exists (
      select 1
      from public.stock_nodes child
      where child.org_id = new.org_id
        and child.parent_id = new.id
        and child.is_active = true
    ) then
      raise exception 'NODE_HAS_ACTIVE_CHILDREN: deactivate child stock nodes first';
    end if;

    if exists (
      select 1
      from public.pos_terminals t
      where t.org_id = new.org_id
        and t.is_active = true
        and (t.location_node_id = new.id or t.stock_node_id = new.id)
    ) then
      raise exception 'NODE_HAS_ACTIVE_TERMINALS: deactivate attached POS terminals first';
    end if;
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

revoke execute on function public.validate_stock_node_parent() from public, anon, authenticated;

create or replace function public.validate_product_uom_org()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' and new.product_id <> old.product_id then
    raise exception 'IMMUTABLE_PRODUCT_ID: product_id cannot be changed';
  end if;

  if tg_op = 'UPDATE' and new.multiplier_to_base <> old.multiplier_to_base then
    if exists (
      select 1 from public.stock_ledger l
      where l.org_id = old.org_id and l.input_uom_id = old.id
      limit 1
    ) or exists (
      select 1 from public.pos_sale_lines s
      where s.org_id = old.org_id and s.product_uom_id = old.id
      limit 1
    ) then
      raise exception 'IMMUTABLE_UOM_MULTIPLIER: multiplier_to_base cannot be changed after movements reference this UOM';
    end if;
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

revoke execute on function public.validate_product_uom_org() from public, anon, authenticated;

-- 7. Always validate p_uom_id when non-null and enforce input_qty = qty_base when p_uom_id is null
create or replace function private.resolve_qty_base(
  p_org_id uuid,
  p_product_id uuid,
  p_uom_id uuid,
  p_input_qty bigint,
  p_qty_base bigint,
  p_require_active boolean default true
)
returns bigint
language plpgsql
security definer
stable
set search_path = ''
as $$
declare
  v_is_active boolean;
  v_mult bigint;
  v_calc bigint;
begin
  select is_active into v_is_active
  from public.products
  where id = p_product_id and org_id = p_org_id;

  if not found then
    raise exception 'PRODUCT_NOT_FOUND: product % does not belong to org %', p_product_id, p_org_id;
  end if;

  if p_require_active and not v_is_active then
    raise exception 'PRODUCT_INACTIVE: product % is inactive', p_product_id;
  end if;

  if p_uom_id is not null then
    select multiplier_to_base into v_mult
    from public.product_uoms
    where id = p_uom_id
      and org_id = p_org_id
      and product_id = p_product_id;

    if v_mult is null then
      raise exception 'UOM_NOT_FOUND: uom % is invalid for product %', p_uom_id, p_product_id;
    end if;

    if p_input_qty is not null then
      if p_input_qty <= 0 then
        raise exception 'INVALID_QTY: input_qty must be positive';
      end if;

      v_calc := p_input_qty * v_mult;
      if p_qty_base is not null and p_qty_base <> v_calc then
        raise exception 'QTY_MISMATCH: qty_base % does not match input_qty * multiplier (%)', p_qty_base, v_calc;
      end if;
      return v_calc;
    end if;

    if p_qty_base is null or p_qty_base <= 0 then
      raise exception 'INVALID_QTY: qty_base must be positive';
    end if;
    return p_qty_base;
  end if;

  if p_input_qty is not null then
    if p_input_qty <= 0 then
      raise exception 'INVALID_QTY: input_qty must be positive';
    end if;
    if p_qty_base is not null and p_qty_base <> p_input_qty then
      raise exception 'QTY_MISMATCH: qty_base % must match input_qty % when no UOM is set', p_qty_base, p_input_qty;
    end if;
    return p_input_qty;
  end if;

  if p_qty_base is null or p_qty_base <= 0 then
    raise exception 'INVALID_QTY: qty_base must be positive';
  end if;
  return p_qty_base;
end;
$$;

revoke execute on function private.resolve_qty_base(uuid, uuid, uuid, bigint, bigint, boolean) from public, anon, authenticated;

-- 8. Sort balance seed rows in post_double_entry_movement to avoid insert-order deadlocks
create or replace function private.post_double_entry_movement(
  p_org_id uuid,
  p_from_node_id uuid,
  p_to_node_id uuid,
  p_product_id uuid,
  p_qty_base bigint,
  p_reason text,
  p_idempotency_key uuid,
  p_input_uom_id uuid default null,
  p_input_qty bigint default null,
  p_reference_type text default null,
  p_reference_id uuid default null,
  p_created_by uuid default null,
  p_device_id text default null,
  p_occurred_at timestamptz default now(),
  p_enforce_non_negative boolean default false,
  p_record_negative_discrepancy boolean default false,
  p_note text default null
)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_from_node record;
  v_to_org uuid;
  v_first_node uuid;
  v_second_node uuid;
  v_current_from bigint;
  v_new_from bigint;
  v_group_id uuid := gen_random_uuid();
begin
  if p_qty_base <= 0 then
    raise exception 'INVALID_QTY: movement qty_base must be > 0';
  end if;

  if p_from_node_id = p_to_node_id then
    raise exception 'INVALID_NODES: source and destination node cannot be the same';
  end if;

  select org_id, is_system, allow_negative_stock into v_from_node
  from public.stock_nodes
  where id = p_from_node_id;

  if v_from_node is null or v_from_node.org_id <> p_org_id then
    raise exception 'NODE_NOT_FOUND: source node % not in org', p_from_node_id;
  end if;

  select org_id into v_to_org
  from public.stock_nodes
  where id = p_to_node_id;

  if v_to_org is null or v_to_org <> p_org_id then
    raise exception 'NODE_NOT_FOUND: destination node % not in org', p_to_node_id;
  end if;

  if p_from_node_id < p_to_node_id then
    v_first_node := p_from_node_id;
    v_second_node := p_to_node_id;
  else
    v_first_node := p_to_node_id;
    v_second_node := p_from_node_id;
  end if;

  insert into public.stock_balances (org_id, node_id, product_id, on_hand_base)
  values
    (p_org_id, v_first_node, p_product_id, 0),
    (p_org_id, v_second_node, p_product_id, 0)
  on conflict (org_id, node_id, product_id) do nothing;

  perform 1
  from public.stock_balances
  where org_id = p_org_id
    and product_id = p_product_id
    and node_id in (v_first_node, v_second_node)
  order by node_id, product_id
  for update;

  select on_hand_base into v_current_from
  from public.stock_balances
  where org_id = p_org_id
    and node_id = p_from_node_id
    and product_id = p_product_id;

  v_new_from := v_current_from - p_qty_base;

  if p_enforce_non_negative
     and not v_from_node.is_system
     and not v_from_node.allow_negative_stock
     and v_new_from < 0 then
    raise exception 'INSUFFICIENT_STOCK: node % has % base units, requested %',
      p_from_node_id, v_current_from, p_qty_base;
  end if;

  update public.stock_balances
  set on_hand_base = on_hand_base - p_qty_base,
      updated_at = now()
  where org_id = p_org_id
    and node_id = p_from_node_id
    and product_id = p_product_id;

  update public.stock_balances
  set on_hand_base = on_hand_base + p_qty_base,
      updated_at = now()
  where org_id = p_org_id
    and node_id = p_to_node_id
    and product_id = p_product_id;

  insert into public.stock_ledger (
    org_id, movement_group_id, node_id, counterparty_node_id, product_id,
    delta_base, input_uom_id, input_qty, reason, reference_type, reference_id,
    idempotency_key, created_by, device_id, note, occurred_at
  )
  values
    (
      p_org_id, v_group_id, p_from_node_id, p_to_node_id, p_product_id,
      -p_qty_base, p_input_uom_id, p_input_qty, p_reason, p_reference_type, p_reference_id,
      p_idempotency_key, p_created_by, p_device_id, p_note, p_occurred_at
    ),
    (
      p_org_id, v_group_id, p_to_node_id, p_from_node_id, p_product_id,
      p_qty_base, p_input_uom_id, p_input_qty, p_reason, p_reference_type, p_reference_id,
      p_idempotency_key, p_created_by, p_device_id, p_note, p_occurred_at
    );

  if p_record_negative_discrepancy
     and not v_from_node.is_system
     and not v_from_node.allow_negative_stock
     and v_new_from < 0 then
    insert into public.stock_discrepancies (
      org_id, node_id, product_id, discrepancy_type,
      expected_base, actual_base, variance_base, reference_type, reference_id
    )
    values (
      p_org_id, p_from_node_id, p_product_id, 'negative_stock',
      0, v_new_from, v_new_from, p_reference_type, p_reference_id
    );
  end if;

  return v_new_from;
end;
$$;

revoke execute on function private.post_double_entry_movement(
  uuid, uuid, uuid, uuid, bigint, text, uuid, uuid, bigint, text, uuid, uuid, text, timestamptz, boolean, boolean, text
) from public, anon, authenticated;

-- 9. Null-safe input handling on atomic admin RPCs + per-org shared sync lock
create or replace function public.create_pos_terminal_atomic(
  p_org_id uuid,
  p_location_node_id uuid,
  p_code text,
  p_name text,
  p_dedicated_stock_node boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_code text := upper(trim(coalesce(p_code, '')));
  v_name text := trim(coalesce(p_name, ''));
  v_stock_node_id uuid := p_location_node_id;
  v_terminal public.pos_terminals;
begin
  if v_user_id is null
     or not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager']) then
    raise exception 'FORBIDDEN: insufficient role to create POS terminal';
  end if;

  if v_code = '' or v_name = '' then
    raise exception 'INVALID_INPUT: POS code and name are required';
  end if;

  if not private.is_physical_org_node(p_org_id, p_location_node_id) then
    raise exception 'INVALID_NODE: location_node_id must be an active physical node in org';
  end if;

  if not private.can_access_node(p_org_id, p_location_node_id) then
    raise exception 'FORBIDDEN: user cannot manage POS terminals at node %', p_location_node_id;
  end if;

  perform pg_advisory_xact_lock_shared(hashtextextended('gx_sync_org:' || p_org_id::text, 0));

  if p_dedicated_stock_node then
    insert into public.stock_nodes (
      org_id, parent_id, node_type, code, name, is_system, allow_negative_stock
    )
    values (
      p_org_id, p_location_node_id, 'pos_station', v_code || '_STOCK', v_name || ' Stock', false, false
    )
    returning id into v_stock_node_id;
  end if;

  insert into public.pos_terminals (
    org_id, location_node_id, stock_node_id, code, name
  )
  values (
    p_org_id, p_location_node_id, v_stock_node_id, v_code, v_name
  )
  returning * into v_terminal;

  return to_jsonb(v_terminal);
end;
$$;

create or replace function public.create_product_atomic(
  p_org_id uuid,
  p_sku text,
  p_name text,
  p_base_uom text default 'pcs',
  p_cost_minor bigint default 0,
  p_price_minor bigint default 0,
  p_barcode text default null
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

  perform pg_advisory_xact_lock_shared(hashtextextended('gx_sync_org:' || p_org_id::text, 0));

  insert into public.products (
    org_id, sku, name, base_uom, cost_minor, price_minor
  )
  values (
    p_org_id, v_sku, v_name, v_base_uom, p_cost_minor, p_price_minor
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

create or replace function public.add_product_uom_atomic(
  p_org_id uuid,
  p_product_id uuid,
  p_uom_code text,
  p_name text,
  p_multiplier_to_base bigint,
  p_sell_price_minor bigint default null,
  p_is_default_receive boolean default false,
  p_is_default_sell boolean default false,
  p_barcode text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_code text := trim(coalesce(p_uom_code, ''));
  v_name text := trim(coalesce(p_name, ''));
  v_barcode text := nullif(trim(coalesce(p_barcode, '')), '');
  v_uom public.product_uoms;
begin
  if v_user_id is null
     or not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager']) then
    raise exception 'FORBIDDEN: insufficient role to add product UOM';
  end if;

  if not exists (
    select 1 from public.products where id = p_product_id and org_id = p_org_id
  ) then
    raise exception 'PRODUCT_NOT_FOUND: product % not in org', p_product_id;
  end if;

  if v_code = '' or v_name = '' or p_multiplier_to_base is null or p_multiplier_to_base <= 0 then
    raise exception 'INVALID_INPUT: code, name, and positive multiplier are required';
  end if;

  if p_sell_price_minor is not null and p_sell_price_minor < 0 then
    raise exception 'INVALID_PRICE: sell_price_minor must be >= 0';
  end if;

  perform pg_advisory_xact_lock_shared(hashtextextended('gx_sync_org:' || p_org_id::text, 0));

  insert into public.product_uoms (
    org_id, product_id, uom_code, name, multiplier_to_base,
    sell_price_minor, is_default_receive, is_default_sell
  )
  values (
    p_org_id, p_product_id, v_code, v_name, p_multiplier_to_base,
    p_sell_price_minor, coalesce(p_is_default_receive, false), coalesce(p_is_default_sell, false)
  )
  returning * into v_uom;

  if v_barcode is not null then
    insert into public.product_barcodes (org_id, product_id, product_uom_id, barcode)
    values (p_org_id, p_product_id, v_uom.id, v_barcode);
  end if;

  return to_jsonb(v_uom);
end;
$$;

-- 10. Hardened sync_push_batch: concurrent idempotency lock, sorted lines, server-verified POS pricing,
--     partial dispatch receive count, and auto-refunded status on full POS return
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
  v_input_qty bigint;
  v_catalog_price_minor bigint;
  v_unit_price_minor bigint;
  v_line_total_minor bigint;
  v_expected_total_minor bigint;
  v_declared_total_minor bigint;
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
  v_sale_id uuid;
  v_orig_sale record;
  v_orig_sale_id uuid;
  v_sold_base bigint;
  v_returned_base bigint;
  v_total_sold_base bigint;
  v_total_returned_base bigint;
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

  -- Coordinate with sync_pull_changes so pulls never skip uncommitted sequence numbers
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

      -- Serialize concurrent retries carrying the same idempotency_key so retries return duplicate
      perform pg_advisory_xact_lock(
        hashtextextended(p_org_id::text || ':' || v_idem_key::text, 0)
      );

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

        for v_line in
          select elem
          from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          v_uom_id := nullif(v_line ->> 'input_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id,
            v_prod_id,
            v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint,
            true
          );

          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => v_supplier_id,
            p_to_node_id => v_target_node_id,
            p_product_id => v_prod_id,
            p_qty_base => v_qty_base,
            p_reason => 'receive',
            p_idempotency_key => v_idem_key,
            p_input_uom_id => v_uom_id,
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
          coalesce(nullif(v_payload ->> 'transfer_no', ''), 'REQ-' || left(replace(v_transfer_id::text, '-', ''), 12)),
          v_from_node_id,
          v_to_node_id,
          'requested',
          v_payload ->> 'notes',
          v_user_id
        );

        v_seen_products := array[]::uuid[];
        for v_line in
          select elem
          from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          if v_prod_id = any(v_seen_products) then
            raise exception 'DUPLICATE_TRANSFER_LINE: duplicate product % in request', v_prod_id;
          end if;
          v_seen_products := array_append(v_seen_products, v_prod_id);

          v_uom_id := nullif(v_line ->> 'input_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id,
            v_prod_id,
            v_uom_id,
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
            v_uom_id, v_qty_base, 0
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
            coalesce(nullif(v_payload ->> 'transfer_no', ''), 'TRF-' || left(replace(v_transfer_id::text, '-', ''), 12)),
            v_from_node_id,
            v_to_node_id,
            'dispatched',
            v_payload ->> 'notes',
            v_user_id,
            v_occurred_at
          );
        end if;

        v_seen_products := array[]::uuid[];
        for v_line in
          select elem
          from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          if v_prod_id = any(v_seen_products) then
            raise exception 'DUPLICATE_TRANSFER_LINE: duplicate product % in dispatch', v_prod_id;
          end if;
          v_seen_products := array_append(v_seen_products, v_prod_id);

          v_uom_id := nullif(v_line ->> 'input_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id,
            v_prod_id,
            v_uom_id,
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
            v_uom_id,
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
            p_input_uom_id => v_uom_id,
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

        for v_line in
          select elem
          from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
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

        -- Only require dispatched lines so omitted requested lines (dispatched_base = 0) do not block receipt
        select count(*) into v_expected_line_count
        from public.stock_transfer_lines
        where transfer_id = v_transfer_id
          and org_id = p_org_id
          and dispatched_base > 0;

        if (
          select count(*)
          from public.stock_transfer_lines
          where transfer_id = v_transfer_id
            and org_id = p_org_id
            and dispatched_base > 0
            and product_id = any(v_seen_products)
        ) <> v_expected_line_count then
          raise exception 'INCOMPLETE_TRANSFER_RECEIVE: missing one or more dispatched lines on transfer %',
            v_transfer_id;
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

        for v_line in
          select elem
          from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          v_uom_id := nullif(v_line ->> 'input_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id,
            v_prod_id,
            v_uom_id,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint,
            true
          );

          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => v_from_node_id,
            p_to_node_id => v_to_node_id,
            p_product_id => v_prod_id,
            p_qty_base => v_qty_base,
            p_reason => 'direct_transfer',
            p_idempotency_key => v_idem_key,
            p_input_uom_id => v_uom_id,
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
          coalesce(nullif(v_payload ->> 'receipt_no', ''), 'RCP-' || left(replace(v_sale_id::text, '-', ''), 12)),
          coalesce(v_declared_total_minor, 0),
          'completed',
          v_idem_key,
          v_user_id,
          v_device_id,
          v_occurred_at
        );

        for v_line in
          select elem
          from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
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

          -- Look up server catalog/UOM unit price so cashiers cannot spoof $0 sales
          if v_uom_id is not null then
            select coalesce(u.sell_price_minor, p.price_minor * u.multiplier_to_base)
            into v_catalog_price_minor
            from public.product_uoms u
            join public.products p on p.id = u.product_id and p.org_id = u.org_id
            where u.id = v_uom_id
              and u.org_id = p_org_id
              and u.product_id = v_prod_id;
          else
            select p.price_minor
            into v_catalog_price_minor
            from public.products p
            where p.id = v_prod_id
              and p.org_id = p_org_id;
          end if;

          v_unit_price_minor := coalesce(nullif(v_line ->> 'unit_price_minor', '')::bigint, v_catalog_price_minor);
          if v_unit_price_minor < 0 then
            raise exception 'INVALID_PRICE: unit_price_minor must be >= 0';
          end if;

          if v_unit_price_minor <> v_catalog_price_minor and not v_can_override_price then
            raise exception 'FORBIDDEN: cashiers cannot override catalog unit price (expected %, got %)',
              v_catalog_price_minor, v_unit_price_minor;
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
            v_prod_id,
            v_uom_id,
            v_input_qty,
            v_qty_base,
            v_unit_price_minor,
            v_line_total_minor
          );

          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => v_terminal.stock_node_id,
            p_to_node_id => v_customer_id,
            p_product_id => v_prod_id,
            p_qty_base => v_qty_base,
            p_reason => 'pos_sale',
            p_idempotency_key => v_idem_key,
            p_input_uom_id => v_uom_id,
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

        for v_line in
          select elem
          from jsonb_array_elements(v_payload -> 'lines') as elem
          order by coalesce(elem ->> 'product_id', '')
        loop
          v_prod_id := (v_line ->> 'product_id')::uuid;
          v_uom_id := nullif(v_line ->> 'product_uom_id', '')::uuid;
          v_qty_base := private.resolve_qty_base(
            p_org_id,
            v_prod_id,
            v_uom_id,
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
            p_input_uom_id => v_uom_id,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'pos_sale',
            p_reference_id => v_orig_sale_id,
            p_created_by => v_user_id,
            p_device_id => v_device_id,
            p_occurred_at => v_occurred_at
          );
        end loop;

        -- Only mark refunded when all sold units on the receipt have been returned
        if v_orig_sale_id is not null then
          select coalesce(sum(qty_base), 0) into v_total_sold_base
          from public.pos_sale_lines
          where org_id = p_org_id
            and sale_id = v_orig_sale_id;

          select coalesce(sum(delta_base) filter (where delta_base > 0), 0) into v_total_returned_base
          from public.stock_ledger
          where org_id = p_org_id
            and reference_type = 'pos_sale'
            and reference_id = v_orig_sale_id
            and reason = 'pos_return';

          if v_total_sold_base > 0 and v_total_returned_base >= v_total_sold_base then
            update public.pos_sales
            set status = 'refunded'
            where id = v_orig_sale_id
              and org_id = p_org_id
              and status = 'completed';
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

-- 11. Snapshot-safe sync_pull_changes with tombstones and fail-closed scoped roles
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
  v_nodes jsonb;
  v_terminals jsonb;
  v_products jsonb;
  v_uoms jsonb;
  v_barcodes jsonb;
  v_balances jsonb;
  v_transfers jsonb;
  v_transfer_lines jsonb;
  v_discrepancies jsonb;
  v_tombstones jsonb;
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

  -- Wait for any in-flight org writes to commit so cursors never skip sequence gaps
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
    union all
    select sync_seq from public.sync_tombstones
      where org_id = p_org_id and sync_seq > v_cursor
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
        'stock_discrepancies', '[]'::jsonb,
        'tombstones', '[]'::jsonb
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

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_tombstones
  from public.sync_tombstones t
  where t.org_id = p_org_id and t.sync_seq > v_cursor and t.sync_seq <= v_cutoff;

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
      'stock_discrepancies', v_discrepancies,
      'tombstones', v_tombstones
    )
  );
end;
$$;

-- 12. Fail-closed read RPCs when scoped roles have null scoped_node_id
create or replace function public.list_stock_ledger(
  p_org_id uuid,
  p_node_id uuid default null,
  p_product_id uuid default null,
  p_reason text default null,
  p_limit int default 100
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
  v_limit int := greatest(1, least(coalesce(p_limit, 100), 500));
  v_rows jsonb;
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

  if v_member.role not in ('owner', 'admin', 'warehouse_manager') then
    if v_member.scoped_node_id is null then
      v_allowed_nodes := array[]::uuid[];
    else
      v_allowed_nodes := private.allowed_node_subtree(p_org_id, v_member.scoped_node_id);
    end if;
  end if;

  select coalesce(jsonb_agg(to_jsonb(r)), '[]'::jsonb) into v_rows
  from (
    select l.*
    from public.stock_ledger l
    where l.org_id = p_org_id
      and (p_node_id is null or l.node_id = p_node_id)
      and (p_product_id is null or l.product_id = p_product_id)
      and (p_reason is null or l.reason = p_reason)
      and (v_allowed_nodes is null or l.node_id = any(v_allowed_nodes))
    order by l.recorded_at desc, l.sync_seq desc
    limit v_limit
  ) r;

  return v_rows;
end;
$$;

create or replace function public.list_pos_sales(
  p_org_id uuid,
  p_terminal_id uuid default null,
  p_limit int default 50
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
  v_limit int := greatest(1, least(coalesce(p_limit, 50), 200));
  v_rows jsonb;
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

  if v_member.role not in ('owner', 'admin', 'warehouse_manager') then
    if v_member.scoped_node_id is null then
      v_allowed_nodes := array[]::uuid[];
    else
      v_allowed_nodes := private.allowed_node_subtree(p_org_id, v_member.scoped_node_id);
    end if;
  end if;

  select coalesce(jsonb_agg(to_jsonb(r)), '[]'::jsonb) into v_rows
  from (
    select
      s.*,
      coalesce((
        select jsonb_agg(to_jsonb(sl) order by sl.id)
        from public.pos_sale_lines sl
        where sl.sale_id = s.id and sl.org_id = p_org_id
      ), '[]'::jsonb) as lines
    from public.pos_sales s
    where s.org_id = p_org_id
      and (p_terminal_id is null or s.pos_terminal_id = p_terminal_id)
      and (v_allowed_nodes is null
           or s.location_node_id = any(v_allowed_nodes)
           or s.stock_node_id = any(v_allowed_nodes))
    order by s.sold_at desc, s.sync_seq desc
    limit v_limit
  ) r;

  return v_rows;
end;
$$;

-- Re-assert strict execute grants on all updated public RPCs
revoke execute on function public.sync_push_batch(uuid, text, jsonb) from public, anon;
revoke execute on function public.sync_pull_changes(uuid, bigint, uuid, int) from public, anon;
revoke execute on function public.create_pos_terminal_atomic(uuid, uuid, text, text, boolean) from public, anon;
revoke execute on function public.create_product_atomic(uuid, text, text, text, bigint, bigint, text) from public, anon;
revoke execute on function public.add_product_uom_atomic(uuid, uuid, text, text, bigint, bigint, boolean, boolean, text) from public, anon;
revoke execute on function public.list_stock_ledger(uuid, uuid, uuid, text, int) from public, anon;
revoke execute on function public.list_pos_sales(uuid, uuid, int) from public, anon;

grant execute on function public.sync_push_batch(uuid, text, jsonb) to authenticated;
grant execute on function public.sync_pull_changes(uuid, bigint, uuid, int) to authenticated;
grant execute on function public.create_pos_terminal_atomic(uuid, uuid, text, text, boolean) to authenticated;
grant execute on function public.create_product_atomic(uuid, text, text, text, bigint, bigint, text) to authenticated;
grant execute on function public.add_product_uom_atomic(uuid, uuid, text, text, bigint, bigint, boolean, boolean, text) to authenticated;
grant execute on function public.list_stock_ledger(uuid, uuid, uuid, text, int) to authenticated;
grant execute on function public.list_pos_sales(uuid, uuid, int) to authenticated;
