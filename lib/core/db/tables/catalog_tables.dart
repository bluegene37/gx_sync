import 'package:drift/drift.dart';

// Gene - Dec, 25, 2026: add ProductCategoriesTable and extend ProductsTable with category, tax, lot tracking, and reorder fields
@DataClassName('ProductCategoryRow')
class ProductCategoriesTable extends Table {
  @override
  String get tableName => 'product_categories';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get colorHex => text().withDefault(const Constant('#1D4ED8'))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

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
  TextColumn get categoryId => text().nullable()();
  IntColumn get taxRateBps => integer().nullable()();
  BoolColumn get trackLots => boolean().withDefault(const Constant(false))();
  // Gene - Dec, 30, 2026: add serial tracking and kit mode columns to ProductsTable
  BoolColumn get trackSerials => boolean().withDefault(const Constant(false))();
  TextColumn get kitMode => text().withDefault(const Constant('none'))();
  // Gene - Dec, 30, 2026: add preferredSupplierId for Milestone 11 auto-replenishment
  TextColumn get preferredSupplierId => text().nullable()();
  IntColumn get reorderPointBase => integer().withDefault(const Constant(0))();
  IntColumn get reorderQtyBase => integer().withDefault(const Constant(0))();
  TextColumn get description => text().withDefault(const Constant(''))();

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
