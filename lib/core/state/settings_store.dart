import 'dart:async';

// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
// Gene - Dec, 30, 2026: import PrinterProfile for local thermal printer settings
import 'package:genexync/core/services/printer/printer_profile.dart';
import 'package:genexync/core/sync/sync_engine.dart';
// Gene - Dec, 6, 2026: expose persisted ThemeMode signal alongside Offline Mode
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/sync/sync_engine.dart';

class PendingSyncEventsException implements Exception {
  const PendingSyncEventsException(this.pendingCount);

  final int pendingCount;

  @override
  String toString() =>
      'PendingSyncEventsException: $pendingCount unsynced offline event(s) must sync before disabling Offline Mode.';
}

/// Manages per-device settings backed by Drift and exposed as Signals.
class SettingsStore {
  // Gene - Dec, 6, 2026: subscribe to themeMode alongside offlineModeEnabled
  SettingsStore({required this._db, this._orgId, this._syncEngine}) {
    offlineModeEnabled = signal<bool>(false);
    isUpdatingOfflineMode = signal<bool>(false);
    lastSettingsError = signal<String?>(null);
    themeMode = signal<ThemeMode>(ThemeMode.system);
    // Gene - Dec, 20, 2026: track currency symbol and persistent device id
    currencySymbol = signal<String>(r'$');
    // Gene - Dec, 30, 2026: watch local thermal printer profile in SettingsDao
    printerProfile = signal<PrinterProfile>(const PrinterProfile());

    _offlineSub = _db.settingsDao.watchOfflineModeEnabled().listen((enabled) {
      offlineModeEnabled.value = enabled;
    });
    _themeSub = _db.settingsDao.watchThemeModeName().listen((name) {
      themeMode.value = _parseThemeMode(name);
    });
    _currencySub = _db.settingsDao.watchCurrencySymbol().listen((symbol) {
      currencySymbol.value = symbol;
    });
    _printerSub = _db.settingsDao.watchPrinterProfile().listen((profile) {
      printerProfile.value = profile;
    });
  }

  // // Gene - Dec, 6, 2026: use Dart 3.14 private named initializing formals
  // SettingsStore({
  //   required this._db,
  //   this._orgId,
  //   this._syncEngine,
  // }) {
  //   offlineModeEnabled = signal<bool>(false);
  //   isUpdatingOfflineMode = signal<bool>(false);
  //   lastSettingsError = signal<String?>(null);
  //
  //   _offlineSub = _db.settingsDao.watchOfflineModeEnabled().listen((enabled) {
  //     offlineModeEnabled.value = enabled;
  //   });
  // }

  // SettingsStore({
  //   required AppDatabase db,
  //   String? orgId,
  //   SyncEngine? syncEngine,
  // })  : _db = db,
  //       _orgId = orgId,
  //       _syncEngine = syncEngine {
  //   offlineModeEnabled = signal<bool>(false);
  //   isUpdatingOfflineMode = signal<bool>(false);
  //   lastSettingsError = signal<String?>(null);
  //
  //   _offlineSub = db.settingsDao.watchOfflineModeEnabled().listen((enabled) {
  //     offlineModeEnabled.value = enabled;
  //   });
  // }

  final AppDatabase _db;
  final String? _orgId;
  final SyncEngine? _syncEngine;

  late final Signal<bool> offlineModeEnabled;
  late final Signal<bool> isUpdatingOfflineMode;
  late final Signal<String?> lastSettingsError;
  // Gene - Dec, 6, 2026: reactive ThemeMode signal
  late final Signal<ThemeMode> themeMode;
  late final Signal<String> currencySymbol;
  late final Signal<PrinterProfile> printerProfile;

  StreamSubscription<bool>? _offlineSub;
  StreamSubscription<String>? _themeSub;
  StreamSubscription<String>? _currencySub;
  StreamSubscription<PrinterProfile>? _printerSub;

  static ThemeMode _parseThemeMode(String name) => switch (name) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  Future<void> setThemeMode(ThemeMode mode) async {
    await _db.settingsDao.setThemeModeName(mode.name);
    themeMode.value = mode;
  }

  Future<void> setCurrencySymbol(String symbol) async {
    final clean = symbol.trim().isEmpty ? r'$' : symbol.trim();
    await _db.settingsDao.setCurrencySymbol(clean);
    currencySymbol.value = clean;
  }

  // Gene - Dec, 30, 2026: save thermal printer profile locally
  Future<void> setPrinterProfile(PrinterProfile profile) async {
    await _db.settingsDao.savePrinterProfile(profile);
    printerProfile.value = profile;
  }

  /// Toggles Offline Mode for this device.
  /// When turning it off, any pending outbox events are flushed first so none get stranded.
  Future<void> setOfflineModeEnabled(bool enabled) async {
    isUpdatingOfflineMode.value = true;
    lastSettingsError.value = null;

    try {
      if (!enabled) {
        var pending = await _db.syncOutboxDao.countPending(orgId: _orgId);
        if (pending > 0 && _syncEngine != null) {
          await _syncEngine.syncNow(forceFlushOutbox: true);
          pending = await _db.syncOutboxDao.countPending(orgId: _orgId);
        }
        if (pending > 0) {
          final err = PendingSyncEventsException(pending);
          lastSettingsError.value = err.toString();
          throw err;
        }
      }

      await _db.settingsDao.setOfflineModeEnabled(enabled);
      offlineModeEnabled.value = enabled;

      if (enabled && _syncEngine != null) {
        unawaited(_syncEngine.syncNow());
      }
    } finally {
      isUpdatingOfflineMode.value = false;
    }
  }

  Future<void> dispose() {
    return Future.wait<void>([
      if (_offlineSub != null) _offlineSub!.cancel(),
      if (_themeSub != null) _themeSub!.cancel(),
      if (_currencySub != null) _currencySub!.cancel(),
      if (_printerSub != null) _printerSub!.cancel(),
    ]);
  }
}
