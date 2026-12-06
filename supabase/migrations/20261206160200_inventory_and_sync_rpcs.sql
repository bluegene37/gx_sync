-- Transactional inventory ledger helpers and offline sync RPCs for gx_sync

-- Internal: look up one of the 5 system virtual nodes seeded for every org
create or replace function private.get_system_node_id(p_org_id uuid, p_node_type text)
returns uuid
language sql
security definer
stable
set search_path = ''
as $$
  select id
  from public.stock_nodes
  where org_id = p_org_id
    and node_type = p_node_type
    and is_system = true
  limit 1;
$$;

-- Internal: convert input_qty * uom multiplier into canonical integer base units
create or replace function private.resolve_qty_base(
  p_org_id uuid,
  p_product_id uuid,
  p_uom_id uuid,
  p_input_qty bigint,
  p_qty_base bigint
)
returns bigint
language plpgsql
security definer
stable
set search_path = ''
as $$
declare
  v_mult bigint;
  v_calc bigint;
begin
  if not exists (
    select 1 from public.products
    where id = p_product_id and org_id = p_org_id
  ) then
    raise exception 'PRODUCT_NOT_FOUND: product % does not belong to org %', p_product_id, p_org_id;
  end if;

  if p_uom_id is not null and p_input_qty is not null then
    if p_input_qty <= 0 then
      raise exception 'INVALID_QTY: input_qty must be positive';
    end if;

    select multiplier_to_base into v_mult
    from public.product_uoms
    where id = p_uom_id
      and org_id = p_org_id
      and product_id = p_product_id;

    if v_mult is null then
      raise exception 'UOM_NOT_FOUND: uom % is invalid for product %', p_uom_id, p_product_id;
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
end;
$$;

