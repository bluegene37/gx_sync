import 'package:drift/drift.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/daos/catalog_dao.dart';
import 'package:genexync/core/db/daos/inventory_dao.dart';
// Gene - Dec, 6, 2026: register SettingsDao and AppSettingsTable for device settings
import 'package:genexync/core/db/daos/settings_dao.dart';
import 'package:genexync/core/db/daos/sync_outbox_dao.dart';
import 'package:genexync/core/db/daos/transfer_dao.dart';
import 'package:genexync/core/db/database_connection.dart';
import 'package:genexync/core/db/tables/catalog_tables.dart';
import 'package:genexync/core/db/tables/inventory_tables.dart';
import 'package:genexync/core/db/tables/pos_sale_tables.dart';
import 'package:genexync/core/db/tables/settings_tables.dart';
import 'package:genexync/core/db/tables/stock_node_tables.dart';
import 'package:genexync/core/db/tables/sync_tables.dart';
import 'package:genexync/core/db/tables/transfer_tables.dart';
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
    StockNodesTable,
    PosTerminalsTable,
    ProductsTable,
    ProductUomsTable,
    ProductBarcodesTable,
    StockBalancesTable,
    StockDiscrepanciesTable,
    StockTransfersTable,
    StockTransferLinesTable,
    LocalPosSalesTable,
    LocalPosSaleLinesTable,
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

  // Gene - Dec, 20, 2026: bump schema to v3 for transfer pendingOutboxKey and unique line index
  @override
  int get schemaVersion => 3;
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
        },
      );
}
