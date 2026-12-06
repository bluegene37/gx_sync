import 'package:drift/drift.dart';
import 'package:gx_sync/core/db/app_database.dart';
import 'package:gx_sync/core/db/tables/settings_tables.dart';

part 'settings_dao.g.dart';

@DriftAccessor(tables: [AppSettingsTable])
class SettingsDao extends DatabaseAccessor<AppDatabase>
    with _$SettingsDaoMixin {
  SettingsDao(super.db);

  static const offlineModeKey = 'offline_mode_enabled';

  Future<bool> getOfflineModeEnabled() async {
    final row = await (select(appSettingsTable)
          ..where((t) => t.key.equals(offlineModeKey)))
        .getSingleOrNull();
    return row?.value == 'true';
  }

  Stream<bool> watchOfflineModeEnabled() {
    final query = select(appSettingsTable)
      ..where((t) => t.key.equals(offlineModeKey));
    return query.watchSingleOrNull().map((row) => row?.value == 'true');
  }

  Future<void> setOfflineModeEnabled(bool enabled, {DateTime? now}) async {
    await into(appSettingsTable).insertOnConflictUpdate(
      AppSettingsTableCompanion(
        key: const Value(offlineModeKey),
        value: Value(enabled ? 'true' : 'false'),
        updatedAt: Value((now ?? DateTime.now()).toUtc()),
      ),
    );
  }
}