-- Internal: double-entry ledger write + deadlock-safe balance update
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
  p_record_negative_discrepancy boolean default false
)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_from_node record;
  v_to_org uuid;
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

  -- Seed balance rows if absent so we can lock both rows in deterministic order
  insert into public.stock_balances (org_id, node_id, product_id, on_hand_base)
  values
    (p_org_id, p_from_node_id, p_product_id, 0),
    (p_org_id, p_to_node_id, p_product_id, 0)
  on conflict (org_id, node_id, product_id) do nothing;

  -- Lock rows in fixed (node_id, product_id) order to prevent deadlocks
  perform 1
  from public.stock_balances
  where org_id = p_org_id
    and product_id = p_product_id
    and node_id in (p_from_node_id, p_to_node_id)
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

  -- Write paired double-entry rows (-qty on source, +qty on destination)
  insert into public.stock_ledger (
    org_id, movement_group_id, node_id, counterparty_node_id, product_id,
    delta_base, input_uom_id, input_qty, reason, reference_type, reference_id,
    idempotency_key, created_by, device_id, occurred_at
  )
  values
    (
      p_org_id, v_group_id, p_from_node_id, p_to_node_id, p_product_id,
      -p_qty_base, p_input_uom_id, p_input_qty, p_reason, p_reference_type, p_reference_id,
      p_idempotency_key, p_created_by, p_device_id, p_occurred_at
    ),
    (
      p_org_id, v_group_id, p_to_node_id, p_from_node_id, p_product_id,
      p_qty_base, p_input_uom_id, p_input_qty, p_reason, p_reference_type, p_reference_id,
      p_idempotency_key, p_created_by, p_device_id, p_occurred_at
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

revoke execute on function private.get_system_node_id(uuid, text) from public, anon, authenticated;
revoke execute on function private.resolve_qty_base(uuid, uuid, uuid, bigint, bigint) from public, anon, authenticated;
revoke execute on function private.post_double_entry_movement(uuid, uuid, uuid, uuid, bigint, text, uuid, uuid, bigint, text, uuid, uuid, text, timestamptz, boolean, boolean) from public, anon, authenticated;

-- 1. Bootstrap a new organization with owner membership, system virtual nodes, and Main Warehouse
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

  insert into public.organizations (name, slug)
  values (p_name, p_slug)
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
  values (v_org_id, 'warehouse', 'WH_MAIN', p_main_warehouse_name, false, false)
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

-- 2. Offline batch push RPC with per-event savepoints and O(1) idempotency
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
  v_results jsonb := '[]'::jsonb;
  v_event jsonb;
  v_idem_key uuid;
  v_event_type text;
  v_occurred_at timestamptz;
  v_payload jsonb;
  v_existing record;
  v_line jsonb;
  v_qty_base bigint;
  v_supplier_id uuid;
  v_customer_id uuid;
  v_transit_id uuid;
  v_quarantine_id uuid;
  v_adjustment_id uuid;
  v_transfer record;
  v_transfer_id uuid;
  v_transfer_line record;
  v_has_variance boolean;
  v_received_base bigint;
  v_damaged_base bigint;
  v_shortage_base bigint;
  v_terminal record;
  v_sale_id uuid;
  v_delta_base bigint;
  v_seq bigint;
begin
  if v_user_id is null or not private.is_org_member(p_org_id) then
    raise exception 'FORBIDDEN: caller is not a member of org %', p_org_id;
  end if;

  if jsonb_typeof(p_events) <> 'array' then
    raise exception 'INVALID_PAYLOAD: p_events must be a JSON array';
  end if;

  v_supplier_id := private.get_system_node_id(p_org_id, 'supplier');
  v_customer_id := private.get_system_node_id(p_org_id, 'customer');
  v_transit_id := private.get_system_node_id(p_org_id, 'in_transit');
  v_quarantine_id := private.get_system_node_id(p_org_id, 'quarantine');
  v_adjustment_id := private.get_system_node_id(p_org_id, 'adjustment');

  for v_event in select * from jsonb_array_elements(p_events) loop
    v_idem_key := (v_event ->> 'idempotency_key')::uuid;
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

    -- Savepoint per event so one rejected event never rolls back valid peers in the batch
    begin
      if v_event_type = 'receive_stock' then
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or not private.can_access_node(p_org_id, (v_payload ->> 'target_node_id')::uuid) then
          raise exception 'FORBIDDEN: insufficient permission to receive stock at target node';
        end if;

        for v_line in select * from jsonb_array_elements(v_payload -> 'lines') loop
          v_qty_base := private.resolve_qty_base(
            p_org_id,
            (v_line ->> 'product_id')::uuid,
            nullif(v_line ->> 'input_uom_id', '')::uuid,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint
          );

          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => v_supplier_id,
            p_to_node_id => (v_payload ->> 'target_node_id')::uuid,
            p_product_id => (v_line ->> 'product_id')::uuid,
            p_qty_base => v_qty_base,
            p_reason => 'receive',
            p_idempotency_key => v_idem_key,
            p_input_uom_id => nullif(v_line ->> 'input_uom_id', '')::uuid,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'receive',
            p_reference_id => nullif(v_payload ->> 'reference_id', '')::uuid,
            p_created_by => v_user_id,
            p_device_id => p_device_id,
            p_occurred_at => v_occurred_at
          );
        end loop;

      elsif v_event_type = 'transfer_dispatch' then
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or not private.can_access_node(p_org_id, (v_payload ->> 'from_node_id')::uuid) then
          raise exception 'FORBIDDEN: insufficient permission to dispatch transfer';
        end if;

        v_transfer_id := coalesce(nullif(v_payload ->> 'transfer_id', '')::uuid, gen_random_uuid());

        insert into public.stock_transfers (
          id, org_id, transfer_no, from_node_id, to_node_id, status, notes,
          dispatched_by, dispatched_at
        )
        values (
          v_transfer_id,
          p_org_id,
          coalesce(nullif(v_payload ->> 'transfer_no', ''), 'TRF-' || left(v_transfer_id::text, 8)),
          (v_payload ->> 'from_node_id')::uuid,
          (v_payload ->> 'to_node_id')::uuid,
          'dispatched',
          v_payload ->> 'notes',
          v_user_id,
          v_occurred_at
        )
        on conflict (id) do update
          set status = 'dispatched',
              dispatched_by = v_user_id,
              dispatched_at = v_occurred_at,
              notes = coalesce(excluded.notes, public.stock_transfers.notes)
        where public.stock_transfers.org_id = p_org_id
          and public.stock_transfers.status in ('draft', 'requested');

        if not found then
          raise exception 'INVALID_TRANSFER_STATE: transfer % cannot be dispatched', v_transfer_id;
        end if;

        for v_line in select * from jsonb_array_elements(v_payload -> 'lines') loop
          v_qty_base := private.resolve_qty_base(
            p_org_id,
            (v_line ->> 'product_id')::uuid,
            nullif(v_line ->> 'input_uom_id', '')::uuid,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint
          );

          insert into public.stock_transfer_lines (
            org_id, transfer_id, product_id, input_uom_id, requested_base, dispatched_base
          )
          values (
            p_org_id, v_transfer_id, (v_line ->> 'product_id')::uuid,
            nullif(v_line ->> 'input_uom_id', '')::uuid,
            coalesce(nullif(v_line ->> 'requested_base', '')::bigint, v_qty_base),
            v_qty_base
          )
          on conflict (transfer_id, product_id) do update
            set dispatched_base = excluded.dispatched_base,
                input_uom_id = coalesce(excluded.input_uom_id, public.stock_transfer_lines.input_uom_id);

          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => (v_payload ->> 'from_node_id')::uuid,
            p_to_node_id => v_transit_id,
            p_product_id => (v_line ->> 'product_id')::uuid,
            p_qty_base => v_qty_base,
            p_reason => 'transfer_dispatch',
            p_idempotency_key => v_idem_key,
            p_input_uom_id => nullif(v_line ->> 'input_uom_id', '')::uuid,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'stock_transfer',
            p_reference_id => v_transfer_id,
            p_created_by => v_user_id,
            p_device_id => p_device_id,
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

        v_has_variance := false;

        for v_line in select * from jsonb_array_elements(v_payload -> 'lines') loop
          select * into v_transfer_line
          from public.stock_transfer_lines
          where transfer_id = v_transfer_id
            and org_id = p_org_id
            and product_id = (v_line ->> 'product_id')::uuid
          for update;

          if v_transfer_line is null then
            raise exception 'TRANSFER_LINE_NOT_FOUND: product % not on transfer %',
              v_line ->> 'product_id', v_transfer_id;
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
              p_device_id => p_device_id,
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
              p_device_id => p_device_id,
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
              p_device_id => p_device_id,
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

        update public.stock_transfers
        set status = case when v_has_variance then 'partially_received' else 'received' end,
            received_by = v_user_id,
            received_at = v_occurred_at
        where id = v_transfer_id;

      elsif v_event_type = 'direct_transfer' then
        if not private.can_access_node(p_org_id, (v_payload ->> 'from_node_id')::uuid)
           or not private.can_access_node(p_org_id, (v_payload ->> 'to_node_id')::uuid) then
          raise exception 'FORBIDDEN: insufficient permission for direct transfer';
        end if;

        for v_line in select * from jsonb_array_elements(v_payload -> 'lines') loop
          v_qty_base := private.resolve_qty_base(
            p_org_id,
            (v_line ->> 'product_id')::uuid,
            nullif(v_line ->> 'input_uom_id', '')::uuid,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint
          );

          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => (v_payload ->> 'from_node_id')::uuid,
            p_to_node_id => (v_payload ->> 'to_node_id')::uuid,
            p_product_id => (v_line ->> 'product_id')::uuid,
            p_qty_base => v_qty_base,
            p_reason => 'direct_transfer',
            p_idempotency_key => v_idem_key,
            p_input_uom_id => nullif(v_line ->> 'input_uom_id', '')::uuid,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'direct_transfer',
            p_reference_id => nullif(v_payload ->> 'transfer_id', '')::uuid,
            p_created_by => v_user_id,
            p_device_id => p_device_id,
            p_occurred_at => v_occurred_at,
            p_enforce_non_negative => true
          );
        end loop;

      elsif v_event_type = 'pos_sale' then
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

        v_sale_id := coalesce(nullif(v_payload ->> 'sale_id', '')::uuid, gen_random_uuid());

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
          coalesce((v_payload ->> 'total_minor')::bigint, 0),
          'completed',
          v_idem_key,
          v_user_id,
          p_device_id,
          v_occurred_at
        );

        for v_line in select * from jsonb_array_elements(v_payload -> 'lines') loop
          v_qty_base := private.resolve_qty_base(
            p_org_id,
            (v_line ->> 'product_id')::uuid,
            nullif(v_line ->> 'product_uom_id', '')::uuid,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint
          );

          insert into public.pos_sale_lines (
            org_id, sale_id, product_id, product_uom_id,
            input_qty, qty_base, unit_price_minor, line_total_minor
          )
          values (
            p_org_id,
            v_sale_id,
            (v_line ->> 'product_id')::uuid,
            nullif(v_line ->> 'product_uom_id', '')::uuid,
            coalesce(nullif(v_line ->> 'input_qty', '')::bigint, v_qty_base),
            v_qty_base,
            coalesce((v_line ->> 'unit_price_minor')::bigint, 0),
            coalesce((v_line ->> 'line_total_minor')::bigint, 0)
          );

          -- Offline sales always post to ledger; oversells open a discrepancy alert
          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => v_terminal.stock_node_id,
            p_to_node_id => v_customer_id,
            p_product_id => (v_line ->> 'product_id')::uuid,
            p_qty_base => v_qty_base,
            p_reason => 'pos_sale',
            p_idempotency_key => v_idem_key,
            p_input_uom_id => nullif(v_line ->> 'product_uom_id', '')::uuid,
            p_input_qty => coalesce(nullif(v_line ->> 'input_qty', '')::bigint, v_qty_base),
            p_reference_type => 'pos_sale',
            p_reference_id => v_sale_id,
            p_created_by => v_user_id,
            p_device_id => p_device_id,
            p_occurred_at => v_occurred_at,
            p_enforce_non_negative => false,
            p_record_negative_discrepancy => true
          );
        end loop;

      elsif v_event_type = 'pos_return' then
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

        for v_line in select * from jsonb_array_elements(v_payload -> 'lines') loop
          v_qty_base := private.resolve_qty_base(
            p_org_id,
            (v_line ->> 'product_id')::uuid,
            nullif(v_line ->> 'product_uom_id', '')::uuid,
            nullif(v_line ->> 'input_qty', '')::bigint,
            nullif(v_line ->> 'qty_base', '')::bigint
          );

          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => v_customer_id,
            p_to_node_id => case
              when coalesce((v_line ->> 'is_damaged')::boolean, false) then v_quarantine_id
              else v_terminal.stock_node_id
            end,
            p_product_id => (v_line ->> 'product_id')::uuid,
            p_qty_base => v_qty_base,
            p_reason => 'pos_return',
            p_idempotency_key => v_idem_key,
            p_input_uom_id => nullif(v_line ->> 'product_uom_id', '')::uuid,
            p_input_qty => nullif(v_line ->> 'input_qty', '')::bigint,
            p_reference_type => 'pos_sale',
            p_reference_id => nullif(v_payload ->> 'original_sale_id', '')::uuid,
            p_created_by => v_user_id,
            p_device_id => p_device_id,
            p_occurred_at => v_occurred_at
          );
        end loop;

      elsif v_event_type = 'stock_adjustment' then
        if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager'])
           or not private.can_access_node(p_org_id, (v_payload ->> 'target_node_id')::uuid) then
          raise exception 'FORBIDDEN: insufficient permission for stock adjustment';
        end if;

        v_delta_base := (v_payload ->> 'delta_base')::bigint;
        if v_delta_base is null or v_delta_base = 0 then
          raise exception 'INVALID_DELTA: delta_base must be non-zero';
        end if;

        if v_delta_base > 0 then
          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => v_adjustment_id,
            p_to_node_id => (v_payload ->> 'target_node_id')::uuid,
            p_product_id => (v_payload ->> 'product_id')::uuid,
            p_qty_base => v_delta_base,
            p_reason => coalesce(nullif(v_payload ->> 'reason', ''), 'adjustment'),
            p_idempotency_key => v_idem_key,
            p_reference_type => 'adjustment',
            p_created_by => v_user_id,
            p_device_id => p_device_id,
            p_occurred_at => v_occurred_at
          );
        else
          perform private.post_double_entry_movement(
            p_org_id => p_org_id,
            p_from_node_id => (v_payload ->> 'target_node_id')::uuid,
            p_to_node_id => v_adjustment_id,
            p_product_id => (v_payload ->> 'product_id')::uuid,
            p_qty_base => abs(v_delta_base),
            p_reason => coalesce(nullif(v_payload ->> 'reason', ''), 'adjustment'),
            p_idempotency_key => v_idem_key,
            p_reference_type => 'adjustment',
            p_created_by => v_user_id,
            p_device_id => p_device_id,
            p_occurred_at => v_occurred_at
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
        p_org_id, v_idem_key, p_device_id, v_event_type, 'applied',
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
          'idempotency_key', v_idem_key,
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

-- 3. Monotonic cursor-based delta pull RPC across all syncable tables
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
  if v_user_id is null or not private.is_org_member(p_org_id) then
    raise exception 'FORBIDDEN: caller is not a member of org %', p_org_id;
  end if;

  -- Compute a single sync_seq cutoff across all tables so page boundaries never drop rows
  with all_seqs as (
    select sync_seq from public.stock_nodes where org_id = p_org_id and sync_seq > p_cursor
    union all
    select sync_seq from public.pos_terminals where org_id = p_org_id and sync_seq > p_cursor
    union all
    select sync_seq from public.products where org_id = p_org_id and sync_seq > p_cursor
    union all
    select sync_seq from public.product_uoms where org_id = p_org_id and sync_seq > p_cursor
    union all
    select sync_seq from public.product_barcodes where org_id = p_org_id and sync_seq > p_cursor
    union all
    select sync_seq from public.stock_balances
      where org_id = p_org_id and sync_seq > p_cursor
        and (p_node_id is null or node_id = p_node_id)
    union all
    select sync_seq from public.stock_transfers
      where org_id = p_org_id and sync_seq > p_cursor
        and (p_node_id is null or from_node_id = p_node_id or to_node_id = p_node_id)
    union all
    select tl.sync_seq from public.stock_transfer_lines tl
      join public.stock_transfers t on t.id = tl.transfer_id
      where tl.org_id = p_org_id and tl.sync_seq > p_cursor
        and (p_node_id is null or t.from_node_id = p_node_id or t.to_node_id = p_node_id)
    union all
    select sync_seq from public.stock_discrepancies
      where org_id = p_org_id and sync_seq > p_cursor
        and (p_node_id is null or node_id = p_node_id)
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
      'next_cursor', p_cursor,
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
  where t.org_id = p_org_id and t.sync_seq > p_cursor and t.sync_seq <= v_cutoff;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_terminals
  from public.pos_terminals t
  where t.org_id = p_org_id and t.sync_seq > p_cursor and t.sync_seq <= v_cutoff;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_products
  from public.products t
  where t.org_id = p_org_id and t.sync_seq > p_cursor and t.sync_seq <= v_cutoff;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_uoms
  from public.product_uoms t
  where t.org_id = p_org_id and t.sync_seq > p_cursor and t.sync_seq <= v_cutoff;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_barcodes
  from public.product_barcodes t
  where t.org_id = p_org_id and t.sync_seq > p_cursor and t.sync_seq <= v_cutoff;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_balances
  from public.stock_balances t
  where t.org_id = p_org_id and t.sync_seq > p_cursor and t.sync_seq <= v_cutoff
    and (p_node_id is null or t.node_id = p_node_id);

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_transfers
  from public.stock_transfers t
  where t.org_id = p_org_id and t.sync_seq > p_cursor and t.sync_seq <= v_cutoff
    and (p_node_id is null or t.from_node_id = p_node_id or t.to_node_id = p_node_id);

  select coalesce(jsonb_agg(to_jsonb(tl) order by tl.sync_seq), '[]'::jsonb) into v_transfer_lines
  from public.stock_transfer_lines tl
  join public.stock_transfers t on t.id = tl.transfer_id
  where tl.org_id = p_org_id and tl.sync_seq > p_cursor and tl.sync_seq <= v_cutoff
    and (p_node_id is null or t.from_node_id = p_node_id or t.to_node_id = p_node_id);

  select coalesce(jsonb_agg(to_jsonb(t) order by t.sync_seq), '[]'::jsonb) into v_discrepancies
  from public.stock_discrepancies t
  where t.org_id = p_org_id and t.sync_seq > p_cursor and t.sync_seq <= v_cutoff
    and (p_node_id is null or t.node_id = p_node_id);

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

revoke execute on function public.create_organization_with_defaults(text, text, text) from public, anon;
revoke execute on function public.sync_push_batch(uuid, text, jsonb) from public, anon;
revoke execute on function public.sync_pull_changes(uuid, bigint, uuid, int) from public, anon;
grant execute on function public.create_organization_with_defaults(text, text, text) to authenticated;
grant execute on function public.sync_push_batch(uuid, text, jsonb) to authenticated;
grant execute on function public.sync_pull_changes(uuid, bigint, uuid, int) to authenticated;
