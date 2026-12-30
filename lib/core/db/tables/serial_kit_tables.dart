// Gene - Dec, 30, 2026: Drift v10 tables for serialized inventory, BOM components, floor PINs, and audit logs
import 'package:drift/drift.dart';

@DataClassName('InventorySerialRow')
class InventorySerialsTable extends Table {
  @override
  String get tableName => 'inventory_serials';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get productId => text()();
  TextColumn get serialNo => text()();
  TextColumn get nodeId => text().nullable()();
  TextColumn get lotId => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('in_stock'))();
  IntColumn get unitCostMinor => integer().withDefault(const Constant(0))();
  TextColumn get lastSaleId => text().nullable()();
  DateTimeColumn get warrantyExpiresAt => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get updatedAt => dateTime()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ProductBomComponentRow')
class ProductBomComponentsTable extends Table {
  @override
  String get tableName => 'product_bom_components';

  TextColumn get orgId => text()();
  TextColumn get parentProductId => text()();
  TextColumn get componentProductId => text()();
  IntColumn get qtyBase => integer()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {orgId, parentProductId, componentProductId};
}

@DataClassName('OrgMemberPinRow')
class OrgMemberPinsTable extends Table {
  @override
  String get tableName => 'org_member_pins';

  TextColumn get orgId => text()();
  TextColumn get userId => text()();
  TextColumn get role => text()();
  TextColumn get pinSalt => text()();
  TextColumn get pinHashSha256 => text()();
  DateTimeColumn get updatedAt => dateTime()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {orgId, userId};
}

@DataClassName('AuditLogRow')
class AuditLogsTable extends Table {
  @override
  String get tableName => 'audit_logs';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get actorUserId => text().nullable()();
  TextColumn get authorizerUserId => text().nullable()();
  TextColumn get action => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get summary => text().withDefault(const Constant(''))();
  TextColumn get metadataJson => text().withDefault(const Constant('{}'))();
  DateTimeColumn get occurredAt => dateTime()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
