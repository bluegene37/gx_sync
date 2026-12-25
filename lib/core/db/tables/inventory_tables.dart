import 'package:drift/drift.dart';

@DataClassName('StockBalanceRow')
class StockBalancesTable extends Table {
  @override
  String get tableName => 'stock_balances';

  TextColumn get orgId => text()();
  TextColumn get nodeId => text()();
  TextColumn get productId => text()();
  IntColumn get onHandBase => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {orgId, nodeId, productId};
}

@DataClassName('StockDiscrepancyRow')
class StockDiscrepanciesTable extends Table {
  @override
  String get tableName => 'stock_discrepancies';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get nodeId => text()();
  TextColumn get productId => text()();
  TextColumn get discrepancyType => text()();
  IntColumn get expectedBase => integer()();
  IntColumn get actualBase => integer()();
  IntColumn get varianceBase => integer()();
  TextColumn get referenceType => text().nullable()();
  TextColumn get referenceId => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('open'))();
  TextColumn get resolutionNote => text().nullable()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

// Gene - Dec, 25, 2026: Drift v7 table for moving weighted-average stock valuation snapshots
@DataClassName('StockValuationRow')
class StockValuationsTable extends Table {
  @override
  String get tableName => 'stock_valuations';

  TextColumn get orgId => text()();
  TextColumn get nodeId => text()();
  TextColumn get productId => text()();
  IntColumn get avgUnitCostMinor => integer().withDefault(const Constant(0))();
  IntColumn get totalValueMinor => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {orgId, nodeId, productId};
}
