import 'package:drift/drift.dart';

@DataClassName('StockNodeRow')
class StockNodesTable extends Table {
  @override
  String get tableName => 'stock_nodes';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get parentId => text().nullable()();
  TextColumn get nodeType => text()();
  TextColumn get code => text()();
  TextColumn get name => text()();
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
  BoolColumn get allowNegativeStock =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PosTerminalRow')
class PosTerminalsTable extends Table {
  @override
  String get tableName => 'pos_terminals';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get locationNodeId => text()();
  TextColumn get stockNodeId => text()();
  TextColumn get code => text()();
  TextColumn get name => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
