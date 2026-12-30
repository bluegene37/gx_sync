import 'dart:convert';

import 'package:drift/drift.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/db/tables/settings_tables.dart';
// Gene - Dec, 30, 2026: import printer profile and thermal paper width for local printer config
import 'package:genexync/core/services/esc_pos_encoder.dart';
import 'package:genexync/core/services/printer/printer_profile.dart';
// Gene - Dec, 20, 2026: persist device_id, cached org, bound POS terminal, and currency symbol
import 'package:genexync/core/services/workspace_admin_service.dart';
import 'package:uuid/uuid.dart';
// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/db/tables/settings_tables.dart';

part 'settings_dao.g.dart';

class CachedOrgSession {
  const CachedOrgSession({required this.org, this.userId, this.userEmail});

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
  // Gene - Dec, 30, 2026: local thermal printer profile keys stored without bumping schemaVersion
  static const printerModeKey = 'printer_mode';
  static const printerHostKey = 'printer_host';
  static const printerPortKey = 'printer_port';
  static const printerPaperWidthKey = 'printer_paper_width';
  static const printerKickDrawerKey = 'printer_kick_drawer_on_cash';
  static const _orgMaxCashierDiscountPrefix = 'org_max_cashier_discount_bps_';

  Future<String?> _readValue(String key) async {
    final row = await (select(
      appSettingsTable,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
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
    await (delete(
      appSettingsTable,
    )..where((t) => t.key.equals(cachedOrgKey))).go();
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
      await (delete(
        appSettingsTable,
      )..where((t) => t.key.equals(boundPosTerminalIdKey))).go();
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

  Future<void> setCurrencySymbol(String symbol) => _writeValue(
    currencySymbolKey,
    symbol.trim().isEmpty ? r'$' : symbol.trim(),
  );

  // Gene - Dec, 30, 2026: persist and watch local thermal printer profile in app_settings
  static const _printerKeys = [
    printerModeKey,
    printerHostKey,
    printerPortKey,
    printerPaperWidthKey,
    printerKickDrawerKey,
  ];

  PrinterProfile _mapPrinterProfileRows(List<AppSettingRow> rows) {
    final map = <String, String>{for (final r in rows) r.key: r.value};
    final port = int.tryParse(map[printerPortKey] ?? '') ?? 9100;
    final paper = map[printerPaperWidthKey] == 'mm58'
        ? ThermalPaperWidth.mm58
        : ThermalPaperWidth.mm80;
    return PrinterProfile(
      mode: PrinterTransportMode.fromWire(map[printerModeKey]),
      host: map[printerHostKey] ?? '',
      port: (port > 0 && port <= 65535) ? port : 9100,
      paperWidth: paper,
      kickDrawerOnCash: map[printerKickDrawerKey] == 'true',
    );
  }

  Future<PrinterProfile> getPrinterProfile() async {
    final rows = await (select(
      appSettingsTable,
    )..where((t) => t.key.isIn(_printerKeys))).get();
    return _mapPrinterProfileRows(rows);
  }

  Stream<PrinterProfile> watchPrinterProfile() {
    final query = select(appSettingsTable)
      ..where((t) => t.key.isIn(_printerKeys));
    return query.watch().map(_mapPrinterProfileRows);
  }

  Future<void> savePrinterProfile(PrinterProfile profile, {DateTime? now}) {
    final ts = (now ?? DateTime.now()).toUtc();
    return transaction(() async {
      await _writeValue(printerModeKey, profile.mode.wire, now: ts);
      await _writeValue(printerHostKey, profile.host.trim(), now: ts);
      await _writeValue(printerPortKey, '${profile.port}', now: ts);
      await _writeValue(
        printerPaperWidthKey,
        profile.paperWidth == ThermalPaperWidth.mm58 ? 'mm58' : 'mm80',
        now: ts,
      );
      await _writeValue(
        printerKickDrawerKey,
        profile.kickDrawerOnCash ? 'true' : 'false',
        now: ts,
      );
    });
  }

  Future<void> setOrgMaxCashierDiscountBps(String orgId, int bps) =>
      _writeValue('$_orgMaxCashierDiscountPrefix$orgId', '$bps');

  Stream<int> watchOrgMaxCashierDiscountBps(String orgId) {
    final key = '$_orgMaxCashierDiscountPrefix$orgId';
    final query = select(appSettingsTable)..where((t) => t.key.equals(key));
    return query.watchSingleOrNull().map(
      (row) => int.tryParse(row?.value ?? '') ?? 1000,
    );
  }
}
