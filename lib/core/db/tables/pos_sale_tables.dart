import 'package:drift/drift.dart';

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
}
