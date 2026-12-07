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

  -- Gene - Dec, 8, 2026: update pass notice to GENEXYNC
  raise notice 'ALL 11 GENEXYNC POSTGRES INTEGRATION ASSERTIONS PASSED!';
  -- raise notice 'ALL 11 GX_SYNC POSTGRES INTEGRATION ASSERTIONS PASSED!';
end;
$$;

rollback;
