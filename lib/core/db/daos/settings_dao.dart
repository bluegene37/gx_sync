import 'package:drift/drift.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/db/tables/settings_tables.dart';
// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/db/tables/settings_tables.dart';

part 'settings_dao.g.dart';

@DriftAccessor(tables: [AppSettingsTable])
class SettingsDao extends DatabaseAccessor<AppDatabase>
    with _$SettingsDaoMixin {
  SettingsDao(super.db);

  static const offlineModeKey = 'offline_mode_enabled';
  // Gene - Dec, 6, 2026: store per-device theme preference (system, light, dark) in app_settings
  static const themeModeKey = 'theme_mode';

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

  Future<String> getThemeModeName() async {
    final row = await (select(appSettingsTable)
          ..where((t) => t.key.equals(themeModeKey)))
        .getSingleOrNull();
    return row?.value ?? 'system';
  }

  Stream<String> watchThemeModeName() {
    final query = select(appSettingsTable)
      ..where((t) => t.key.equals(themeModeKey));
    return query.watchSingleOrNull().map((row) => row?.value ?? 'system');
  }

  Future<void> setThemeModeName(String modeName, {DateTime? now}) async {
    await into(appSettingsTable).insertOnConflictUpdate(
      AppSettingsTableCompanion(
        key: const Value(themeModeKey),
        value: Value(modeName),
        updatedAt: Value((now ?? DateTime.now()).toUtc()),
      ),
    );
  }
}
