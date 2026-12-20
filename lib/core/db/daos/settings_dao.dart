import 'dart:convert';

import 'package:drift/drift.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/db/tables/settings_tables.dart';
// Gene - Dec, 20, 2026: persist device_id, cached org, bound POS terminal, and currency symbol
import 'package:genexync/core/services/workspace_admin_service.dart';
import 'package:uuid/uuid.dart';
// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/db/tables/settings_tables.dart';

part 'settings_dao.g.dart';

class CachedOrgSession {
  const CachedOrgSession({
    required this.org,
    this.userId,
    this.userEmail,
  });

  final OrgSummary org;
  final String? userId;
  final String? userEmail;
}

@DriftAccessor(tables: [AppSettingsTable])
class SettingsDao extends DatabaseAccessor<AppDatabase>
    with _$SettingsDaoMixin {
  SettingsDao(super.db);

  static const offlineModeKey = 'offline_mode_enabled';
  // Gene - Dec, 6, 2026: store per-device theme preference (system, light, dark) in app_settings
  static const themeModeKey = 'theme_mode';
  // Gene - Dec, 20, 2026: new device setting keys
  static const deviceIdKey = 'device_id';
  static const cachedOrgKey = 'cached_org_json';
  static const boundPosTerminalIdKey = 'bound_pos_terminal_id';
  static const currencySymbolKey = 'currency_symbol';

  Future<String?> _readValue(String key) async {
    final row = await (select(appSettingsTable)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> _writeValue(String key, String value, {DateTime? now}) async {
    await into(appSettingsTable).insertOnConflictUpdate(
      AppSettingsTableCompanion(
        key: Value(key),
        value: Value(value),
        updatedAt: Value((now ?? DateTime.now()).toUtc()),
      ),
    );
  }

  Future<bool> getOfflineModeEnabled() async =>
      (await _readValue(offlineModeKey)) == 'true';

  Stream<bool> watchOfflineModeEnabled() {
    final query = select(appSettingsTable)
      ..where((t) => t.key.equals(offlineModeKey));
    return query.watchSingleOrNull().map((row) => row?.value == 'true');
  }

  Future<void> setOfflineModeEnabled(bool enabled, {DateTime? now}) =>
      _writeValue(offlineModeKey, enabled ? 'true' : 'false', now: now);

  Future<String> getThemeModeName() async =>
      (await _readValue(themeModeKey)) ?? 'system';

  Stream<String> watchThemeModeName() {
    final query = select(appSettingsTable)
      ..where((t) => t.key.equals(themeModeKey));
    return query.watchSingleOrNull().map((row) => row?.value ?? 'system');
  }

  Future<void> setThemeModeName(String modeName, {DateTime? now}) =>
      _writeValue(themeModeKey, modeName, now: now);

  // Gene - Dec, 20, 2026: generate and persist a unique device ID once per install
  Future<String> getOrCreateDeviceId({Uuid? uuid}) async {
    final existing = await _readValue(deviceIdKey);
    if (existing != null && existing.trim().isNotEmpty) {
      return existing;
    }
    final generated = 'gx-${(uuid ?? const Uuid()).v7()}';
    await _writeValue(deviceIdKey, generated);
    return generated;
  }

  Future<void> saveCachedOrg(
    OrgSummary org, {
    String? userId,
    String? userEmail,
  }) {
    final payload = jsonEncode({
      'org': org.toJson(),
      // Gene - Dec, 20, 2026: use null-aware map entries to satisfy lint
      'user_id': ?userId,
      'user_email': ?userEmail,
    });
    return _writeValue(cachedOrgKey, payload);
  }

  Future<CachedOrgSession?> getCachedOrg() async {
    final raw = await _readValue(cachedOrgKey);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final orgMap = decoded['org'];
      if (orgMap is! Map) return null;
      return CachedOrgSession(
        org: OrgSummary.fromJson(Map<String, dynamic>.from(orgMap)),
        userId: decoded['user_id'] as String?,
        userEmail: decoded['user_email'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> clearCachedOrg() async {
    await (delete(appSettingsTable)..where((t) => t.key.equals(cachedOrgKey)))
        .go();
  }

  Future<String?> getBoundPosTerminalId() async {
    final value = await _readValue(boundPosTerminalIdKey);
    return (value == null || value.isEmpty) ? null : value;
  }

  Stream<String?> watchBoundPosTerminalId() {
    final query = select(appSettingsTable)
      ..where((t) => t.key.equals(boundPosTerminalIdKey));
    return query.watchSingleOrNull().map((row) {
      final value = row?.value;
      return (value == null || value.isEmpty) ? null : value;
    });
  }

  Future<void> setBoundPosTerminalId(String? terminalId) async {
    if (terminalId == null || terminalId.isEmpty) {
      await (delete(appSettingsTable)
            ..where((t) => t.key.equals(boundPosTerminalIdKey)))
          .go();
      return;
    }
    await _writeValue(boundPosTerminalIdKey, terminalId);
  }

  Future<String> getCurrencySymbol() async {
    final value = await _readValue(currencySymbolKey);
    return (value == null || value.isEmpty) ? r'$' : value;
  }

  Stream<String> watchCurrencySymbol() {
    final query = select(appSettingsTable)
      ..where((t) => t.key.equals(currencySymbolKey));
    return query.watchSingleOrNull().map((row) {
      final value = row?.value;
      return (value == null || value.isEmpty) ? r'$' : value;
    });
  }

  Future<void> setCurrencySymbol(String symbol) =>
      _writeValue(currencySymbolKey, symbol.trim().isEmpty ? r'$' : symbol.trim());
}
