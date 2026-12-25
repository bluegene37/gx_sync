// Gene - Dec, 25, 2026: Drift tables for Milestone 5 warehouse operations (reorder policies, stocktakes, suppliers, POs, lots)
import 'package:drift/drift.dart';

class NodeReorderPoliciesTable extends Table {
  @override
  String get tableName => 'node_reorder_policies';

  TextColumn get orgId => text()();
  TextColumn get nodeId => text()();
  TextColumn get productId => text()();
  IntColumn get minStockBase => integer().withDefault(const Constant(0))();
  IntColumn get reorderQtyBase => integer().withDefault(const Constant(0))();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {orgId, nodeId, productId};
}

class StocktakeSessionsTable extends Table {
  @override
  String get tableName => 'stocktake_sessions';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get nodeId => text()();
  TextColumn get sessionNo => text()();
  TextColumn get status => text().withDefault(const Constant('committed'))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get committedAt => dateTime().nullable()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class StocktakeLinesTable extends Table {
  @override
  String get tableName => 'stocktake_lines';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get sessionId => text()();
  TextColumn get productId => text()();
  IntColumn get expectedBase => integer().withDefault(const Constant(0))();
  IntColumn get countedBase => integer().withDefault(const Constant(0))();
  IntColumn get varianceBase => integer().withDefault(const Constant(0))();
  IntColumn get unitCostMinor => integer().withDefault(const Constant(0))();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class SuppliersTable extends Table {
  @override
  String get tableName => 'suppliers';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get contactName => text().withDefault(const Constant(''))();
  TextColumn get email => text().withDefault(const Constant(''))();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get address => text().withDefault(const Constant(''))();
  IntColumn get leadTimeDays => integer().withDefault(const Constant(3))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class PurchaseOrdersTable extends Table {
  @override
  String get tableName => 'purchase_orders';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get supplierId => text()();
  TextColumn get targetNodeId => text()();
  TextColumn get poNo => text()();
  TextColumn get status => text().withDefault(const Constant('draft'))();
  DateTimeColumn get expectedAt => dateTime().nullable()();
  IntColumn get shippingCostMinor => integer().withDefault(const Constant(0))();
  IntColumn get otherCostMinor => integer().withDefault(const Constant(0))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get orderedAt => dateTime().nullable()();
  DateTimeColumn get receivedAt => dateTime().nullable()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class PurchaseOrderLinesTable extends Table {
  @override
  String get tableName => 'purchase_order_lines';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get poId => text()();
  TextColumn get productId => text()();
  TextColumn get inputUomId => text().nullable()();
  IntColumn get orderedBase => integer()();
  IntColumn get receivedBase => integer().withDefault(const Constant(0))();
  IntColumn get unitCostMinor => integer().withDefault(const Constant(0))();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class InventoryLotsTable extends Table {
  @override
  String get tableName => 'inventory_lots';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get productId => text()();
  TextColumn get lotCode => text()();
  DateTimeColumn get manufacturedAt => dateTime().nullable()();
  DateTimeColumn get expiresAt => dateTime().nullable()();
  TextColumn get supplierId => text().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  BoolColumn get isQuarantined =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class LotBalancesTable extends Table {
  @override
  String get tableName => 'lot_balances';

  TextColumn get orgId => text()();
  TextColumn get nodeId => text()();
  TextColumn get lotId => text()();
  TextColumn get productId => text()();
  IntColumn get onHandBase => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {orgId, nodeId, lotId};
}
