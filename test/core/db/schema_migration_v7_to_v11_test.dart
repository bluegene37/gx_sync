// Gene - Dec, 30, 2026: Drift incremental v7-to-v11 schema migration verification suite
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/ap_audit_models.dart';
import 'package:genexync/core/models/crm_models.dart';
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/models/serial_kit_models.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test('upgrades v7 SQLite schema cleanly to v11 while preserving v7 rows and enabling v8-v11 tables', () async {
    const orgId = 'org-mig-v7';
    const nodeId = 'node-mig-1';
    const posId = 'pos-mig-1';
    const prodId = 'prod-mig-1';
    const supId = 'sup-mig-1';
    const poId = 'po-mig-1';
    const lotId = 'lot-mig-1';
    const saleId = 'sale-mig-1';
    final nowSec =
        DateTime.utc(2026, 12, 1, 10, 0).millisecondsSinceEpoch ~/ 1000;

    final executor = NativeDatabase.memory(
      setup: (rawDb) {
        // Exact v7 DDL prior to v8, v9, v10, and v11 migrations.
        rawDb.execute('''
            CREATE TABLE app_settings (
              key TEXT NOT NULL PRIMARY KEY,
              value TEXT NOT NULL,
              updated_at INTEGER NOT NULL
            );
            CREATE TABLE org_settings (
              org_id TEXT NOT NULL PRIMARY KEY,
              currency_code TEXT NOT NULL DEFAULT 'USD',
              currency_symbol TEXT NOT NULL DEFAULT '\$',
              default_tax_rate_bps INTEGER NOT NULL DEFAULT 0,
              tax_inclusive INTEGER NOT NULL DEFAULT 0,
              receipt_header TEXT NOT NULL DEFAULT '',
              receipt_footer TEXT NOT NULL DEFAULT 'Thank you for your business.',
              low_stock_default_threshold INTEGER NOT NULL DEFAULT 10,
              sku_prefix TEXT NOT NULL DEFAULT 'SKU',
              updated_at INTEGER,
              sync_seq INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE product_categories (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              code TEXT NOT NULL,
              name TEXT NOT NULL,
              color_hex TEXT NOT NULL DEFAULT '#1D4ED8',
              is_active INTEGER NOT NULL DEFAULT 1,
              sync_seq INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE stock_nodes (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              parent_id TEXT,
              node_type TEXT NOT NULL,
              code TEXT NOT NULL,
              name TEXT NOT NULL,
              is_system INTEGER NOT NULL DEFAULT 0,
              allow_negative_stock INTEGER NOT NULL DEFAULT 0,
              is_active INTEGER NOT NULL DEFAULT 1,
              sync_seq INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE pos_terminals (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              location_node_id TEXT NOT NULL,
              stock_node_id TEXT NOT NULL,
              code TEXT NOT NULL,
              name TEXT NOT NULL,
              is_active INTEGER NOT NULL DEFAULT 1,
              sync_seq INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE products (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              sku TEXT NOT NULL,
              name TEXT NOT NULL,
              base_uom TEXT NOT NULL DEFAULT 'pcs',
              cost_minor INTEGER NOT NULL DEFAULT 0,
              price_minor INTEGER NOT NULL DEFAULT 0,
              is_active INTEGER NOT NULL DEFAULT 1,
              sync_seq INTEGER NOT NULL DEFAULT 0,
              category_id TEXT,
              tax_rate_bps INTEGER,
              track_lots INTEGER NOT NULL DEFAULT 0,
              reorder_point_base INTEGER NOT NULL DEFAULT 0,
              reorder_qty_base INTEGER NOT NULL DEFAULT 0,
              description TEXT NOT NULL DEFAULT ''
            );
            CREATE TABLE product_uoms (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              product_id TEXT NOT NULL,
              uom_code TEXT NOT NULL,
              name TEXT NOT NULL,
              multiplier_to_base INTEGER NOT NULL,
              sell_price_minor INTEGER,
              is_default_receive INTEGER NOT NULL DEFAULT 0,
              is_default_sell INTEGER NOT NULL DEFAULT 0,
              sync_seq INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE product_barcodes (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              product_id TEXT NOT NULL,
              product_uom_id TEXT NOT NULL,
              barcode TEXT NOT NULL,
              sync_seq INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE stock_balances (
              org_id TEXT NOT NULL,
              node_id TEXT NOT NULL,
              product_id TEXT NOT NULL,
              on_hand_base INTEGER NOT NULL DEFAULT 0,
              updated_at INTEGER,
              sync_seq INTEGER NOT NULL DEFAULT 0,
              PRIMARY KEY (org_id, node_id, product_id)
            );
            CREATE TABLE stock_valuations (
              org_id TEXT NOT NULL,
              node_id TEXT NOT NULL,
              product_id TEXT NOT NULL,
              avg_unit_cost_minor INTEGER NOT NULL DEFAULT 0,
              total_value_minor INTEGER NOT NULL DEFAULT 0,
              updated_at INTEGER,
              sync_seq INTEGER NOT NULL DEFAULT 0,
              PRIMARY KEY (org_id, node_id, product_id)
            );
            CREATE TABLE stock_discrepancies (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              node_id TEXT NOT NULL,
              product_id TEXT NOT NULL,
              discrepancy_type TEXT NOT NULL,
              expected_base INTEGER NOT NULL,
              actual_base INTEGER NOT NULL,
              variance_base INTEGER NOT NULL,
              reference_type TEXT,
              reference_id TEXT,
              status TEXT NOT NULL DEFAULT 'open',
              resolution_note TEXT,
              sync_seq INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE stock_transfers (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              transfer_no TEXT NOT NULL,
              from_node_id TEXT NOT NULL,
              to_node_id TEXT NOT NULL,
              status TEXT NOT NULL,
              notes TEXT,
              dispatched_at INTEGER,
              received_at INTEGER,
              sync_seq INTEGER NOT NULL DEFAULT 0,
              pending_outbox_key TEXT
            );
            CREATE TABLE stock_transfer_lines (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              transfer_id TEXT NOT NULL,
              product_id TEXT NOT NULL,
              input_uom_id TEXT,
              requested_base INTEGER NOT NULL DEFAULT 0,
              dispatched_base INTEGER NOT NULL DEFAULT 0,
              received_base INTEGER NOT NULL DEFAULT 0,
              damaged_base INTEGER NOT NULL DEFAULT 0,
              sync_seq INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE local_pos_sales (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              pos_terminal_id TEXT NOT NULL,
              location_node_id TEXT NOT NULL,
              stock_node_id TEXT NOT NULL,
              receipt_no TEXT NOT NULL,
              total_minor INTEGER NOT NULL,
              status TEXT NOT NULL DEFAULT 'completed',
              idempotency_key TEXT NOT NULL,
              sold_at INTEGER NOT NULL,
              shift_id TEXT,
              subtotal_minor INTEGER NOT NULL DEFAULT 0,
              discount_minor INTEGER NOT NULL DEFAULT 0,
              tax_minor INTEGER NOT NULL DEFAULT 0,
              tax_inclusive INTEGER NOT NULL DEFAULT 0,
              tendered_minor INTEGER NOT NULL DEFAULT 0,
              change_minor INTEGER NOT NULL DEFAULT 0,
              customer_name TEXT,
              notes TEXT,
              payments_json TEXT NOT NULL DEFAULT '[]'
            );
            CREATE TABLE local_pos_sale_lines (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              sale_id TEXT NOT NULL,
              product_id TEXT NOT NULL,
              product_uom_id TEXT,
              input_qty INTEGER NOT NULL,
              qty_base INTEGER NOT NULL,
              unit_price_minor INTEGER NOT NULL,
              line_total_minor INTEGER NOT NULL,
              discount_minor INTEGER NOT NULL DEFAULT 0,
              tax_minor INTEGER NOT NULL DEFAULT 0,
              unit_cost_minor INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE local_held_carts (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              pos_terminal_id TEXT NOT NULL,
              label TEXT NOT NULL,
              item_count INTEGER NOT NULL DEFAULT 0,
              total_minor INTEGER NOT NULL DEFAULT 0,
              payload_json TEXT NOT NULL,
              saved_at INTEGER NOT NULL
            );
            CREATE TABLE node_reorder_policies (
              org_id TEXT NOT NULL,
              node_id TEXT NOT NULL,
              product_id TEXT NOT NULL,
              min_stock_base INTEGER NOT NULL DEFAULT 0,
              reorder_qty_base INTEGER NOT NULL DEFAULT 0,
              sync_seq INTEGER NOT NULL DEFAULT 0,
              updated_at INTEGER,
              PRIMARY KEY (org_id, node_id, product_id)
            );
            CREATE TABLE stocktake_sessions (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              node_id TEXT NOT NULL,
              session_no TEXT NOT NULL,
              status TEXT NOT NULL DEFAULT 'committed',
              notes TEXT NOT NULL DEFAULT '',
              started_at INTEGER NOT NULL,
              committed_at INTEGER,
              sync_seq INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE stocktake_lines (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              session_id TEXT NOT NULL,
              product_id TEXT NOT NULL,
              expected_base INTEGER NOT NULL DEFAULT 0,
              counted_base INTEGER NOT NULL DEFAULT 0,
              variance_base INTEGER NOT NULL DEFAULT 0,
              unit_cost_minor INTEGER NOT NULL DEFAULT 0,
              sync_seq INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE suppliers (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              code TEXT NOT NULL,
              name TEXT NOT NULL,
              contact_name TEXT NOT NULL DEFAULT '',
              email TEXT NOT NULL DEFAULT '',
              phone TEXT NOT NULL DEFAULT '',
              address TEXT NOT NULL DEFAULT '',
              lead_time_days INTEGER NOT NULL DEFAULT 3,
              is_active INTEGER NOT NULL DEFAULT 1,
              sync_seq INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE purchase_orders (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              supplier_id TEXT NOT NULL,
              target_node_id TEXT NOT NULL,
              po_no TEXT NOT NULL,
              status TEXT NOT NULL DEFAULT 'draft',
              expected_at INTEGER,
              shipping_cost_minor INTEGER NOT NULL DEFAULT 0,
              other_cost_minor INTEGER NOT NULL DEFAULT 0,
              notes TEXT NOT NULL DEFAULT '',
              created_at INTEGER NOT NULL,
              ordered_at INTEGER,
              received_at INTEGER,
              sync_seq INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE purchase_order_lines (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              po_id TEXT NOT NULL,
              product_id TEXT NOT NULL,
              input_uom_id TEXT,
              ordered_base INTEGER NOT NULL,
              received_base INTEGER NOT NULL DEFAULT 0,
              unit_cost_minor INTEGER NOT NULL DEFAULT 0,
              sync_seq INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE inventory_lots (
              id TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              product_id TEXT NOT NULL,
              lot_code TEXT NOT NULL,
              manufactured_at INTEGER,
              expires_at INTEGER,
              supplier_id TEXT,
              notes TEXT NOT NULL DEFAULT '',
              is_quarantined INTEGER NOT NULL DEFAULT 0,
              created_at INTEGER NOT NULL,
              sync_seq INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE lot_balances (
              org_id TEXT NOT NULL,
              node_id TEXT NOT NULL,
              lot_id TEXT NOT NULL,
              product_id TEXT NOT NULL,
              on_hand_base INTEGER NOT NULL DEFAULT 0,
              updated_at INTEGER,
              sync_seq INTEGER NOT NULL DEFAULT 0,
              PRIMARY KEY (org_id, node_id, lot_id)
            );
            CREATE TABLE sync_outbox (
              idempotency_key TEXT NOT NULL PRIMARY KEY,
              org_id TEXT NOT NULL,
              device_id TEXT NOT NULL,
              event_type TEXT NOT NULL,
              payload_json TEXT NOT NULL,
              status TEXT NOT NULL DEFAULT 'pending',
              retry_count INTEGER NOT NULL DEFAULT 0,
              next_retry_at INTEGER,
              error_message TEXT,
              occurred_at INTEGER NOT NULL,
              created_at INTEGER NOT NULL
            );
            CREATE TABLE local_pending_deltas (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              idempotency_key TEXT NOT NULL,
              org_id TEXT NOT NULL,
              node_id TEXT NOT NULL,
              product_id TEXT NOT NULL,
              delta_base INTEGER NOT NULL
            );
            CREATE TABLE sync_cursors (
              org_id TEXT NOT NULL,
              scope_key TEXT NOT NULL,
              last_sync_seq INTEGER NOT NULL DEFAULT 0,
              updated_at INTEGER NOT NULL,
              PRIMARY KEY (org_id, scope_key)
            );
          ''');

        // Seed real v7 rows across all core and Wave 1 tables.
        rawDb.execute(
          "INSERT INTO org_settings (org_id, currency_code, currency_symbol, default_tax_rate_bps, sku_prefix, sync_seq) "
          "VALUES ('$orgId', 'PHP', '₱', 1200, 'GX', 7);",
        );
        rawDb.execute(
          "INSERT INTO stock_nodes (id, org_id, parent_id, node_type, code, name, is_active, sync_seq) "
          "VALUES ('$nodeId', '$orgId', NULL, 'warehouse', 'WH-V7', 'Legacy v7 Warehouse', 1, 7);",
        );
        rawDb.execute(
          "INSERT INTO pos_terminals (id, org_id, location_node_id, stock_node_id, code, name, is_active, sync_seq) "
          "VALUES ('$posId', '$orgId', '$nodeId', '$nodeId', 'POS-V7', 'Legacy v7 Register', 1, 7);",
        );
        rawDb.execute(
          "INSERT INTO products (id, org_id, sku, name, base_uom, cost_minor, price_minor, track_lots, reorder_point_base, reorder_qty_base, sync_seq) "
          "VALUES ('$prodId', '$orgId', 'SKU-V7', 'Legacy Mineral Water', 'pcs', 50, 150, 1, 10, 48, 7);",
        );
        rawDb.execute(
          "INSERT INTO stock_balances (org_id, node_id, product_id, on_hand_base, updated_at, sync_seq) "
          "VALUES ('$orgId', '$nodeId', '$prodId', 120, $nowSec, 7);",
        );
        rawDb.execute(
          "INSERT INTO stock_valuations (org_id, node_id, product_id, avg_unit_cost_minor, total_value_minor, updated_at, sync_seq) "
          "VALUES ('$orgId', '$nodeId', '$prodId', 50, 6000, $nowSec, 7);",
        );
        rawDb.execute(
          "INSERT INTO local_pos_sales (id, org_id, pos_terminal_id, location_node_id, stock_node_id, receipt_no, total_minor, status, idempotency_key, sold_at, subtotal_minor) "
          "VALUES ('$saleId', '$orgId', '$posId', '$nodeId', '$nodeId', 'RCP-V7-001', 300, 'completed', 'idem-v7-1', $nowSec, 300);",
        );
        rawDb.execute(
          "INSERT INTO local_pos_sale_lines (sale_id, product_id, product_uom_id, input_qty, qty_base, unit_price_minor, line_total_minor, unit_cost_minor) "
          "VALUES ('$saleId', '$prodId', NULL, 2, 2, 150, 300, 50);",
        );
        rawDb.execute(
          "INSERT INTO suppliers (id, org_id, code, name, lead_time_days, is_active, sync_seq) "
          "VALUES ('$supId', '$orgId', 'SUP-V7', 'Legacy Bottlers Inc', 4, 1, 7);",
        );
        rawDb.execute(
          "INSERT INTO purchase_orders (id, org_id, supplier_id, target_node_id, po_no, status, created_at, sync_seq) "
          "VALUES ('$poId', '$orgId', '$supId', '$nodeId', 'PO-V7-001', 'ordered', $nowSec, 7);",
        );
        rawDb.execute(
          "INSERT INTO inventory_lots (id, org_id, product_id, lot_code, supplier_id, created_at, sync_seq) "
          "VALUES ('$lotId', '$orgId', '$prodId', 'LOT-V7-A', '$supId', $nowSec, 7);",
        );

        rawDb.execute('PRAGMA user_version = 7;');
      },
    );

    final db = AppDatabase.forTesting(executor);
    addTearDown(db.close);

    // Force Drift to run onUpgrade(7 -> 11) and check user_version.
    final verRow = await db.customSelect('PRAGMA user_version;').getSingle();
    expect(verRow.read<int>('user_version'), 11);

    // 1. Verify all seeded v7 rows survived uncorrupted with default v8-v11 columns.
    final orgRow = await (db.select(
      db.orgSettingsTable,
    )..where((t) => t.orgId.equals(orgId))).getSingle();
    expect(orgRow.currencyCode, 'PHP');
    expect(orgRow.currencySymbol, '₱');
    expect(orgRow.loyaltyEarnPtsPerMajor, 1);
    expect(orgRow.loyaltyPointValueMinor, 1);

    final prodRow = await (db.select(
      db.productsTable,
    )..where((t) => t.id.equals(prodId))).getSingle();
    expect(prodRow.sku, 'SKU-V7');
    expect(prodRow.name, 'Legacy Mineral Water');
    expect(prodRow.trackSerials, isFalse);
    expect(prodRow.kitMode, 'none');
    expect(prodRow.preferredSupplierId, isNull);

    final nodeRow = await (db.select(
      db.stockNodesTable,
    )..where((t) => t.id.equals(nodeId))).getSingle();
    expect(nodeRow.name, 'Legacy v7 Warehouse');

    final posRow = await (db.select(
      db.posTerminalsTable,
    )..where((t) => t.id.equals(posId))).getSingle();
    expect(posRow.code, 'POS-V7');

    final balRow = await (db.select(
      db.stockBalancesTable,
    )..where((t) => t.productId.equals(prodId))).getSingle();
    expect(balRow.onHandBase, 120);

    final valRow = await (db.select(
      db.stockValuationsTable,
    )..where((t) => t.productId.equals(prodId))).getSingle();
    expect(valRow.totalValueMinor, 6000);

    final saleRow = await (db.select(
      db.localPosSalesTable,
    )..where((t) => t.id.equals(saleId))).getSingle();
    expect(saleRow.receiptNo, 'RCP-V7-001');
    expect(saleRow.voidReason, isNull);
    expect(saleRow.customerId, isNull);
    expect(saleRow.loyaltyPointsEarned, 0);
    expect(saleRow.authorizerUserId, isNull);

    final saleLineRow = await (db.select(
      db.localPosSaleLinesTable,
    )..where((t) => t.saleId.equals(saleId))).getSingle();
    expect(saleLineRow.qtyBase, 2);
    expect(saleLineRow.returnedBase, 0);
    expect(saleLineRow.serialNosJson, '[]');

    final supRow = await (db.select(
      db.suppliersTable,
    )..where((t) => t.id.equals(supId))).getSingle();
    expect(supRow.name, 'Legacy Bottlers Inc');

    final poRow = await (db.select(
      db.purchaseOrdersTable,
    )..where((t) => t.id.equals(poId))).getSingle();
    expect(poRow.poNo, 'PO-V7-001');

    final lotRow = await (db.select(
      db.inventoryLotsTable,
    )..where((t) => t.id.equals(lotId))).getSingle();
    expect(lotRow.lotCode, 'LOT-V7-A');

    // 2. Verify every new v8, v9, v10, and v11 table & added column reads and writes cleanly.
    // v8: pos_shifts & pos_shift_cash_movements
    final shift = PosShift(
      id: 'shift-v8',
      orgId: orgId,
      posTerminalId: posId,
      cashierUserId: 'user-1',
      status: PosShiftStatus.open,
      openingFloatMinor: 5000,
      expectedCashMinor: 5000,
      openedAt: DateTime.utc(2026, 12, 30, 8, 0),
    );
    await db.transferDao.saveLocalShift(shift);
    await db.transferDao.recordLocalCashMovement(
      PosShiftCashMovement(
        id: 'cm-v8',
        orgId: orgId,
        shiftId: shift.id,
        movementType: CashMovementType.paidIn,
        amountMinor: 1000,
        reason: 'Petty float',
        occurredAt: DateTime.utc(2026, 12, 30, 8, 5),
      ),
    );
    expect((await db.transferDao.listLocalShifts(orgId)).single.id, 'shift-v8');
    expect(
      (await db.select(db.posShiftCashMovementsTable).get()).single.amountMinor,
      1000,
    );

    // v9: customers, ledgers, product_tier_prices, promotions
    await db
        .into(db.customersTable)
        .insert(
          CustomersTableCompanion(
            id: const Value('cust-v9'),
            orgId: const Value(orgId),
            code: const Value('C-001'),
            name: const Value('Migrated VIP'),
            tierCode: Value(CustomerTier.vip.wire),
            storeCreditMinor: const Value(2500),
            loyaltyPoints: const Value(40),
          ),
        );
    await db
        .into(db.customerCreditLedgerTable)
        .insert(
          CustomerCreditLedgerTableCompanion(
            id: const Value('cred-v9'),
            orgId: const Value(orgId),
            customerId: const Value('cust-v9'),
            entryType: Value(CreditLedgerEntryType.manualTopup.wire),
            deltaMinor: const Value(2500),
            balanceAfterMinor: const Value(2500),
            occurredAt: Value(DateTime.utc(2026, 12, 30, 9, 0)),
          ),
        );
    await db
        .into(db.customerLoyaltyLedgerTable)
        .insert(
          CustomerLoyaltyLedgerTableCompanion(
            id: const Value('loy-v9'),
            orgId: const Value(orgId),
            customerId: const Value('cust-v9'),
            entryType: Value(LoyaltyLedgerEntryType.saleEarn.wire),
            deltaPoints: const Value(40),
            pointsAfter: const Value(40),
            occurredAt: Value(DateTime.utc(2026, 12, 30, 9, 0)),
          ),
        );
    await db
        .into(db.productTierPricesTable)
        .insert(
          ProductTierPricesTableCompanion(
            orgId: const Value(orgId),
            productId: const Value(prodId),
            productUomId: const Value('uom-pcs'),
            tierCode: Value(CustomerTier.vip.wire),
            priceMinor: const Value(120),
          ),
        );
    await db
        .into(db.promotionsTable)
        .insert(
          PromotionsTableCompanion(
            id: const Value('promo-v9'),
            orgId: const Value(orgId),
            code: const Value('MIG10'),
            name: const Value('Migration 10%'),
            promoType: Value(PromotionType.percentBps.wire),
            valueInt: const Value(1000),
          ),
        );
    expect(
      (await db.crmDao.getAllCustomers(orgId)).single.name,
      'Migrated VIP',
    );
    expect(
      (await db.crmDao.watchCreditLedger(orgId, 'cust-v9').first).length,
      1,
    );
    expect(
      (await db.crmDao.watchLoyaltyLedger(orgId, 'cust-v9').first).length,
      1,
    );
    expect((await db.crmDao.getTierPrices(orgId)).single.priceMinor, 120);
    expect((await db.crmDao.getAllPromotions(orgId)).single.code, 'MIG10');

    // v10: inventory_serials, product_bom_components, org_member_pins, audit_logs & product track_serials / kit_mode
    await db
        .into(db.inventorySerialsTable)
        .insert(
          InventorySerialsTableCompanion(
            id: const Value('ser-v10'),
            orgId: const Value(orgId),
            productId: const Value(prodId),
            serialNo: const Value('SN-MIG-1001'),
            nodeId: const Value(nodeId),
            status: Value(SerialStatus.inStock.wire),
            updatedAt: Value(DateTime.utc(2026, 12, 30, 9, 30)),
          ),
        );
    await db
        .into(db.productBomComponentsTable)
        .insert(
          const ProductBomComponentsTableCompanion(
            orgId: Value(orgId),
            parentProductId: Value(prodId),
            componentProductId: Value('comp-1'),
            qtyBase: Value(2),
          ),
        );
    await db
        .into(db.orgMemberPinsTable)
        .insert(
          OrgMemberPinsTableCompanion(
            orgId: const Value(orgId),
            userId: const Value('user-1'),
            role: const Value('owner'),
            pinSalt: const Value('salt-1'),
            pinHashSha256: const Value('hash-1'),
            updatedAt: Value(DateTime.utc(2026, 12, 30, 9, 30)),
          ),
        );
    await db.serialKitDao.insertLocalAuditLog(
      AuditLogEntry(
        id: 'aud-v10',
        orgId: orgId,
        action: 'migration_check',
        entityType: 'database',
        entityId: 'v11',
        summary: 'Verified v7-to-v11 upgrade',
        occurredAt: DateTime.utc(2026, 12, 30, 9, 35),
      ),
    );
    expect(
      (await db.serialKitDao.lookupSerials(orgId, 'SN-MIG')).single.serialNo,
      'SN-MIG-1001',
    );
    expect((await db.serialKitDao.getBomForParent(orgId, prodId)).length, 1);
    expect((await db.serialKitDao.getOrgMemberPins(orgId)).length, 1);
    expect((await db.serialKitDao.getAuditLogs(orgId)).length, 1);

    // v11: supplier_invoices, supplier_invoice_lines, supplier_payments & products.preferred_supplier_id
    await (db.update(
      db.productsTable,
    )..where((t) => t.id.equals(prodId))).write(
      const ProductsTableCompanion(
        trackSerials: Value(true),
        kitMode: Value('bundle'),
        preferredSupplierId: Value(supId),
      ),
    );
    final updatedProd = await (db.select(
      db.productsTable,
    )..where((t) => t.id.equals(prodId))).getSingle();
    expect(updatedProd.trackSerials, isTrue);
    expect(updatedProd.kitMode, 'bundle');
    expect(updatedProd.preferredSupplierId, supId);

    await db
        .into(db.supplierInvoicesTable)
        .insert(
          SupplierInvoicesTableCompanion(
            id: const Value('inv-v11'),
            orgId: const Value(orgId),
            supplierId: const Value(supId),
            poId: const Value(poId),
            invoiceNo: const Value('BILL-V11-01'),
            status: Value(SupplierInvoiceStatus.open.wire),
            subtotalMinor: const Value(5000),
            taxMinor: const Value(0),
            totalMinor: const Value(5000),
            paidMinor: const Value(0),
            matchVarianceMinor: const Value(0),
            issuedAt: Value(DateTime.utc(2026, 12, 30, 10, 0)),
            createdAt: Value(DateTime.utc(2026, 12, 30, 10, 0)),
          ),
        );
    await db
        .into(db.supplierInvoiceLinesTable)
        .insert(
          const SupplierInvoiceLinesTableCompanion(
            id: Value('invl-v11'),
            orgId: Value(orgId),
            invoiceId: Value('inv-v11'),
            productId: Value(prodId),
            billedQtyBase: Value(100),
            unitCostMinor: Value(50),
            lineTotalMinor: Value(5000),
          ),
        );
    await db
        .into(db.supplierPaymentsTable)
        .insert(
          SupplierPaymentsTableCompanion(
            id: const Value('pay-v11'),
            orgId: const Value(orgId),
            invoiceId: const Value('inv-v11'),
            amountMinor: const Value(5000),
            paidAt: Value(DateTime.utc(2026, 12, 30, 10, 5)),
          ),
        );
    expect(
      (await db.apAuditDao.watchInvoices(orgId).first).single.invoiceNo,
      'BILL-V11-01',
    );
    expect(
      (await db.apAuditDao.watchInvoiceLines(orgId).first).single.billedQtyBase,
      100,
    );
    expect(
      (await db.apAuditDao.watchPayments(orgId).first).single.amountMinor,
      5000,
    );

    // Verify returned_base column on local_pos_sale_lines writes cleanly.
    await (db.update(db.localPosSaleLinesTable)
          ..where((t) => t.saleId.equals(saleId)))
        .write(const LocalPosSaleLinesTableCompanion(returnedBase: Value(1)));
    final updatedLine = await (db.select(
      db.localPosSaleLinesTable,
    )..where((t) => t.saleId.equals(saleId))).getSingle();
    expect(updatedLine.returnedBase, 1);
  });
}
