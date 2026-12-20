-- Gene - Dec, 8, 2026: rename integration test comments and notice to genexync
-- Integration test suite for genexync Postgres schema, RLS, and inventory/sync RPCs.
-- -- Integration test suite for gx_sync Postgres schema, RLS, and inventory/sync RPCs.
-- Runs cleanly against Supabase Postgres (or local Postgres with auth.uid() stub).

begin;

do $$
declare
  v_user_a uuid := '11111111-1111-4111-8111-111111111111';
  v_user_b uuid := '22222222-2222-4222-8222-222222222222';
  v_org_a jsonb;
  v_org_a_id uuid;
  v_wh_main uuid;
  v_sub_wh uuid;
  v_loc_1 uuid;
  v_dept_retail uuid;
  v_pos2_station uuid;
  v_pos1_id uuid;
  v_pos2_id uuid;
  v_prod_water uuid;
  v_uom_pcs uuid;
  v_uom_case uuid;
  v_transfer_id uuid := 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
  v_res jsonb;
  v_pull jsonb;
  v_pull_2 jsonb;
  v_bal bigint;
  v_zero_sum bigint;
  v_mismatch_count int;
  v_disc_count int;
  v_rls_count int;
  v_failed_direct_write boolean := false;
  v_failed_cross_tenant boolean := false;
  -- Gene - Dec, 20, 2026: extra variables for role, system node, transfer line, and RPC assertions
  v_user_cashier uuid := '33333333-3333-4333-8333-333333333333';
  v_user_loc_mgr uuid := '44444444-4444-4444-8444-444444444444';
  v_supplier_node uuid;
  v_transfer_2 uuid := 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
  v_transfer_req uuid := 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';
  v_line_id_1 uuid := 'dddddddd-dddd-4ddd-8ddd-dddddddddddd';
  v_line_id_2 uuid := 'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee';
  v_disc_id uuid;
  v_saved_note text;
  v_stored_line_id uuid;
  v_new_term jsonb;
  v_ledger_rows jsonb;
  v_sales_rows jsonb;
