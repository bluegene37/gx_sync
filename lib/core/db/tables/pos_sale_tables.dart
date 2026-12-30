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
  // Gene - Dec, 30, 2026: store customerId, promoCode, and loyalty points on local POS sales
  TextColumn get customerId => text().nullable()();
  TextColumn get customerName => text().nullable()();
  TextColumn get promoCode => text().nullable()();
  IntColumn get loyaltyPointsEarned =>
      integer().withDefault(const Constant(0))();
  IntColumn get loyaltyPointsRedeemed =>
      integer().withDefault(const Constant(0))();
  // Gene - Dec, 30, 2026: store optional manager authorizerUserId on local POS sales
  TextColumn get authorizerUserId => text().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get paymentsJson => text().withDefault(const Constant('[]'))();
  // Gene - Dec, 30, 2026: store void reason and timestamp for offline receipt voids
  TextColumn get voidReason => text().nullable()();
  DateTimeColumn get voidedAt => dateTime().nullable()();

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
  // Gene - Dec, 30, 2026: track cumulative returned base units and serial numbers per sale line
  IntColumn get returnedBase => integer().withDefault(const Constant(0))();
  TextColumn get serialNosJson => text().withDefault(const Constant('[]'))();
}

// Gene - Dec, 30, 2026: local Drift tables for offline POS cashier shifts and drawer movements
@DataClassName('PosShiftRow')
class PosShiftsTable extends Table {
  @override
  String get tableName => 'pos_shifts';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get posTerminalId => text()();
  TextColumn get cashierUserId => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('open'))();
  IntColumn get openingFloatMinor => integer().withDefault(const Constant(0))();
  IntColumn get expectedCashMinor => integer().withDefault(const Constant(0))();
  IntColumn get countedCashMinor => integer().nullable()();
  IntColumn get cashVarianceMinor => integer().nullable()();
  DateTimeColumn get openedAt => dateTime()();
  DateTimeColumn get closedAt => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PosShiftCashMovementRow')
class PosShiftCashMovementsTable extends Table {
  @override
  String get tableName => 'pos_shift_cash_movements';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get shiftId => text()();
  TextColumn get movementType => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get reason => text().withDefault(const Constant(''))();
  DateTimeColumn get occurredAt => dateTime()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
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
