// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_outbox_dao.dart';

// ignore_for_file: type=lint
mixin _$SyncOutboxDaoMixin on DatabaseAccessor<AppDatabase> {
  $SyncOutboxTableTable get syncOutboxTable => attachedDatabase.syncOutboxTable;
  $LocalPendingDeltasTableTable get localPendingDeltasTable =>
      attachedDatabase.localPendingDeltasTable;
  $SyncCursorsTableTable get syncCursorsTable =>
      attachedDatabase.syncCursorsTable;
  $StockNodesTableTable get stockNodesTable => attachedDatabase.stockNodesTable;
  $PosTerminalsTableTable get posTerminalsTable =>
      attachedDatabase.posTerminalsTable;
  $ProductsTableTable get productsTable => attachedDatabase.productsTable;
  $ProductUomsTableTable get productUomsTable =>
      attachedDatabase.productUomsTable;
  $ProductBarcodesTableTable get productBarcodesTable =>
      attachedDatabase.productBarcodesTable;
  $StockBalancesTableTable get stockBalancesTable =>
      attachedDatabase.stockBalancesTable;
  $StockTransfersTableTable get stockTransfersTable =>
      attachedDatabase.stockTransfersTable;
  $StockTransferLinesTableTable get stockTransferLinesTable =>
      attachedDatabase.stockTransferLinesTable;
  $StockDiscrepanciesTableTable get stockDiscrepanciesTable =>
      attachedDatabase.stockDiscrepanciesTable;
  $LocalPosSalesTableTable get localPosSalesTable =>
      attachedDatabase.localPosSalesTable;
  $LocalPosSaleLinesTableTable get localPosSaleLinesTable =>
      attachedDatabase.localPosSaleLinesTable;
  SyncOutboxDaoManager get managers => SyncOutboxDaoManager(this);
}

class SyncOutboxDaoManager {
  final _$SyncOutboxDaoMixin _db;
  SyncOutboxDaoManager(this._db);
  $$SyncOutboxTableTableTableManager get syncOutboxTable =>
      $$SyncOutboxTableTableTableManager(
        _db.attachedDatabase,
        _db.syncOutboxTable,
      );
  $$LocalPendingDeltasTableTableTableManager get localPendingDeltasTable =>
      $$LocalPendingDeltasTableTableTableManager(
        _db.attachedDatabase,
        _db.localPendingDeltasTable,
      );
  $$SyncCursorsTableTableTableManager get syncCursorsTable =>
      $$SyncCursorsTableTableTableManager(
        _db.attachedDatabase,
        _db.syncCursorsTable,
      );
  $$StockNodesTableTableTableManager get stockNodesTable =>
      $$StockNodesTableTableTableManager(
        _db.attachedDatabase,
        _db.stockNodesTable,
      );
  $$PosTerminalsTableTableTableManager get posTerminalsTable =>
      $$PosTerminalsTableTableTableManager(
        _db.attachedDatabase,
        _db.posTerminalsTable,
      );
  $$ProductsTableTableTableManager get productsTable =>
      $$ProductsTableTableTableManager(_db.attachedDatabase, _db.productsTable);
  $$ProductUomsTableTableTableManager get productUomsTable =>
      $$ProductUomsTableTableTableManager(
        _db.attachedDatabase,
        _db.productUomsTable,
      );
  $$ProductBarcodesTableTableTableManager get productBarcodesTable =>
      $$ProductBarcodesTableTableTableManager(
        _db.attachedDatabase,
        _db.productBarcodesTable,
      );
  $$StockBalancesTableTableTableManager get stockBalancesTable =>
      $$StockBalancesTableTableTableManager(
        _db.attachedDatabase,
        _db.stockBalancesTable,
      );
  $$StockTransfersTableTableTableManager get stockTransfersTable =>
      $$StockTransfersTableTableTableManager(
        _db.attachedDatabase,
        _db.stockTransfersTable,
      );
  $$StockTransferLinesTableTableTableManager get stockTransferLinesTable =>
      $$StockTransferLinesTableTableTableManager(
        _db.attachedDatabase,
        _db.stockTransferLinesTable,
      );
  $$StockDiscrepanciesTableTableTableManager get stockDiscrepanciesTable =>
      $$StockDiscrepanciesTableTableTableManager(
        _db.attachedDatabase,
        _db.stockDiscrepanciesTable,
      );
  $$LocalPosSalesTableTableTableManager get localPosSalesTable =>
      $$LocalPosSalesTableTableTableManager(
        _db.attachedDatabase,
        _db.localPosSalesTable,
      );
  $$LocalPosSaleLinesTableTableTableManager get localPosSaleLinesTable =>
      $$LocalPosSaleLinesTableTableTableManager(
        _db.attachedDatabase,
        _db.localPosSaleLinesTable,
      );
}
