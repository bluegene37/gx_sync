-- Gene - Dec, 30, 2026: Milestone 7 offline parity for POS shifts, cash movements, receipt sync, partial returns, and receipt voids

-- 1. Extend pos_sales, pos_sale_lines, and stock_ledger constraints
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
      and r.relname = 'pos_sales'
      and c.contype = 'c'
      and pg_get_constraintdef(c.oid) like '%status%'
  loop
    execute format('alter table public.pos_sales drop constraint if exists %I', v_con);
  end loop;
end
$$;

alter table public.pos_sales
  add constraint pos_sales_status_check
    check (status in ('completed', 'refunded', 'partially_refunded', 'voided'));

alter table public.pos_sales
  add column if not exists void_reason text null,
  add column if not exists voided_at timestamptz null,
  add column if not exists voided_by uuid null references auth.users(id) on delete set null;

alter table public.pos_sale_lines
  add column if not exists returned_base bigint not null default 0
    check (returned_base >= 0 and returned_base <= qty_base);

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
        'opening_balance'
      )
    );

-- 2. Re-compile list_pos_sales so void_reason, voided_at, and returned_base appear in RPC output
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
      ), '[]'::jsonb) as lines,
      coalesce((
        select jsonb_agg(to_jsonb(sp) order by sp.created_at, sp.id)
        from public.pos_sale_payments sp
        where sp.sale_id = s.id and sp.org_id = p_org_id
      ), '[]'::jsonb) as payments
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

revoke execute on function public.list_pos_sales(uuid, uuid, int) from public, anon;
grant execute on function public.list_pos_sales(uuid, uuid, int) to authenticated;

-- 3. Helper to dispatch offline POS shift and void events from sync_push_batch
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
  v_shift_id uuid;
  v_terminal_id uuid;
  v_float_minor bigint;
  v_movement_id uuid;
  v_move_type text;
  v_amount_minor bigint;
  v_counted_minor bigint;
  v_sale_id uuid;
  v_reason text;
  v_cash_net bigint := 0;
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
      v_shift_id,
      p_org_id,
      v_terminal_id,
      p_user_id,
      'open',
      v_float_minor,
      v_float_minor,
      p_occurred_at,
      coalesce(trim(p_payload ->> 'notes'), '')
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
      v_movement_id,
      p_org_id,
      v_shift_id,
      v_move_type,
      v_amount_minor,
      coalesce(trim(p_payload ->> 'reason'), ''),
      p_user_id,
      p_occurred_at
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

    if not private.has_org_role(p_org_id, array['owner', 'admin', 'warehouse_manager', 'location_manager']) then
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

    update public.pos_sales
    set
      status = 'voided',
      void_reason = v_reason,
      voided_at = p_occurred_at,
      voided_by = p_user_id
    where id = v_sale_id and org_id = p_org_id;
    return true;
  end if;

  return false;
end;
$$;

revoke execute on function private.dispatch_pos_offline_event(uuid, uuid, text, uuid, text, timestamptz, jsonb, uuid) from public, anon, authenticated;

-- 4. Replace sync_push_batch with shift/void dispatch and line-level partial return tracking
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

        v_event_returned_base := 0;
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
          select coalesce(sum(qty_base), 0), coalesce(sum(returned_base), 0)
          into v_total_sold_base, v_total_returned_base
          from public.pos_sale_lines
          where org_id = p_org_id and sale_id = v_orig_sale_id;

          -- Always update pos_sales so bump_sync_seq fires even on consecutive partial returns
          update public.pos_sales
          set status = case
            when v_total_sold_base > 0 and v_total_returned_base >= v_total_sold_base then 'refunded'
            else 'partially_refunded'
          end
          where id = v_orig_sale_id and org_id = p_org_id;

          if v_refund_method in ('cash', 'original') and v_total_sold_base > 0 and v_event_returned_base > 0 then
            v_refund_minor := ((v_orig_sale.total_minor * v_event_returned_base) + (v_total_sold_base / 2)) / v_total_sold_base;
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

-- 5. Stream pos_shifts, pos_shift_cash_movements, and pos_sales inside sync_pull_changes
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
      'pos_shifts', v_pos_shifts,
      'pos_shift_cash_movements', v_pos_shift_cash_movements,
      'pos_sales', v_pos_sales,
      'tombstones', v_tombstones
    )
  );
end;
$$;

revoke execute on function public.sync_pull_changes(uuid, bigint, uuid, int) from public, anon;
grant execute on function public.sync_pull_changes(uuid, bigint, uuid, int) to authenticated;
