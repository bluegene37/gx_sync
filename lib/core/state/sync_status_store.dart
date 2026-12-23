import 'dart:async';

// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/sync/sync_engine.dart';
import 'package:signals_flutter/signals_flutter.dart';

// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/sync/sync_engine.dart';

class SyncStatusStore {
  SyncStatusStore({
    required AppDatabase db,
    required SyncEngine engine,
    required String orgId,
  }) : _engine = engine {
    final initial = engine.currentSnapshot;
    isOnline = signal<bool>(initial.isOnline);
    isSyncing = signal<bool>(initial.isSyncing);
    lastSyncedAt = signal<DateTime?>(initial.lastSyncedAt);
    lastError = signal<String?>(initial.lastError);
    pendingCount = signal<int>(0);
    failedEvents = signal<List<SyncOutboxRow>>(const []);

    hasPendingChanges = computed(() => pendingCount.value > 0);
    hasFailedEvents = computed(() => failedEvents.value.isNotEmpty);

    _snapshotSub = engine.snapshots.listen((snap) {
      batch(() {
        isOnline.value = snap.isOnline;
        isSyncing.value = snap.isSyncing;
        lastSyncedAt.value = snap.lastSyncedAt;
        lastError.value = snap.lastError;
      });
    });

    _pendingSub = db.syncOutboxDao.watchPendingCount(orgId).listen((count) {
      pendingCount.value = count;
    });

    _failedSub = db.syncOutboxDao.watchFailedEvents(orgId).listen((rows) {
      failedEvents.value = rows;
    });
  }

  final SyncEngine _engine;

  late final Signal<bool> isOnline;
  late final Signal<bool> isSyncing;
  late final Signal<DateTime?> lastSyncedAt;
  late final Signal<String?> lastError;
  late final Signal<int> pendingCount;
  late final Signal<List<SyncOutboxRow>> failedEvents;

  late final Computed<bool> hasPendingChanges;
  late final Computed<bool> hasFailedEvents;

  StreamSubscription<SyncEngineSnapshot>? _snapshotSub;
  StreamSubscription<int>? _pendingSub;
  StreamSubscription<List<SyncOutboxRow>>? _failedSub;

  Future<SyncCycleResult> syncNow() => _engine.syncNow();

  Future<void> dispose() async {
    await _snapshotSub?.cancel();
    await _pendingSub?.cancel();
    await _failedSub?.cancel();
  }
}
