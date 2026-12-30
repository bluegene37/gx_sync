import 'package:drift/drift.dart';

@DataClassName('StockTransferRow')
class StockTransfersTable extends Table {
  @override
  String get tableName => 'stock_transfers';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get transferNo => text()();
  TextColumn get fromNodeId => text()();
  TextColumn get toNodeId => text()();
  TextColumn get status => text()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get dispatchedAt => dateTime().nullable()();
  DateTimeColumn get receivedAt => dateTime().nullable()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();
  // Gene - Dec, 20, 2026: track local outbox key so rejected offline transfers can roll back
  TextColumn get pendingOutboxKey => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('StockTransferLineRow')
class StockTransferLinesTable extends Table {
  @override
  String get tableName => 'stock_transfer_lines';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get transferId => text()();
  TextColumn get productId => text()();
  TextColumn get inputUomId => text().nullable()();
  IntColumn get requestedBase => integer().withDefault(const Constant(0))();
  IntColumn get dispatchedBase => integer().withDefault(const Constant(0))();
  IntColumn get receivedBase => integer().withDefault(const Constant(0))();
  IntColumn get damagedBase => integer().withDefault(const Constant(0))();
  // Gene - Dec, 30, 2026: store serialized item numbers on transfer lines
  TextColumn get serialNosJson => text().withDefault(const Constant('[]'))();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
