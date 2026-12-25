// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'warehouse_ops_dao.dart';

// ignore_for_file: type=lint
mixin _$WarehouseOpsDaoMixin on DatabaseAccessor<AppDatabase> {
  $NodeReorderPoliciesTableTable get nodeReorderPoliciesTable =>
      attachedDatabase.nodeReorderPoliciesTable;
  $StocktakeSessionsTableTable get stocktakeSessionsTable =>
      attachedDatabase.stocktakeSessionsTable;
  $StocktakeLinesTableTable get stocktakeLinesTable =>
      attachedDatabase.stocktakeLinesTable;
  $SuppliersTableTable get suppliersTable => attachedDatabase.suppliersTable;
  $PurchaseOrdersTableTable get purchaseOrdersTable =>
      attachedDatabase.purchaseOrdersTable;
  $PurchaseOrderLinesTableTable get purchaseOrderLinesTable =>
      attachedDatabase.purchaseOrderLinesTable;
  $InventoryLotsTableTable get inventoryLotsTable =>
      attachedDatabase.inventoryLotsTable;
  $LotBalancesTableTable get lotBalancesTable =>
      attachedDatabase.lotBalancesTable;
  WarehouseOpsDaoManager get managers => WarehouseOpsDaoManager(this);
}

class WarehouseOpsDaoManager {
  final _$WarehouseOpsDaoMixin _db;
  WarehouseOpsDaoManager(this._db);
  $$NodeReorderPoliciesTableTableTableManager get nodeReorderPoliciesTable =>
      $$NodeReorderPoliciesTableTableTableManager(
        _db.attachedDatabase,
        _db.nodeReorderPoliciesTable,
      );
  $$StocktakeSessionsTableTableTableManager get stocktakeSessionsTable =>
      $$StocktakeSessionsTableTableTableManager(
        _db.attachedDatabase,
        _db.stocktakeSessionsTable,
      );
  $$StocktakeLinesTableTableTableManager get stocktakeLinesTable =>
      $$StocktakeLinesTableTableTableManager(
        _db.attachedDatabase,
        _db.stocktakeLinesTable,
      );
  $$SuppliersTableTableTableManager get suppliersTable =>
      $$SuppliersTableTableTableManager(
        _db.attachedDatabase,
        _db.suppliersTable,
      );
  $$PurchaseOrdersTableTableTableManager get purchaseOrdersTable =>
      $$PurchaseOrdersTableTableTableManager(
        _db.attachedDatabase,
        _db.purchaseOrdersTable,
      );
  $$PurchaseOrderLinesTableTableTableManager get purchaseOrderLinesTable =>
      $$PurchaseOrderLinesTableTableTableManager(
        _db.attachedDatabase,
        _db.purchaseOrderLinesTable,
      );
  $$InventoryLotsTableTableTableManager get inventoryLotsTable =>
      $$InventoryLotsTableTableTableManager(
        _db.attachedDatabase,
        _db.inventoryLotsTable,
      );
  $$LotBalancesTableTableTableManager get lotBalancesTable =>
      $$LotBalancesTableTableTableManager(
        _db.attachedDatabase,
        _db.lotBalancesTable,
      );
}
