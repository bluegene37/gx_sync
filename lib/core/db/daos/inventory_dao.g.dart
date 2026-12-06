// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inventory_dao.dart';

// ignore_for_file: type=lint
mixin _$InventoryDaoMixin on DatabaseAccessor<AppDatabase> {
  $StockBalancesTableTable get stockBalancesTable =>
      attachedDatabase.stockBalancesTable;
  $StockDiscrepanciesTableTable get stockDiscrepanciesTable =>
      attachedDatabase.stockDiscrepanciesTable;
  $LocalPendingDeltasTableTable get localPendingDeltasTable =>
      attachedDatabase.localPendingDeltasTable;
  InventoryDaoManager get managers => InventoryDaoManager(this);
}

class InventoryDaoManager {
  final _$InventoryDaoMixin _db;
  InventoryDaoManager(this._db);
  $$StockBalancesTableTableTableManager get stockBalancesTable =>
      $$StockBalancesTableTableTableManager(
        _db.attachedDatabase,
        _db.stockBalancesTable,
      );
  $$StockDiscrepanciesTableTableTableManager get stockDiscrepanciesTable =>
      $$StockDiscrepanciesTableTableTableManager(
        _db.attachedDatabase,
        _db.stockDiscrepanciesTable,
      );
  $$LocalPendingDeltasTableTableTableManager get localPendingDeltasTable =>
      $$LocalPendingDeltasTableTableTableManager(
        _db.attachedDatabase,
        _db.localPendingDeltasTable,
      );
}
