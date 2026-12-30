import 'package:drift/drift.dart';
// Gene - Dec, 30, 2026: register ApAuditDao and v11 AP tables
import 'package:genexync/core/db/daos/ap_audit_dao.dart';
// Gene - Dec, 30, 2026: register SerialKitDao and v10 tables for serials, kits/BOMs, PINs, and audit logs
import 'package:genexync/core/db/daos/serial_kit_dao.dart';
// Gene - Dec, 30, 2026: register CrmDao and Milestone 8 CRM tables in Drift v9
// Gene - Dec, 30, 2026: register AnalyticsDao for offline dashboard queries
import 'package:genexync/core/db/daos/analytics_dao.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/daos/catalog_dao.dart';
import 'package:genexync/core/db/daos/crm_dao.dart';
import 'package:genexync/core/db/daos/inventory_dao.dart';
// Gene - Dec, 6, 2026: register SettingsDao and AppSettingsTable for device settings
import 'package:genexync/core/db/daos/settings_dao.dart';
import 'package:genexync/core/db/daos/sync_outbox_dao.dart';
import 'package:genexync/core/db/daos/transfer_dao.dart';
// Gene - Dec, 25, 2026: register Milestone 5 warehouse operations tables and DAO
import 'package:genexync/core/db/daos/warehouse_ops_dao.dart';
import 'package:genexync/core/db/database_connection.dart';
import 'package:genexync/core/db/tables/ap_tables.dart';
import 'package:genexync/core/db/tables/catalog_tables.dart';
import 'package:genexync/core/db/tables/crm_tables.dart';
import 'package:genexync/core/db/tables/inventory_tables.dart';
// Gene - Dec, 25, 2026: register OrgSettingsTable for Milestone 2 synced org configuration
import 'package:genexync/core/db/tables/org_settings_tables.dart';
import 'package:genexync/core/db/tables/pos_sale_tables.dart';
import 'package:genexync/core/db/tables/serial_kit_tables.dart';
import 'package:genexync/core/db/tables/settings_tables.dart';
import 'package:genexync/core/db/tables/stock_node_tables.dart';
import 'package:genexync/core/db/tables/sync_tables.dart';
import 'package:genexync/core/db/tables/transfer_tables.dart';
import 'package:genexync/core/db/tables/warehouse_ops_tables.dart';
// import 'package:gx_sync/core/db/daos/catalog_dao.dart';
// import 'package:gx_sync/core/db/daos/inventory_dao.dart';
// import 'package:gx_sync/core/db/daos/settings_dao.dart';
// import 'package:gx_sync/core/db/daos/sync_outbox_dao.dart';
// import 'package:gx_sync/core/db/daos/transfer_dao.dart';
// import 'package:gx_sync/core/db/database_connection.dart';
// import 'package:gx_sync/core/db/tables/catalog_tables.dart';
// import 'package:gx_sync/core/db/tables/inventory_tables.dart';
// import 'package:gx_sync/core/db/tables/pos_sale_tables.dart';
// import 'package:gx_sync/core/db/tables/settings_tables.dart';
// import 'package:gx_sync/core/db/tables/stock_node_tables.dart';
// import 'package:gx_sync/core/db/tables/sync_tables.dart';
// import 'package:gx_sync/core/db/tables/transfer_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    OrgSettingsTable,
    ProductCategoriesTable,
    StockNodesTable,
    PosTerminalsTable,
    ProductsTable,
    ProductUomsTable,
    ProductBarcodesTable,
    StockBalancesTable,
    StockValuationsTable,
    StockDiscrepanciesTable,
    StockTransfersTable,
    StockTransferLinesTable,
    LocalPosSalesTable,
    LocalPosSaleLinesTable,
    LocalHeldCartsTable,
    // Gene - Dec, 30, 2026: register PosShiftsTable and PosShiftCashMovementsTable in Drift v8
    PosShiftsTable,
    PosShiftCashMovementsTable,
    NodeReorderPoliciesTable,
    StocktakeSessionsTable,
    StocktakeLinesTable,
    SuppliersTable,
    PurchaseOrdersTable,
    PurchaseOrderLinesTable,
    InventoryLotsTable,
    LotBalancesTable,
    CustomersTable,
    CustomerCreditLedgerTable,
    CustomerLoyaltyLedgerTable,
    ProductTierPricesTable,
    PromotionsTable,
    InventorySerialsTable,
    ProductBomComponentsTable,
    OrgMemberPinsTable,
    AuditLogsTable,
    SupplierInvoicesTable,
    SupplierInvoiceLinesTable,
    SupplierPaymentsTable,
    SyncOutboxTable,
    LocalPendingDeltasTable,
    SyncCursorsTable,
    // Gene - Dec, 6, 2026: store per-device offline mode flag locally in Drift
    AppSettingsTable,
  ],
  daos: [
    CatalogDao,
    InventoryDao,
    TransferDao,
    WarehouseOpsDao,
    AnalyticsDao,
    CrmDao,
    SerialKitDao,
    ApAuditDao,
    SyncOutboxDao,
    SettingsDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  // Gene - Dec, 8, 2026: rename default Drift DB name and opener to genexync
  AppDatabase({String name = 'genexync'})
    : super(openGenexyncConnection(name: name));
  // AppDatabase({String name = 'gx_sync'})
  //     : super(openGxSyncConnection(name: name));

  AppDatabase.forTesting(super.executor);

  // Gene - Dec, 30, 2026: bump schema to v11 for preferred supplier and 3-way AP tables
  @override
  int get schemaVersion => 11;
  // // Gene - Dec, 30, 2026: bump schema to v10 for serials, BOMs, floor PINs, and audit logs
  // @override
  // int get schemaVersion => 10;
  // // Gene - Dec, 30, 2026: bump schema to v9 for Customer CRM, credit/loyalty ledgers, tier pricing, and promotions
  // @override
  // int get schemaVersion => 9;
  // // Gene - Dec, 30, 2026: bump schema to v8 for offline POS shifts, cash movements, void metadata, and line returnedBase
  // @override
  // int get schemaVersion => 8;
  // // Gene - Dec, 25, 2026: bump schema to v7 for moving weighted-average stock_valuations table
  // @override
  // int get schemaVersion => 7;
  // // Gene - Dec, 25, 2026: bump schema to v6 for reorder policies, stocktakes, suppliers, POs, and lot tracking
  // @override
  // int get schemaVersion => 6;
  // // Gene - Dec, 25, 2026: bump schema to v5 for commercial POS tender/tax/discount columns and local_held_carts
  // @override
  // int get schemaVersion => 5;
  // // Gene - Dec, 25, 2026: bump schema to v4 for org_settings, product_categories, and extended products columns
  // @override
  // int get schemaVersion => 4;
  // // Gene - Dec, 20, 2026: bump schema to v3 for transfer pendingOutboxKey and unique line index
  // @override
  // int get schemaVersion => 3;
  // // Gene - Dec, 6, 2026: bump schema to v2 for app_settings table
  // @override
  // int get schemaVersion => 2;
  // @override
  // int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_barcodes_org_code '
        'ON product_barcodes (org_id, barcode)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_pending_deltas_lookup '
        'ON local_pending_deltas (org_id, node_id, product_id)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_pending_deltas_idem '
        'ON local_pending_deltas (idempotency_key)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_outbox_queue '
        'ON sync_outbox (org_id, status, created_at)',
      );
      // Gene - Dec, 20, 2026: prevent duplicate transfer line rows per product
      await customStatement(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_transfer_lines_trf_prod '
        'ON stock_transfer_lines (transfer_id, product_id)',
      );
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(appSettingsTable);
      }
      if (from < 3) {
        await m.addColumn(
          stockTransfersTable,
          stockTransfersTable.pendingOutboxKey,
        );
        await customStatement(
          'DELETE FROM stock_transfer_lines '
          'WHERE rowid NOT IN ('
          '  SELECT MAX(rowid) FROM stock_transfer_lines '
          '  GROUP BY transfer_id, product_id'
          ')',
        );
        await customStatement(
          'CREATE UNIQUE INDEX IF NOT EXISTS idx_transfer_lines_trf_prod '
          'ON stock_transfer_lines (transfer_id, product_id)',
        );
      }
      if (from < 4) {
        await m.createTable(orgSettingsTable);
        await m.createTable(productCategoriesTable);
        await m.addColumn(productsTable, productsTable.categoryId);
        await m.addColumn(productsTable, productsTable.taxRateBps);
        await m.addColumn(productsTable, productsTable.trackLots);
        await m.addColumn(productsTable, productsTable.reorderPointBase);
        await m.addColumn(productsTable, productsTable.reorderQtyBase);
        await m.addColumn(productsTable, productsTable.description);
      }
      if (from < 5) {
        await m.createTable(localHeldCartsTable);
        await m.addColumn(localPosSalesTable, localPosSalesTable.shiftId);
        await m.addColumn(localPosSalesTable, localPosSalesTable.subtotalMinor);
        await m.addColumn(localPosSalesTable, localPosSalesTable.discountMinor);
        await m.addColumn(localPosSalesTable, localPosSalesTable.taxMinor);
        await m.addColumn(localPosSalesTable, localPosSalesTable.taxInclusive);
        await m.addColumn(localPosSalesTable, localPosSalesTable.tenderedMinor);
        await m.addColumn(localPosSalesTable, localPosSalesTable.changeMinor);
        await m.addColumn(localPosSalesTable, localPosSalesTable.customerName);
        await m.addColumn(localPosSalesTable, localPosSalesTable.notes);
        await m.addColumn(localPosSalesTable, localPosSalesTable.paymentsJson);
        await m.addColumn(
          localPosSaleLinesTable,
          localPosSaleLinesTable.discountMinor,
        );
        await m.addColumn(
          localPosSaleLinesTable,
          localPosSaleLinesTable.taxMinor,
        );
        await m.addColumn(
          localPosSaleLinesTable,
          localPosSaleLinesTable.unitCostMinor,
        );
      }
      if (from < 6) {
        await m.createTable(nodeReorderPoliciesTable);
        await m.createTable(stocktakeSessionsTable);
        await m.createTable(stocktakeLinesTable);
        await m.createTable(suppliersTable);
        await m.createTable(purchaseOrdersTable);
        await m.createTable(purchaseOrderLinesTable);
        await m.createTable(inventoryLotsTable);
        await m.createTable(lotBalancesTable);
      }
      if (from < 7) {
        await m.createTable(stockValuationsTable);
      }
      if (from < 8) {
        await m.createTable(posShiftsTable);
        await m.createTable(posShiftCashMovementsTable);
        await m.addColumn(localPosSalesTable, localPosSalesTable.voidReason);
        await m.addColumn(localPosSalesTable, localPosSalesTable.voidedAt);
        await m.addColumn(
          localPosSaleLinesTable,
          localPosSaleLinesTable.returnedBase,
        );
      }
      if (from < 9) {
        await m.createTable(customersTable);
        await m.createTable(customerCreditLedgerTable);
        await m.createTable(customerLoyaltyLedgerTable);
        await m.createTable(productTierPricesTable);
        await m.createTable(promotionsTable);
        await m.addColumn(
          orgSettingsTable,
          orgSettingsTable.loyaltyEarnPtsPerMajor,
        );
        await m.addColumn(
          orgSettingsTable,
          orgSettingsTable.loyaltyPointValueMinor,
        );
        await m.addColumn(localPosSalesTable, localPosSalesTable.customerId);
        await m.addColumn(localPosSalesTable, localPosSalesTable.promoCode);
        await m.addColumn(
          localPosSalesTable,
          localPosSalesTable.loyaltyPointsEarned,
        );
        await m.addColumn(
          localPosSalesTable,
          localPosSalesTable.loyaltyPointsRedeemed,
        );
      }
      if (from < 10) {
        await m.createTable(inventorySerialsTable);
        await m.createTable(productBomComponentsTable);
        await m.createTable(orgMemberPinsTable);
        await m.createTable(auditLogsTable);
        await m.addColumn(productsTable, productsTable.trackSerials);
        await m.addColumn(productsTable, productsTable.kitMode);
        await m.addColumn(
          localPosSalesTable,
          localPosSalesTable.authorizerUserId,
        );
        await m.addColumn(
          localPosSaleLinesTable,
          localPosSaleLinesTable.serialNosJson,
        );
        await m.addColumn(
          stockTransferLinesTable,
          stockTransferLinesTable.serialNosJson,
        );
      }
      if (from < 11) {
        await m.createTable(supplierInvoicesTable);
        await m.createTable(supplierInvoiceLinesTable);
        await m.createTable(supplierPaymentsTable);
        await m.addColumn(productsTable, productsTable.preferredSupplierId);
      }
    },
  );
}
