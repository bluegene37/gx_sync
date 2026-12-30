// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'analytics_dao.dart';

// ignore_for_file: type=lint
mixin _$AnalyticsDaoMixin on DatabaseAccessor<AppDatabase> {
  $StockBalancesTableTable get stockBalancesTable =>
      attachedDatabase.stockBalancesTable;
  $StockValuationsTableTable get stockValuationsTable =>
      attachedDatabase.stockValuationsTable;
  $LocalPendingDeltasTableTable get localPendingDeltasTable =>
      attachedDatabase.localPendingDeltasTable;
  $ProductsTableTable get productsTable => attachedDatabase.productsTable;
  $ProductCategoriesTableTable get productCategoriesTable =>
      attachedDatabase.productCategoriesTable;
  $StockNodesTableTable get stockNodesTable => attachedDatabase.stockNodesTable;
  $LocalPosSalesTableTable get localPosSalesTable =>
      attachedDatabase.localPosSalesTable;
  $LocalPosSaleLinesTableTable get localPosSaleLinesTable =>
      attachedDatabase.localPosSaleLinesTable;
  $StockDiscrepanciesTableTable get stockDiscrepanciesTable =>
      attachedDatabase.stockDiscrepanciesTable;
  AnalyticsDaoManager get managers => AnalyticsDaoManager(this);
}

class AnalyticsDaoManager {
  final _$AnalyticsDaoMixin _db;
  AnalyticsDaoManager(this._db);
  $$StockBalancesTableTableTableManager get stockBalancesTable =>
      $$StockBalancesTableTableTableManager(
        _db.attachedDatabase,
        _db.stockBalancesTable,
      );
  $$StockValuationsTableTableTableManager get stockValuationsTable =>
      $$StockValuationsTableTableTableManager(
        _db.attachedDatabase,
        _db.stockValuationsTable,
      );
  $$LocalPendingDeltasTableTableTableManager get localPendingDeltasTable =>
      $$LocalPendingDeltasTableTableTableManager(
        _db.attachedDatabase,
        _db.localPendingDeltasTable,
      );
  $$ProductsTableTableTableManager get productsTable =>
      $$ProductsTableTableTableManager(_db.attachedDatabase, _db.productsTable);
  $$ProductCategoriesTableTableTableManager get productCategoriesTable =>
      $$ProductCategoriesTableTableTableManager(
        _db.attachedDatabase,
        _db.productCategoriesTable,
      );
  $$StockNodesTableTableTableManager get stockNodesTable =>
      $$StockNodesTableTableTableManager(
        _db.attachedDatabase,
        _db.stockNodesTable,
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
  $$StockDiscrepanciesTableTableTableManager get stockDiscrepanciesTable =>
      $$StockDiscrepanciesTableTableTableManager(
        _db.attachedDatabase,
        _db.stockDiscrepanciesTable,
      );
}
