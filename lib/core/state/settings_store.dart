import 'dart:async';

import 'package:gx_sync/core/db/app_database.dart';
import 'package:gx_sync/core/sync/sync_engine.dart';
import 'package:signals_flutter/signals_flutter.dart';

class PendingSyncEventsException implements Exception {
  const PendingSyncEventsException(this.pendingCount);

  final int pendingCount;

  @override
  String toString() =>
      'PendingSyncEventsException: $pendingCount unsynced offline event(s) must sync before disabling Offline Mode.';
}

/// Manages per-device settings backed by Drift and exposed as Signals.
class SettingsStore {
  // Gene - Dec, 6, 2026: use Dart 3.14 private named initializing formals
  SettingsStore({
    required this._db,
    this._orgId,
    this._syncEngine,
  }) {
    offlineModeEnabled = signal<bool>(false);
    isUpdatingOfflineMode = signal<bool>(false);
    lastSettingsError = signal<String?>(null);

    _offlineSub = _db.settingsDao.watchOfflineModeEnabled().listen((enabled) {
      offlineModeEnabled.value = enabled;
    });
  }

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

  StreamSubscription<bool>? _offlineSub;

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

  Future<void> dispose() async {
    await _offlineSub?.cancel();
  }
}