begin
  -- Act as authenticated User A
  perform set_config('request.jwt.claim.sub', v_user_a::text, true);
  perform set_config('role', 'authenticated', true);

  -- 1. Bootstrap Org A
  v_org_a := public.create_organization_with_defaults('Acme Retail', 'acme-retail', 'Central Warehouse');
  v_org_a_id := (v_org_a ->> 'org_id')::uuid;
  v_wh_main := (v_org_a ->> 'main_warehouse_id')::uuid;
  assert v_org_a_id is not null and v_wh_main is not null, 'Org A bootstrap failed';

  -- Verify 5 system virtual nodes + 1 main warehouse exist
  select count(*) into v_rls_count from public.stock_nodes where org_id = v_org_a_id;
  assert v_rls_count = 6, format('Expected 6 initial stock nodes, got %s', v_rls_count);

  -- 2. Build hierarchy: Main Warehouse -> Sub-Warehouse -> Location -> Dept -> Dedicated POS Station
  insert into public.stock_nodes (org_id, parent_id, node_type, code, name)
  values (v_org_a_id, v_wh_main, 'sub_warehouse', 'SUB_NORTH', 'North Sub-Warehouse')
  returning id into v_sub_wh;

  insert into public.stock_nodes (org_id, parent_id, node_type, code, name)
  values (v_org_a_id, v_sub_wh, 'location', 'LOC_MALL1', 'Mall Branch 1')
  returning id into v_loc_1;

  insert into public.stock_nodes (org_id, parent_id, node_type, code, name)
  values (v_org_a_id, v_loc_1, 'department', 'DEPT_RETAIL', 'Retail Floor')
  returning id into v_dept_retail;

  insert into public.stock_nodes (org_id, parent_id, node_type, code, name)
  values (v_org_a_id, v_dept_retail, 'pos_station', 'POS_KIOSK_STOCK', 'Kiosk Counter Stock')
  returning id into v_pos2_station;

  -- Hybrid POS terminals under 1 department: POS 1 shared pool, POS 2 dedicated station stock
  insert into public.pos_terminals (org_id, location_node_id, stock_node_id, code, name)
  values (v_org_a_id, v_dept_retail, v_dept_retail, 'POS-01', 'Lane 1 (Shared)')
  returning id into v_pos1_id;

  insert into public.pos_terminals (org_id, location_node_id, stock_node_id, code, name)
  values (v_org_a_id, v_dept_retail, v_pos2_station, 'POS-02', 'Kiosk 2 (Dedicated)')
  returning id into v_pos2_id;

  -- 3. Create SKU + UOMs (1 pc, 1 case = 24 pcs) + Barcodes
  insert into public.products (org_id, sku, name, base_uom, cost_minor, price_minor)
  values (v_org_a_id, 'WATER-500', 'Bottled Water 500ml', 'pcs', 80, 150)
  returning id into v_prod_water;

  insert into public.product_uoms (org_id, product_id, uom_code, name, multiplier_to_base, sell_price_minor, is_default_sell)
  values (v_org_a_id, v_prod_water, 'pcs', 'Single Bottle', 1, 150, true)
  returning id into v_uom_pcs;

  insert into public.product_uoms (org_id, product_id, uom_code, name, multiplier_to_base, sell_price_minor, is_default_receive)
  values (v_org_a_id, v_prod_water, 'case24', 'Case of 24', 24, 3200, true)
  returning id into v_uom_case;

  insert into public.product_barcodes (org_id, product_id, product_uom_id, barcode)
  values
    (v_org_a_id, v_prod_water, v_uom_pcs, '480000100001'),
    (v_org_a_id, v_prod_water, v_uom_case, '480000100024');

  -- 4. Direct client insert on stock_ledger must be blocked by RLS
  begin
    insert into public.stock_ledger (
      org_id, movement_group_id, node_id, counterparty_node_id,
      product_id, delta_base, reason, idempotency_key
    )
    values (
      v_org_a_id, gen_random_uuid(), v_wh_main, v_sub_wh,
      v_prod_water, 10, 'adjustment', gen_random_uuid()
    );
  exception when insufficient_privilege then
    v_failed_direct_write := true;
  end;
  assert v_failed_direct_write, 'Direct insert into stock_ledger should be denied by RLS';

  -- 5. Batch push: Receive 10 cases (= 240 pcs) into Main Warehouse + Dispatch 5 cases (= 120 pcs) to Retail Dept
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-wh-1',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000001',
        'event_type', 'receive_stock',
        'payload', jsonb_build_object(
          'target_node_id', v_wh_main,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'input_uom_id', v_uom_case, 'input_qty', 10)
          )
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000002',
        'event_type', 'transfer_dispatch',
        'payload', jsonb_build_object(
          'transfer_id', v_transfer_id,
          'transfer_no', 'TRF-001',
          'from_node_id', v_wh_main,
          'to_node_id', v_dept_retail,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'input_uom_id', v_uom_case, 'input_qty', 5)
          )
        )
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'applied', format('Receive failed: %s', v_res);
  assert (v_res -> 1 ->> 'status') = 'applied', format('Dispatch failed: %s', v_res);

  -- Main warehouse should have 120 pcs left (240 - 120)
  select on_hand_base into v_bal from public.stock_balances where org_id = v_org_a_id and node_id = v_wh_main and product_id = v_prod_water;
  assert v_bal = 120, format('Expected WH balance 120, got %s', v_bal);

  -- 6. Receive transfer at Retail Dept with 110 good, 4 damaged, 6 shortage
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-loc-1',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000003',
        'event_type', 'transfer_receive',
        'payload', jsonb_build_object(
          'transfer_id', v_transfer_id,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'received_base', 110, 'damaged_base', 4)
          )
        )
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'applied', format('Transfer receive failed: %s', v_res);

  select on_hand_base into v_bal from public.stock_balances where org_id = v_org_a_id and node_id = v_dept_retail and product_id = v_prod_water;
  assert v_bal = 110, format('Expected Dept balance 110, got %s', v_bal);

  select count(*) into v_disc_count from public.stock_discrepancies where org_id = v_org_a_id and status = 'open';
  assert v_disc_count = 2, format('Expected 2 open discrepancies (damage + shortage), got %s', v_disc_count);

  -- 7. Direct transfer 20 pcs from Dept -> POS 2 dedicated station, then sell on POS 1 (shared) and oversell on POS 2 (dedicated)
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-pos-1',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000004',
        'event_type', 'direct_transfer',
        'payload', jsonb_build_object(
          'from_node_id', v_dept_retail,
          'to_node_id', v_pos2_station,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'qty_base', 20)
          )
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000005',
        'event_type', 'pos_sale',
        'payload', jsonb_build_object(
          'pos_terminal_id', v_pos1_id,
          'receipt_no', 'R-1001',
          'total_minor', 450,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 3, 'unit_price_minor', 150, 'line_total_minor', 450)
          )
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000006',
        'event_type', 'pos_sale',
        'payload', jsonb_build_object(
          'pos_terminal_id', v_pos2_id,
          'receipt_no', 'R-2001',
          'total_minor', 3750,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 25, 'unit_price_minor', 150, 'line_total_minor', 3750)
          )
        )
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'applied'
     and (v_res -> 1 ->> 'status') = 'applied'
     and (v_res -> 2 ->> 'status') = 'applied', format('POS batch failed: %s', v_res);

  -- Dept should be 110 - 20 (direct transfer) - 3 (POS 1 shared) = 87
  select on_hand_base into v_bal from public.stock_balances where org_id = v_org_a_id and node_id = v_dept_retail and product_id = v_prod_water;
  assert v_bal = 87, format('Expected Dept balance 87, got %s', v_bal);

  -- POS 2 station should be 20 - 25 = -5 (oversell accepted + discrepancy logged)
  select on_hand_base into v_bal from public.stock_balances where org_id = v_org_a_id and node_id = v_pos2_station and product_id = v_prod_water;
  assert v_bal = -5, format('Expected POS 2 station balance -5, got %s', v_bal);

  select count(*) into v_disc_count
  from public.stock_discrepancies
  where org_id = v_org_a_id and discrepancy_type = 'negative_stock' and node_id = v_pos2_station;
  assert v_disc_count = 1, format('Expected 1 negative_stock discrepancy on POS 2, got %s', v_disc_count);

  -- 8. Replay same POS 1 sale -> must return duplicate with zero double deduction
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-pos-1',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000005',
        'event_type', 'pos_sale',
        'payload', jsonb_build_object('pos_terminal_id', v_pos1_id, 'lines', '[]'::jsonb)
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'duplicate', format('Expected duplicate status, got %s', v_res);

  select on_hand_base into v_bal from public.stock_balances where org_id = v_org_a_id and node_id = v_dept_retail and product_id = v_prod_water;
  assert v_bal = 87, format('Balance changed after duplicate replay: %s', v_bal);

  -- 9. Double-entry invariants: org-wide sum = 0, and stock_balances matches SUM(stock_ledger)
  select coalesce(sum(delta_base), 0) into v_zero_sum
  from public.stock_ledger
  where org_id = v_org_a_id and product_id = v_prod_water;
  assert v_zero_sum = 0, format('Double-entry sum violated: expected 0, got %s', v_zero_sum);

  select count(*) into v_mismatch_count
  from public.stock_balances b
  join (
    select org_id, node_id, product_id, sum(delta_base) as ledger_sum
    from public.stock_ledger
    group by org_id, node_id, product_id
  ) l on l.org_id = b.org_id and l.node_id = b.node_id and l.product_id = b.product_id
  where b.org_id = v_org_a_id and b.on_hand_base <> l.ledger_sum;
  assert v_mismatch_count = 0, format('Found %s balance/ledger mismatches', v_mismatch_count);

  -- 10. Monotonic cursor pagination via sync_pull_changes
  v_pull := public.sync_pull_changes(v_org_a_id, 0, null, 5);
  assert (v_pull ->> 'has_more')::boolean = true, 'Expected has_more=true with limit=5';
  assert (v_pull ->> 'next_cursor')::bigint > 0, 'Expected next_cursor > 0';

  v_pull_2 := public.sync_pull_changes(v_org_a_id, (v_pull ->> 'next_cursor')::bigint, null, 500);
  assert (v_pull_2 ->> 'has_more')::boolean = false, 'Expected has_more=false on final page';
  assert (v_pull_2 ->> 'next_cursor')::bigint > (v_pull ->> 'next_cursor')::bigint, 'Expected cursor to advance';

  -- 11. Cross-tenant RLS isolation as User B (not a member of Org A)
  perform set_config('request.jwt.claim.sub', v_user_b::text, true);

  select count(*) into v_rls_count from public.stock_nodes where org_id = v_org_a_id;
  assert v_rls_count = 0, format('Cross-tenant leak: User B saw %s nodes from Org A', v_rls_count);

  begin
    perform public.sync_push_batch(v_org_a_id, 'dev-evil', '[]'::jsonb);
  exception when others then
    v_failed_cross_tenant := true;
  end;
  assert v_failed_cross_tenant, 'User B should not be allowed to push into Org A';

  -- Gene - Dec, 20, 2026: add assertions 12-16 for role checks, system nodes, line_id, notes, and atomic RPCs
  select id into v_supplier_node
  from public.stock_nodes
  where org_id = v_org_a_id and node_type = 'supplier' and is_system = true
  limit 1;

  -- Add cashier and scoped location_manager back as User A
  perform set_config('request.jwt.claim.sub', v_user_a::text, true);
  insert into public.org_members (org_id, user_id, role, scoped_node_id)
  values
    (v_org_a_id, v_user_cashier, 'cashier', v_dept_retail),
    (v_org_a_id, v_user_loc_mgr, 'location_manager', v_loc_1);

  -- 12. System node rejected on direct_transfer and stock_adjustment persists ledger note
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-admin',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000010',
        'event_type', 'direct_transfer',
        'payload', jsonb_build_object(
          'from_node_id', v_supplier_node,
          'to_node_id', v_wh_main,
          'lines', jsonb_build_array(jsonb_build_object('product_id', v_prod_water, 'qty_base', 50))
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000011',
        'event_type', 'stock_adjustment',
        'payload', jsonb_build_object(
          'target_node_id', v_wh_main,
          'product_id', v_prod_water,
          'delta_base', 5,
          'reason', 'adjustment',
          'note', 'Cycle count found 5 extra bottles'
        )
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'rejected', format('System node direct_transfer must fail: %s', v_res);
  assert (v_res -> 1 ->> 'status') = 'applied', format('Adjustment with note failed: %s', v_res);

  select note into v_saved_note
  from public.stock_ledger
  where org_id = v_org_a_id
    and idempotency_key = '10000000-0000-4000-8000-000000000011'
  limit 1;
  assert v_saved_note = 'Cycle count found 5 extra bottles', format('Expected saved note, got %s', v_saved_note);

  -- 13. Client line_id preserved on transfer_dispatch; incomplete or duplicate transfer_receive rejected
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-admin',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000012',
        'event_type', 'transfer_dispatch',
        'payload', jsonb_build_object(
          'transfer_id', v_transfer_2,
          'transfer_no', 'TRF-002',
          'from_node_id', v_wh_main,
          'to_node_id', v_dept_retail,
          'lines', jsonb_build_array(
            jsonb_build_object('line_id', v_line_id_1, 'product_id', v_prod_water, 'qty_base', 10)
          )
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000013',
        'event_type', 'transfer_receive',
        'payload', jsonb_build_object(
          'transfer_id', v_transfer_2,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'received_base', 5, 'damaged_base', 0),
            jsonb_build_object('product_id', v_prod_water, 'received_base', 5, 'damaged_base', 0)
          )
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000014',
        'event_type', 'transfer_receive',
        'payload', jsonb_build_object(
          'transfer_id', v_transfer_2,
          'lines', '[]'::jsonb
        )
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'applied', format('Dispatch with line_id failed: %s', v_res);
  assert (v_res -> 1 ->> 'status') = 'rejected', format('Duplicate receive line must fail: %s', v_res);
  assert (v_res -> 2 ->> 'status') = 'rejected', format('Empty receive lines must fail: %s', v_res);

  select id into v_stored_line_id
  from public.stock_transfer_lines
  where transfer_id = v_transfer_2 and product_id = v_prod_water;
  assert v_stored_line_id = v_line_id_1, format('Expected client line_id %s, got %s', v_line_id_1, v_stored_line_id);

  -- 14. transfer_request -> transfer_cancel lifecycle
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-admin',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000015',
        'event_type', 'transfer_request',
        'payload', jsonb_build_object(
          'transfer_id', v_transfer_req,
          'transfer_no', 'REQ-001',
          'from_node_id', v_wh_main,
          'to_node_id', v_dept_retail,
          'lines', jsonb_build_array(
            jsonb_build_object('line_id', v_line_id_2, 'product_id', v_prod_water, 'qty_base', 6)
          )
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000016',
        'event_type', 'transfer_cancel',
        'payload', jsonb_build_object('transfer_id', v_transfer_req, 'reason', 'No longer needed')
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'applied' and (v_res -> 1 ->> 'status') = 'applied',
    format('Request/cancel failed: %s', v_res);

  -- 15. Cashier denied direct_transfer and receive_stock; pull respects scoped subtree
  perform set_config('request.jwt.claim.sub', v_user_cashier::text, true);
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-cashier',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000017',
        'event_type', 'direct_transfer',
        'payload', jsonb_build_object(
          'from_node_id', v_dept_retail,
          'to_node_id', v_pos2_station,
          'lines', jsonb_build_array(jsonb_build_object('product_id', v_prod_water, 'qty_base', 1))
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000018',
        'event_type', 'receive_stock',
        'payload', jsonb_build_object(
          'target_node_id', v_dept_retail,
          'lines', jsonb_build_array(jsonb_build_object('product_id', v_prod_water, 'qty_base', 1))
        )
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'rejected' and (v_res -> 1 ->> 'status') = 'rejected',
    format('Cashier must be denied direct_transfer and receive_stock: %s', v_res);

  v_pull := public.sync_pull_changes(v_org_a_id, 0, null, 500);
  assert not exists (
    select 1
    from jsonb_array_elements(v_pull -> 'changes' -> 'stock_balances') elem
    where (elem ->> 'node_id')::uuid = v_wh_main
  ), 'Cashier scoped to dept_retail must not receive main warehouse balance';

  -- 16. Scoped location_manager can create dedicated POS and resolve in-scope discrepancy via atomic RPCs
  perform set_config('request.jwt.claim.sub', v_user_loc_mgr::text, true);
  v_new_term := public.create_pos_terminal_atomic(
    v_org_a_id, v_dept_retail, 'POS-03', 'Express Lane', true
  );
  assert (v_new_term ->> 'code') = 'POS-03', format('Dedicated POS RPC failed: %s', v_new_term);

  select id into v_disc_id
  from public.stock_discrepancies
  where org_id = v_org_a_id and node_id = v_pos2_station and status = 'open'
  limit 1;
  assert v_disc_id is not null, 'Expected open discrepancy on pos2_station';
  perform public.resolve_stock_discrepancy(v_org_a_id, v_disc_id, 'Counted and verified');

  v_ledger_rows := public.list_stock_ledger(v_org_a_id, v_dept_retail, null, null, 20);
  assert jsonb_array_length(v_ledger_rows) > 0, 'Expected ledger rows for dept_retail';
  v_sales_rows := public.list_pos_sales(v_org_a_id, null, 20);
  assert jsonb_array_length(v_sales_rows) >= 2, 'Expected at least 2 POS sales';

  raise notice 'ALL 16 GENEXYNC POSTGRES INTEGRATION ASSERTIONS PASSED!';
  -- -- Gene - Dec, 8, 2026: update pass notice to GENEXYNC
  -- raise notice 'ALL 11 GENEXYNC POSTGRES INTEGRATION ASSERTIONS PASSED!';
  -- raise notice 'ALL 11 GX_SYNC POSTGRES INTEGRATION ASSERTIONS PASSED!';
end;
$$;

rollback;
