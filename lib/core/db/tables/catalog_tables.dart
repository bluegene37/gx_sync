import 'package:drift/drift.dart';

@DataClassName('ProductRow')
class ProductsTable extends Table {
  @override
  String get tableName => 'products';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get sku => text()();
  TextColumn get name => text()();
  TextColumn get baseUom => text().withDefault(const Constant('pcs'))();
  IntColumn get costMinor => integer().withDefault(const Constant(0))();
  IntColumn get priceMinor => integer().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ProductUomRow')
class ProductUomsTable extends Table {
  @override
  String get tableName => 'product_uoms';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get productId => text()();
  TextColumn get uomCode => text()();
  TextColumn get name => text()();
  IntColumn get multiplierToBase => integer()();
  IntColumn get sellPriceMinor => integer().nullable()();
  BoolColumn get isDefaultReceive =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get isDefaultSell =>
      boolean().withDefault(const Constant(false))();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ProductBarcodeRow')
class ProductBarcodesTable extends Table {
  @override
  String get tableName => 'product_barcodes';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get productId => text()();
  TextColumn get productUomId => text()();
  TextColumn get barcode => text()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
