// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'catalog_dao.dart';

// ignore_for_file: type=lint
mixin _$CatalogDaoMixin on DatabaseAccessor<AppDatabase> {
  $OrgSettingsTableTable get orgSettingsTable =>
      attachedDatabase.orgSettingsTable;
  $ProductCategoriesTableTable get productCategoriesTable =>
      attachedDatabase.productCategoriesTable;
  $StockNodesTableTable get stockNodesTable => attachedDatabase.stockNodesTable;
  $PosTerminalsTableTable get posTerminalsTable =>
      attachedDatabase.posTerminalsTable;
  $ProductsTableTable get productsTable => attachedDatabase.productsTable;
  $ProductUomsTableTable get productUomsTable =>
      attachedDatabase.productUomsTable;
  $ProductBarcodesTableTable get productBarcodesTable =>
      attachedDatabase.productBarcodesTable;
  CatalogDaoManager get managers => CatalogDaoManager(this);
}

class CatalogDaoManager {
  final _$CatalogDaoMixin _db;
  CatalogDaoManager(this._db);
  $$OrgSettingsTableTableTableManager get orgSettingsTable =>
      $$OrgSettingsTableTableTableManager(
        _db.attachedDatabase,
        _db.orgSettingsTable,
      );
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
}
