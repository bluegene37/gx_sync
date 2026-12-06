import 'package:drift/drift.dart';

@DataClassName('SyncOutboxRow')
class SyncOutboxTable extends Table {
  @override
  String get tableName => 'sync_outbox';

  TextColumn get idempotencyKey => text()();
  TextColumn get orgId => text()();
  TextColumn get deviceId => text()();
  TextColumn get eventType => text()();
  TextColumn get payloadJson => text()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextRetryAt => dateTime().nullable()();
  TextColumn get errorMessage => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {idempotencyKey};
}

@DataClassName('LocalPendingDeltaRow')
class LocalPendingDeltasTable extends Table {
  @override
  String get tableName => 'local_pending_deltas';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get idempotencyKey => text()();
  TextColumn get orgId => text()();
  TextColumn get nodeId => text()();
  TextColumn get productId => text()();
  IntColumn get deltaBase => integer()();
}

@DataClassName('SyncCursorRow')
class SyncCursorsTable extends Table {
  @override
  String get tableName => 'sync_cursors';

  TextColumn get orgId => text()();
  TextColumn get scopeKey => text()();
  IntColumn get lastSyncSeq => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {orgId, scopeKey};
}
