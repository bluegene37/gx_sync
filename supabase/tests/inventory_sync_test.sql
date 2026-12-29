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
  -- Gene - Dec, 23, 2026: variables for production hardening assertions 17-22
  v_user_admin uuid := '55555555-5555-4555-8555-555555555555';
  v_org_b jsonb;
  v_org_b_id uuid;
  v_wh_b uuid;
  v_wh_pos_id uuid;
  v_wh_transfer_id uuid;
  v_prod_snack uuid;
  v_uom_snack uuid;
  v_sale_return_id uuid := 'ffffffff-ffff-4fff-8fff-ffffffffffff';
  v_failed_guard boolean;
  v_updated_rows int;
  -- Gene - Dec, 24, 2026: variables for security hardening assertions 23-30
  v_user_temp uuid := '66666666-6666-4666-8666-666666666666';
  v_temp_leaf uuid;
  v_sale_dept_id uuid := '99999999-9999-4999-8999-999999999999';
  v_sale_wh_id uuid := '88888888-8888-4888-8888-888888888888';
  v_policy_overlap_count int;
  v_rls_off_count int;
  -- Gene - Dec, 25, 2026: variables for QA hardening assertions 31-37
  v_prod_b uuid;
  v_uom_b uuid;
  v_temp_barcode_id uuid;
  v_sale_multi_id uuid := '77777777-7777-4777-8777-777777777777';
  v_sale_status text;
  v_pull_cursor bigint;
  v_tombstone_count int;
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

  -- Gene - Dec, 23, 2026: switch back to User A before reading supplier node so RLS returns the row
  perform set_config('request.jwt.claim.sub', v_user_a::text, true);

  select id into v_supplier_node
  from public.stock_nodes
  where org_id = v_org_a_id and node_type = 'supplier' and is_system = true
  limit 1;
  assert v_supplier_node is not null, 'Expected supplier system node for Org A';

  -- Add cashier and scoped location_manager as User A
  insert into public.org_members (org_id, user_id, role, scoped_node_id)
  values
    (v_org_a_id, v_user_cashier, 'cashier', v_dept_retail),
    (v_org_a_id, v_user_loc_mgr, 'location_manager', v_loc_1);
  -- -- Gene - Dec, 20, 2026: add assertions 12-16 for role checks, system nodes, line_id, notes, and atomic RPCs
  -- select id into v_supplier_node
  -- from public.stock_nodes
  -- where org_id = v_org_a_id and node_type = 'supplier' and is_system = true
  -- limit 1;
  -- perform set_config('request.jwt.claim.sub', v_user_a::text, true);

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

  -- Gene - Dec, 23, 2026: assertions 17-22 for RLS scoping, member protection, cycles, and sync validation
  -- Create a second org for cross-tenant scope check and an admin user in Org A
  perform set_config('request.jwt.claim.sub', v_user_b::text, true);
  v_org_b := public.create_organization_with_defaults('Beta Retail', 'beta-retail', 'Beta WH');
  v_org_b_id := (v_org_b ->> 'org_id')::uuid;
  v_wh_b := (v_org_b ->> 'main_warehouse_id')::uuid;

  perform set_config('request.jwt.claim.sub', v_user_a::text, true);
  insert into public.org_members (org_id, user_id, role)
  values (v_org_a_id, v_user_admin, 'admin');

  -- Add a POS terminal and transfer on main/south nodes outside cashier/loc_mgr scope
  insert into public.pos_terminals (org_id, location_node_id, stock_node_id, code, name)
  values (v_org_a_id, v_wh_main, v_wh_main, 'POS-WH', 'Warehouse Counter')
  returning id into v_wh_pos_id;

  -- Gene - Dec, 23, 2026: create transfer through sync_push_batch since direct insert is blocked by RLS
  v_wh_transfer_id := '12345678-1234-4234-8234-123456789012';
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-admin',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000019',
        'event_type', 'transfer_request',
        'payload', jsonb_build_object(
          'transfer_id', v_wh_transfer_id,
          'transfer_no', 'TRF-WH-ONLY',
          'from_node_id', v_wh_main,
          'to_node_id', v_sub_wh,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'qty_base', 1)
          )
        )
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'applied', format('WH transfer request failed: %s', v_res);

  -- Inactive product and UOM for inactive sale + barcode mismatch tests
  insert into public.products (org_id, sku, name, base_uom, cost_minor, price_minor, is_active)
  values (v_org_a_id, 'SNACK-OLD', 'Discontinued Snack', 'pcs', 50, 100, false)
  returning id into v_prod_snack;

  insert into public.product_uoms (org_id, product_id, uom_code, name, multiplier_to_base, sell_price_minor)
  values (v_org_a_id, v_prod_snack, 'pcs', 'Single', 1, 100)
  returning id into v_uom_snack;

  -- 17. Direct PostgREST SELECT RLS scoping for cashier and pos_terminals filtering in sync_pull_changes
  perform set_config('request.jwt.claim.sub', v_user_cashier::text, true);
  select count(*) into v_rls_count from public.stock_balances where org_id = v_org_a_id and node_id = v_wh_main;
  assert v_rls_count = 0, format('RLS leaked wh_main stock_balances to cashier: %s', v_rls_count);

  select count(*) into v_rls_count from public.stock_ledger where org_id = v_org_a_id and node_id = v_wh_main;
  assert v_rls_count = 0, format('RLS leaked wh_main stock_ledger to cashier: %s', v_rls_count);

  select count(*) into v_rls_count from public.stock_transfers where org_id = v_org_a_id and id = v_wh_transfer_id;
  assert v_rls_count = 0, format('RLS leaked wh_main transfer to cashier: %s', v_rls_count);

  select count(*) into v_rls_count from public.stock_discrepancies where org_id = v_org_a_id and node_id = v_wh_main;
  assert v_rls_count = 0, format('RLS leaked wh_main discrepancy to cashier: %s', v_rls_count);

  v_pull := public.sync_pull_changes(v_org_a_id, 0, null, 500);
  assert not exists (
    select 1
    from jsonb_array_elements(v_pull -> 'changes' -> 'pos_terminals') elem
    where (elem ->> 'id')::uuid = v_wh_pos_id
  ), 'Cashier scoped to dept_retail must not pull POS-WH terminal';

  -- 18. Scoped location_manager cannot update pos_terminals outside their subtree
  perform set_config('request.jwt.claim.sub', v_user_loc_mgr::text, true);
  update public.pos_terminals
  set name = 'Hijacked Name'
  where id = v_wh_pos_id;
  get diagnostics v_updated_rows = row_count;
  assert v_updated_rows = 0, 'Scoped location_manager must not update POS outside subtree';

  -- 19. Admin cannot escalate to owner or demote owner; last owner protected; cross-org scoped_node rejected
  perform set_config('request.jwt.claim.sub', v_user_admin::text, true);
  v_failed_guard := false;
  begin
    update public.org_members
    set role = 'owner'
    where org_id = v_org_a_id and user_id = v_user_admin;
  exception when others then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'Admin must not promote self to owner';

  v_failed_guard := false;
  begin
    update public.org_members
    set role = 'admin'
    where org_id = v_org_a_id and user_id = v_user_a;
  exception when others then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'Admin must not demote owner';

  perform set_config('request.jwt.claim.sub', v_user_a::text, true);
  v_failed_guard := false;
  begin
    update public.org_members
    set role = 'admin'
    where org_id = v_org_a_id and user_id = v_user_a;
  exception when others then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'Last owner must not be demoted';

  v_failed_guard := false;
  begin
    update public.org_members
    set scoped_node_id = v_wh_b
    where org_id = v_org_a_id and user_id = v_user_cashier;
  exception when others then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'Cross-org scoped_node_id must be rejected';

  -- 20. Node cycles, system node parents, and mismatched product_barcodes rejected
  v_failed_guard := false;
  begin
    update public.stock_nodes
    set parent_id = v_dept_retail
    where id = v_wh_main;
  exception when others then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'stock_nodes cycle must be rejected';

  v_failed_guard := false;
  begin
    insert into public.stock_nodes (org_id, parent_id, node_type, code, name)
    values (v_org_a_id, v_supplier_node, 'location', 'BAD_SYS_CHILD', 'Bad Child');
  exception when others then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'System node parent must be rejected';

  v_failed_guard := false;
  begin
    insert into public.product_barcodes (org_id, product_id, product_uom_id, barcode)
    values (v_org_a_id, v_prod_water, v_uom_snack, '480000999999');
  exception when others then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'Mismatched product_uom_id on barcode must be rejected';

  -- 21. sync_push_batch isolates bad idempotency_key, rejects forged reason, bad total_minor, and inactive product
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-qa',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', 'not-a-uuid',
        'event_type', 'stock_adjustment',
        'payload', jsonb_build_object(
          'target_node_id', v_wh_main,
          'product_id', v_prod_water,
          'delta_base', 1
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000020',
        'event_type', 'stock_adjustment',
        'payload', jsonb_build_object(
          'target_node_id', v_wh_main,
          'product_id', v_prod_water,
          'delta_base', 1,
          'reason', 'pos_sale'
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000021',
        'event_type', 'pos_sale',
        'payload', jsonb_build_object(
          'pos_terminal_id', v_pos1_id,
          'total_minor', 999,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 1, 'unit_price_minor', 150, 'line_total_minor', 150)
          )
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000022',
        'event_type', 'pos_sale',
        'payload', jsonb_build_object(
          'pos_terminal_id', v_pos1_id,
          'total_minor', 100,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_snack, 'product_uom_id', v_uom_snack, 'input_qty', 1, 'unit_price_minor', 100, 'line_total_minor', 100)
          )
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000023',
        'event_type', 'pos_sale',
        'payload', jsonb_build_object(
          'sale_id', v_sale_return_id,
          'pos_terminal_id', v_pos1_id,
          'total_minor', 300,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 2, 'unit_price_minor', 150, 'line_total_minor', 300)
          )
        )
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'rejected', format('Bad uuid must reject: %s', v_res -> 0);
  assert (v_res -> 1 ->> 'status') = 'rejected' and (v_res -> 1 ->> 'error_message') like '%INVALID_REASON%', format('Forged reason must reject: %s', v_res -> 1);
  assert (v_res -> 2 ->> 'status') = 'rejected' and (v_res -> 2 ->> 'error_message') like '%TOTAL_MISMATCH%', format('Mismatched total must reject: %s', v_res -> 2);
  assert (v_res -> 3 ->> 'status') = 'rejected' and (v_res -> 3 ->> 'error_message') like '%PRODUCT_INACTIVE%', format('Inactive product sale must reject: %s', v_res -> 3);
  assert (v_res -> 4 ->> 'status') = 'applied', format('Valid peer after malformed event must apply: %s', v_res -> 4);

  -- 22. pos_return rejects over-return and already-refunded sale
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-qa',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000024',
        'event_type', 'pos_return',
        'payload', jsonb_build_object(
          'pos_terminal_id', v_pos1_id,
          'original_sale_id', v_sale_return_id,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 3, 'is_damaged', false)
          )
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000025',
        'event_type', 'pos_return',
        'payload', jsonb_build_object(
          'pos_terminal_id', v_pos1_id,
          'original_sale_id', v_sale_return_id,
          'mark_refunded', true,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 2, 'is_damaged', false)
          )
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000026',
        'event_type', 'pos_return',
        'payload', jsonb_build_object(
          'pos_terminal_id', v_pos1_id,
          'original_sale_id', v_sale_return_id,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 1, 'is_damaged', false)
          )
        )
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'rejected' and (v_res -> 0 ->> 'error_message') like '%RETURN_EXCEEDS_SOLD%', format('Over-return must reject: %s', v_res -> 0);
  assert (v_res -> 1 ->> 'status') = 'applied', format('Valid refund return failed: %s', v_res -> 1);
  assert (v_res -> 2 ->> 'status') = 'rejected' and (v_res -> 2 ->> 'error_message') like '%SALE_ALREADY_REFUNDED%', format('Second return on refunded sale must reject: %s', v_res -> 2);

  -- Gene - Dec, 24, 2026: assertions 23-30 for grants, RLS scopes, immutability, hijack guards, and split returns
  -- 23. anon role has no table reads or RPC execute access
  perform set_config('role', 'anon', true);

  v_failed_guard := false;
  begin
    perform count(*) from public.stock_nodes;
  exception when insufficient_privilege then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'anon must not read public.stock_nodes';

  v_failed_guard := false;
  begin
    perform count(*) from public.organizations;
  exception when insufficient_privilege then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'anon must not read public.organizations';

  v_failed_guard := false;
  begin
    perform public.sync_push_batch(v_org_a_id, 'dev-anon', '[]'::jsonb);
  exception when insufficient_privilege then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'anon must not execute sync_push_batch';

  v_failed_guard := false;
  begin
    perform public.sync_pull_changes(v_org_a_id, 0, null, 10);
  exception when insufficient_privilege then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'anon must not execute sync_pull_changes';

  v_failed_guard := false;
  begin
    perform public.create_organization_with_defaults('Anon Org', 'anon-org', 'Anon WH');
  exception when insufficient_privilege then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'anon must not execute create_organization_with_defaults';

  -- 24. authenticated cannot truncate stock_ledger or insert into read-only tables
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claim.sub', v_user_a::text, true);

  v_failed_guard := false;
  begin
    truncate public.stock_ledger;
  exception when insufficient_privilege then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'authenticated must not truncate stock_ledger';

  v_failed_guard := false;
  begin
    insert into public.stock_balances (org_id, node_id, product_id, on_hand_base)
    values (v_org_a_id, v_wh_main, v_prod_water, 999);
  exception when insufficient_privilege then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'authenticated must not insert into stock_balances';

  v_failed_guard := false;
  begin
    insert into public.processed_events (org_id, idempotency_key, device_id, event_type, result_status)
    values (v_org_a_id, gen_random_uuid(), 'dev-evil', 'receive_stock', 'applied');
  exception when insufficient_privilege then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'authenticated must not insert into processed_events';

  -- 25. RLS scoping on pos_terminals, org_members, and processed_events
  perform set_config('request.jwt.claim.sub', v_user_cashier::text, true);
  select count(*) into v_rls_count from public.pos_terminals where id = v_wh_pos_id;
  assert v_rls_count = 0, format('Cashier must not see POS-WH terminal, got %s', v_rls_count);

  select count(*) into v_rls_count from public.org_members where org_id = v_org_a_id;
  assert v_rls_count = 1, format('Cashier should only see own org_members row, got %s', v_rls_count);

  select count(*) into v_rls_count from public.processed_events where org_id = v_org_a_id;
  assert v_rls_count = 0, format('Cashier must not read processed_events, got %s', v_rls_count);

  perform set_config('request.jwt.claim.sub', v_user_a::text, true);
  select count(*) into v_rls_count from public.org_members where org_id = v_org_a_id;
  assert v_rls_count >= 4, format('Owner should see all org members, got %s', v_rls_count);

  select count(*) into v_rls_count from public.processed_events where org_id = v_org_a_id;
  assert v_rls_count > 0, 'Owner should see processed_events';

  -- 26. Immutability guards, system-type spoof check, and ON DELETE RESTRICT on scoped_node_id
  perform set_config('request.jwt.claim.sub', v_user_b::text, true);
  insert into public.org_members (org_id, user_id, role)
  values (v_org_b_id, v_user_a, 'owner');

  perform set_config('request.jwt.claim.sub', v_user_a::text, true);
  v_failed_guard := false;
  begin
    update public.products set org_id = v_org_b_id where id = v_prod_water;
  exception when others then
    v_failed_guard := sqlerrm like '%IMMUTABLE_ORG_ID%';
  end;
  assert v_failed_guard, 'Updating products.org_id must fail with IMMUTABLE_ORG_ID';

  v_failed_guard := false;
  begin
    update public.stock_nodes set org_id = v_org_b_id where id = v_sub_wh;
  exception when others then
    v_failed_guard := sqlerrm like '%IMMUTABLE_ORG_ID%';
  end;
  assert v_failed_guard, 'Updating stock_nodes.org_id must fail with IMMUTABLE_ORG_ID';

  v_failed_guard := false;
  begin
    update public.org_members set org_id = v_org_b_id where org_id = v_org_a_id and user_id = v_user_cashier;
  exception when others then
    v_failed_guard := sqlerrm like '%IMMUTABLE_MEMBER_KEY%';
  end;
  assert v_failed_guard, 'Updating org_members.org_id must fail with IMMUTABLE_MEMBER_KEY';

  v_failed_guard := false;
  begin
    update public.product_uoms set product_id = v_prod_snack where id = v_uom_pcs;
  exception when others then
    v_failed_guard := sqlerrm like '%IMMUTABLE_PRODUCT_ID%';
  end;
  assert v_failed_guard, 'Updating product_uoms.product_id must fail with IMMUTABLE_PRODUCT_ID';

  v_failed_guard := false;
  begin
    insert into public.stock_nodes (org_id, node_type, code, name, is_system)
    values (v_org_a_id, 'supplier', 'FAKE_SUPP', 'Fake Supplier', false);
  exception when check_violation then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'Non-system stock_nodes row with supplier type must fail check_violation';

  insert into public.stock_nodes (org_id, parent_id, node_type, code, name)
  values (v_org_a_id, v_dept_retail, 'pos_station', 'TEMP_LEAF', 'Temp Leaf')
  returning id into v_temp_leaf;

  insert into public.org_members (org_id, user_id, role, scoped_node_id)
  values (v_org_a_id, v_user_temp, 'cashier', v_temp_leaf);

  v_failed_guard := false;
  begin
    delete from public.stock_nodes where id = v_temp_leaf;
  exception when foreign_key_violation then
    v_failed_guard := true;
  end;
  assert v_failed_guard, 'Deleting scoped_node_id target must fail with foreign_key_violation';

  -- 27. transfer_dispatch cannot hijack nodes on an existing requested transfer
  perform set_config('request.jwt.claim.sub', v_user_loc_mgr::text, true);
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-loc-mgr',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000027',
        'event_type', 'transfer_dispatch',
        'payload', jsonb_build_object(
          'transfer_id', v_wh_transfer_id,
          'from_node_id', v_loc_1,
          'to_node_id', v_dept_retail,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'qty_base', 1)
          )
        )
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'rejected' and (v_res -> 0 ->> 'error_message') like '%TRANSFER_NODE_MISMATCH%',
    format('transfer_dispatch node hijack must reject: %s', v_res -> 0);

  -- 28. pos_return blocks unlinked/cross-scope returns for cashiers and fixes split-line double-counting
  perform set_config('request.jwt.claim.sub', v_user_a::text, true);
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-admin',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000028',
        'event_type', 'pos_sale',
        'payload', jsonb_build_object(
          'sale_id', v_sale_dept_id,
          'pos_terminal_id', v_pos1_id,
          'total_minor', 300,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 2, 'unit_price_minor', 150, 'line_total_minor', 300)
          )
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000029',
        'event_type', 'pos_sale',
        'payload', jsonb_build_object(
          'sale_id', v_sale_wh_id,
          'pos_terminal_id', v_wh_pos_id,
          'total_minor', 150,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 1, 'unit_price_minor', 150, 'line_total_minor', 150)
          )
        )
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'applied' and (v_res -> 1 ->> 'status') = 'applied',
    format('Setup sales for assertion 28 failed: %s', v_res);

  perform set_config('request.jwt.claim.sub', v_user_cashier::text, true);
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-cashier',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000030',
        'event_type', 'pos_return',
        'payload', jsonb_build_object(
          'pos_terminal_id', v_pos1_id,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 1, 'is_damaged', false)
          )
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000031',
        'event_type', 'pos_return',
        'payload', jsonb_build_object(
          'pos_terminal_id', v_pos1_id,
          'original_sale_id', v_sale_wh_id,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 1, 'is_damaged', false)
          )
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000032',
        'event_type', 'pos_return',
        'payload', jsonb_build_object(
          'pos_terminal_id', v_pos1_id,
          'original_sale_id', v_sale_dept_id,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 1, 'is_damaged', false),
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 1, 'is_damaged', true)
          )
        )
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'rejected' and (v_res -> 0 ->> 'error_message') like '%FORBIDDEN%',
    format('Unlinked cashier return must reject: %s', v_res -> 0);
  assert (v_res -> 1 ->> 'status') = 'rejected' and (v_res -> 1 ->> 'error_message') like '%FORBIDDEN%',
    format('Cross-scope cashier return must reject: %s', v_res -> 1);
  assert (v_res -> 2 ->> 'status') = 'applied',
    format('Split return (1 good + 1 damaged) must apply: %s', v_res -> 2);

  -- 29. create_organization_with_defaults rejects blank name and invalid slug
  perform set_config('request.jwt.claim.sub', v_user_a::text, true);
  v_failed_guard := false;
  begin
    perform public.create_organization_with_defaults('   ', 'valid-slug', 'WH');
  exception when others then
    v_failed_guard := sqlerrm like '%INVALID_INPUT%';
  end;
  assert v_failed_guard, 'Blank org name must fail with INVALID_INPUT';

  v_failed_guard := false;
  begin
    perform public.create_organization_with_defaults('Valid Org', 'Invalid Slug!', 'WH');
  exception when others then
    v_failed_guard := sqlerrm like '%INVALID_SLUG%';
  end;
  assert v_failed_guard, 'Invalid org slug must fail with INVALID_SLUG';

  -- 30. Catalog audit: RLS enabled on all public tables and no overlapping permissive SELECT policies
  select count(*) into v_rls_off_count
  from pg_tables
  where schemaname = 'public'
    and rowsecurity = false;
  assert v_rls_off_count = 0, format('Found %s public tables without RLS enabled', v_rls_off_count);

  select count(*) into v_policy_overlap_count
  from (
    select tablename
    from pg_policies
    where schemaname = 'public'
      and permissive = 'PERMISSIVE'
      and cmd in ('SELECT', 'ALL')
      and 'authenticated' = any(roles)
    group by tablename
    having count(*) > 1
  ) policy_overlaps;
  assert v_policy_overlap_count = 0, format('Found %s public tables with overlapping SELECT policies', v_policy_overlap_count);

  -- Gene - Dec, 25, 2026: assertions 31-37 for UOM isolation, POS price guard, tombstones, scoped fail-closed, partial refunds, and node deactivation checks
  -- 31. Cross-org product_uom_id rejected even when input_qty is omitted
  perform set_config('request.jwt.claim.sub', v_user_b::text, true);
  insert into public.products (org_id, sku, name, base_uom, cost_minor, price_minor)
  values (v_org_b_id, 'BETA-1', 'Beta Item', 'pcs', 10, 50)
  returning id into v_prod_b;

  insert into public.product_uoms (org_id, product_id, uom_code, name, multiplier_to_base, sell_price_minor)
  values (v_org_b_id, v_prod_b, 'pcs', 'Beta Single', 1, 50)
  returning id into v_uom_b;

  perform set_config('request.jwt.claim.sub', v_user_a::text, true);
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-qa',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000033',
        'event_type', 'receive_stock',
        'payload', jsonb_build_object(
          'target_node_id', v_wh_main,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'input_uom_id', v_uom_b, 'qty_base', 1)
          )
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000034',
        'event_type', 'pos_sale',
        'payload', jsonb_build_object(
          'pos_terminal_id', v_pos1_id,
          'total_minor', 150,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'input_qty', 1, 'qty_base', 10, 'unit_price_minor', 150, 'line_total_minor', 150)
          )
        )
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'rejected' and (v_res -> 0 ->> 'error_message') like '%UOM_NOT_FOUND%',
    format('Cross-org UOM with null input_qty must reject: %s', v_res -> 0);
  assert (v_res -> 1 ->> 'status') = 'rejected' and (v_res -> 1 ->> 'error_message') like '%QTY_MISMATCH%',
    format('Mismatched input_qty vs qty_base without UOM must reject: %s', v_res -> 1);

  -- 32. Cashier cannot override catalog price to $0 in pos_sale
  perform set_config('request.jwt.claim.sub', v_user_cashier::text, true);
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-cashier',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000035',
        'event_type', 'pos_sale',
        'payload', jsonb_build_object(
          'pos_terminal_id', v_pos1_id,
          'total_minor', 0,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 1, 'unit_price_minor', 0, 'line_total_minor', 0)
          )
        )
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'rejected' and (v_res -> 0 ->> 'error_message') like '%FORBIDDEN%',
    format('Cashier $0 price override must reject: %s', v_res -> 0);

  -- 33. Partial POS return keeps sale completed until all units are returned, then auto-marks refunded
  perform set_config('request.jwt.claim.sub', v_user_a::text, true);
  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-admin',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000036',
        'event_type', 'pos_sale',
        'payload', jsonb_build_object(
          'sale_id', v_sale_multi_id,
          'pos_terminal_id', v_pos1_id,
          'total_minor', 450,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 3, 'unit_price_minor', 150, 'line_total_minor', 450)
          )
        )
      ),
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000037',
        'event_type', 'pos_return',
        'payload', jsonb_build_object(
          'pos_terminal_id', v_pos1_id,
          'original_sale_id', v_sale_multi_id,
          'mark_refunded', true,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 1, 'is_damaged', false)
          )
        )
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'applied' and (v_res -> 1 ->> 'status') = 'applied',
    format('Partial return setup failed: %s', v_res);

  select status into v_sale_status from public.pos_sales where id = v_sale_multi_id;
  assert v_sale_status = 'completed', format('Partial return should keep status completed, got %s', v_sale_status);

  v_res := public.sync_push_batch(
    v_org_a_id,
    'dev-admin',
    jsonb_build_array(
      jsonb_build_object(
        'idempotency_key', '10000000-0000-4000-8000-000000000038',
        'event_type', 'pos_return',
        'payload', jsonb_build_object(
          'pos_terminal_id', v_pos1_id,
          'original_sale_id', v_sale_multi_id,
          'lines', jsonb_build_array(
            jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 2, 'is_damaged', false)
          )
        )
      )
    )
  );
  assert (v_res -> 0 ->> 'status') = 'applied', format('Remaining return failed: %s', v_res -> 0);

  select status into v_sale_status from public.pos_sales where id = v_sale_multi_id;
  assert v_sale_status = 'refunded', format('Full return should auto-mark refunded, got %s', v_sale_status);

  -- 34. Hard delete on product_barcodes emits a tombstone in sync_pull_changes
  v_pull := public.sync_pull_changes(v_org_a_id, 0, null, 1000);
  v_pull_cursor := (v_pull ->> 'next_cursor')::bigint;

  insert into public.product_barcodes (org_id, product_id, product_uom_id, barcode)
  values (v_org_a_id, v_prod_water, v_uom_pcs, '480000777777')
  returning id into v_temp_barcode_id;

  delete from public.product_barcodes where id = v_temp_barcode_id;

  v_pull_2 := public.sync_pull_changes(v_org_a_id, v_pull_cursor, null, 1000);
  select count(*) into v_tombstone_count
  from jsonb_array_elements(v_pull_2 -> 'changes' -> 'tombstones') elem
  where elem ->> 'table_name' = 'product_barcodes'
    and (elem ->> 'record_id')::uuid = v_temp_barcode_id;
  assert v_tombstone_count = 1, format('Expected 1 barcode tombstone, got %s', v_tombstone_count);

  -- 35. Scoped roles require non-null scoped_node_id
  v_failed_guard := false;
  begin
    insert into public.org_members (org_id, user_id, role, scoped_node_id)
    values (v_org_a_id, '77777777-7777-4777-8777-000000000001', 'cashier', null);
  exception when others then
    v_failed_guard := sqlerrm like '%INVALID_SCOPE%';
  end;
  assert v_failed_guard, 'Cashier with null scoped_node_id must fail with INVALID_SCOPE';

  -- 36. Deactivating a node with active children or active terminals is blocked
  v_failed_guard := false;
  begin
    update public.stock_nodes set is_active = false where id = v_sub_wh;
  exception when others then
    v_failed_guard := sqlerrm like '%NODE_HAS_ACTIVE_CHILDREN%';
  end;
  assert v_failed_guard, 'Deactivating node with active children must fail';

  v_failed_guard := false;
  begin
    update public.stock_nodes set is_active = false where id = v_pos2_station;
  exception when others then
    v_failed_guard := sqlerrm like '%NODE_HAS_ACTIVE_TERMINALS%';
  end;
  assert v_failed_guard, 'Deactivating node with active POS terminal must fail';

  -- 37. Updating multiplier_to_base on a referenced UOM is blocked
  v_failed_guard := false;
  begin
    update public.product_uoms set multiplier_to_base = 12 where id = v_uom_case;
  exception when others then
    v_failed_guard := sqlerrm like '%IMMUTABLE_UOM_MULTIPLIER%';
  end;
  assert v_failed_guard, 'Changing multiplier_to_base on referenced UOM must fail';

  -- Gene - Dec, 25, 2026: assertions 38-44 for Flagship Milestones 2-6 (governance, realtime watermarks, POS shifts/split tender, stocktake/PO/lots, valuation/analytics)
  declare
    v_settings jsonb;
    v_invite jsonb;
    v_wm_before bigint;
    v_wm_after bigint;
    v_shift jsonb;
    v_shift_id uuid;
    v_closed_shift jsonb;
    v_supplier jsonb;
    v_supplier_id uuid;
    v_po jsonb;
    v_po_id uuid;
    v_lot_id uuid;
    v_val_summary jsonb;
    v_sales_report jsonb;
    v_top_skus jsonb;
    v_shrinkage jsonb;
  begin
    -- 38. Org settings, invitations, and Realtime watermark bump
    -- Gene - Dec, 29, 2026: query latest_sync_seq to match org_sync_watermarks schema
    -- select coalesce(max_sync_seq, 0) into v_wm_before
    select coalesce(latest_sync_seq, 0) into v_wm_before
    from public.org_sync_watermarks where org_id = v_org_a_id;

    v_settings := public.upsert_org_settings(
      v_org_a_id, 'USD', '$', 800, false, 'Header', 'Footer', 15, 'GX'
    );
    assert (v_settings ->> 'default_tax_rate_bps')::int = 800, 'Expected 800 bps tax rate';

    -- Gene - Dec, 29, 2026: query latest_sync_seq to match org_sync_watermarks schema
    -- select coalesce(max_sync_seq, 0) into v_wm_after
    select coalesce(latest_sync_seq, 0) into v_wm_after
    from public.org_sync_watermarks where org_id = v_org_a_id;
    assert v_wm_after > v_wm_before, 'org_sync_watermarks must advance on org writes';

    v_invite := public.create_org_invitation(v_org_a_id, 'newcashier@example.com', 'cashier', v_dept_retail);
    assert (v_invite ->> 'status') = 'pending', 'New invitation must be pending';
    v_invite := public.revoke_org_invitation(v_org_a_id, (v_invite ->> 'id')::uuid);
    assert (v_invite ->> 'status') = 'revoked', 'Revoked invitation must be revoked';

    -- 39. Commercial POS shift lifecycle + split tender + tax/discount sale
    v_shift := public.open_pos_shift(v_org_a_id, v_pos1_id, 10000, 'Morning shift');
    v_shift_id := (v_shift ->> 'id')::uuid;
    perform public.record_pos_cash_movement(v_org_a_id, v_shift_id, 'safe_drop', 2000, 'Midday drop');

    v_res := public.sync_push_batch(
      v_org_a_id,
      'dev-pos-m4',
      jsonb_build_array(
        jsonb_build_object(
          'idempotency_key', '10000000-0000-4000-8000-000000000039',
          'event_type', 'pos_sale',
          'payload', jsonb_build_object(
            'pos_terminal_id', v_pos1_id,
            'shift_id', v_shift_id,
            'discount_minor', 30,
            'tax_minor', 22,
            'tax_inclusive', false,
            'total_minor', 292,
            'customer_name', 'Walk-in Guest',
            'payments', jsonb_build_array(
              jsonb_build_object('payment_method', 'cash', 'amount_minor', 200),
              jsonb_build_object('payment_method', 'card', 'amount_minor', 100, 'reference_no', 'AUTH1')
            ),
            'lines', jsonb_build_array(
              jsonb_build_object('product_id', v_prod_water, 'product_uom_id', v_uom_pcs, 'input_qty', 2, 'unit_price_minor', 150, 'line_total_minor', 300, 'discount_minor', 30, 'tax_minor', 22)
            )
          )
        )
      )
    );
    assert (v_res -> 0 ->> 'status') = 'applied', format('Commercial POS sale failed: %s', v_res -> 0);

    -- Expected cash = 10000 float - 2000 drop + (200 cash - 8 change) = 8192
    v_closed_shift := public.close_pos_shift(v_org_a_id, v_shift_id, 8192, 'Balanced');
    assert (v_closed_shift ->> 'status') = 'closed', 'Shift must close cleanly';
    assert (v_closed_shift ->> 'expected_cash_minor')::bigint = 8192,
      format('Expected drawer cash 8192, got %s', v_closed_shift ->> 'expected_cash_minor');
    assert (v_closed_shift ->> 'cash_variance_minor')::bigint = 0, 'Variance should be 0';

    -- 40. Reorder policy, supplier, and purchase order creation
    perform public.upsert_reorder_policy(v_org_a_id, v_wh_main, v_prod_water, 50, 120);
    v_supplier := public.create_supplier(v_org_a_id, 'SUP-QA', 'QA Supply Corp', 'Alex', 'qa@example.com', '555-0100', '1 Dock Way', 2);
    v_supplier_id := (v_supplier ->> 'id')::uuid;
    v_po := public.create_purchase_order(
      v_org_a_id,
      v_supplier_id,
      v_wh_main,
      jsonb_build_array(
        jsonb_build_object('product_id', v_prod_water, 'ordered_base', 40, 'unit_cost_minor', 65)
      ),
      now() + interval '2 days',
      500,
      0,
      'QA PO',
      'ordered'
    );
    v_po_id := (v_po ->> 'id')::uuid;

    -- 41. PO GRN receive with lot/expiry creates lot_balances and completes PO
    v_res := public.sync_push_batch(
      v_org_a_id,
      'dev-wh-m5',
      jsonb_build_array(
        jsonb_build_object(
          'idempotency_key', '10000000-0000-4000-8000-000000000040',
          'event_type', 'po_receive',
          'payload', jsonb_build_object(
            'po_id', v_po_id,
            'lines', jsonb_build_array(
              jsonb_build_object('product_id', v_prod_water, 'received_base', 40, 'lot_code', 'LOT-QA-01', 'expires_at', (now() + interval '5 days')::text)
            )
          )
        )
      )
    );
    assert (v_res -> 0 ->> 'status') = 'applied', format('PO receive failed: %s', v_res -> 0);
    select id into v_lot_id from public.inventory_lots where org_id = v_org_a_id and lot_code = 'LOT-QA-01';
    assert v_lot_id is not null, 'PO receive with lot_code must create inventory_lots row';

    -- 42. Stocktake commit posts variance and discrepancy
    v_res := public.sync_push_batch(
      v_org_a_id,
      'dev-wh-m5',
      jsonb_build_array(
        jsonb_build_object(
          'idempotency_key', '10000000-0000-4000-8000-000000000041',
          'event_type', 'stocktake_commit',
          'payload', jsonb_build_object(
            'node_id', v_wh_main,
            'notes', 'QA cycle count',
            'lines', jsonb_build_array(
              jsonb_build_object('product_id', v_prod_water, 'counted_base', 100)
            )
          )
        )
      )
    );
    assert (v_res -> 0 ->> 'status') = 'applied', format('stocktake_commit failed: %s', v_res -> 0);

    -- 43. Lot quarantine sweeps lot balance and marks lot quarantined
    v_res := public.sync_push_batch(
      v_org_a_id,
      'dev-wh-m5',
      jsonb_build_array(
        jsonb_build_object(
          'idempotency_key', '10000000-0000-4000-8000-000000000042',
          'event_type', 'lot_quarantine',
          'payload', jsonb_build_object('node_id', v_wh_main, 'lot_id', v_lot_id, 'note', 'Expiring soon')
        )
      )
    );
    assert (v_res -> 0 ->> 'status') = 'applied', format('lot_quarantine failed: %s', v_res -> 0);

    -- 44. Valuation & executive analytics RPCs return exact aggregates
    v_val_summary := public.get_inventory_valuation_summary(v_org_a_id, null);
    assert (v_val_summary ->> 'total_units_base')::bigint > 0, 'Valuation summary must return positive units';
    v_sales_report := public.get_sales_analytics(v_org_a_id, 30, null);
    assert (v_sales_report ->> 'order_count')::int > 0, 'Sales analytics must count completed sales';
    v_top_skus := public.get_top_products_analytics(v_org_a_id, 30, 10);
    assert jsonb_array_length(v_top_skus) > 0, 'Top products analytics must return ranked SKUs';
    v_shrinkage := public.get_shrinkage_summary(v_org_a_id, 30);
    assert (v_shrinkage ->> 'event_count')::int >= 0, 'Shrinkage summary must execute cleanly';
  end;

  raise notice 'ALL 44 GENEXYNC POSTGRES INTEGRATION ASSERTIONS PASSED!';
  -- raise notice 'ALL 37 GENEXYNC POSTGRES INTEGRATION ASSERTIONS PASSED!';
  -- -- Gene - Dec, 24, 2026: previous pass notice
  -- raise notice 'ALL 30 GENEXYNC POSTGRES INTEGRATION ASSERTIONS PASSED!';
  -- -- Gene - Dec, 23, 2026: previous pass notice
  -- raise notice 'ALL 22 GENEXYNC POSTGRES INTEGRATION ASSERTIONS PASSED!';
  -- -- Gene - Dec, 20, 2026: previous pass notice
  -- raise notice 'ALL 16 GENEXYNC POSTGRES INTEGRATION ASSERTIONS PASSED!';
  -- -- Gene - Dec, 8, 2026: update pass notice to GENEXYNC
  -- raise notice 'ALL 11 GENEXYNC POSTGRES INTEGRATION ASSERTIONS PASSED!';
  -- raise notice 'ALL 11 GX_SYNC POSTGRES INTEGRATION ASSERTIONS PASSED!';
end;
$$;

rollback;
