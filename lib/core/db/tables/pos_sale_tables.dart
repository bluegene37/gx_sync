import 'package:drift/drift.dart';

// Gene - Dec, 25, 2026: extend local POS tables for commercial tender/tax/discount metadata and offline held carts
@DataClassName('LocalPosSaleRow')
class LocalPosSalesTable extends Table {
  @override
  String get tableName => 'local_pos_sales';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get posTerminalId => text()();
  TextColumn get locationNodeId => text()();
  TextColumn get stockNodeId => text()();
  TextColumn get receiptNo => text()();
  IntColumn get totalMinor => integer()();
  TextColumn get status => text().withDefault(const Constant('completed'))();
  TextColumn get idempotencyKey => text()();
  DateTimeColumn get soldAt => dateTime()();
  TextColumn get shiftId => text().nullable()();
  IntColumn get subtotalMinor => integer().withDefault(const Constant(0))();
  IntColumn get discountMinor => integer().withDefault(const Constant(0))();
  IntColumn get taxMinor => integer().withDefault(const Constant(0))();
  BoolColumn get taxInclusive => boolean().withDefault(const Constant(false))();
  IntColumn get tenderedMinor => integer().withDefault(const Constant(0))();
  IntColumn get changeMinor => integer().withDefault(const Constant(0))();
  TextColumn get customerName => text().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get paymentsJson => text().withDefault(const Constant('[]'))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LocalPosSaleLineRow')
class LocalPosSaleLinesTable extends Table {
  @override
  String get tableName => 'local_pos_sale_lines';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get saleId => text()();
  TextColumn get productId => text()();
  TextColumn get productUomId => text().nullable()();
  IntColumn get inputQty => integer()();
  IntColumn get qtyBase => integer()();
  IntColumn get unitPriceMinor => integer()();
  IntColumn get lineTotalMinor => integer()();
  IntColumn get discountMinor => integer().withDefault(const Constant(0))();
  IntColumn get taxMinor => integer().withDefault(const Constant(0))();
  IntColumn get unitCostMinor => integer().withDefault(const Constant(0))();
}

@DataClassName('LocalHeldCartRow')
class LocalHeldCartsTable extends Table {
  @override
  String get tableName => 'local_held_carts';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get posTerminalId => text()();
  TextColumn get label => text()();
  IntColumn get itemCount => integer().withDefault(const Constant(0))();
  IntColumn get totalMinor => integer().withDefault(const Constant(0))();
  TextColumn get payloadJson => text()();
  DateTimeColumn get savedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
