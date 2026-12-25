import 'dart:async';

// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
// Gene - Dec, 25, 2026: expose Realtime sync state, latency telemetry, pending queue, and conflict actions
import 'package:genexync/core/services/realtime_sync_listener.dart';
import 'package:genexync/core/sync/sync_engine.dart';
import 'package:signals_flutter/signals_flutter.dart';

class SyncStatusStore {
  SyncStatusStore({
    required AppDatabase db,
    required SyncEngine engine,
    required String orgId,
  }) : _db = db,
       _engine = engine,
       _orgId = orgId {
    final initial = engine.currentSnapshot;
    isOnline = signal<bool>(initial.isOnline);
    isSyncing = signal<bool>(initial.isSyncing);
    lastSyncedAt = signal<DateTime?>(initial.lastSyncedAt);
    lastError = signal<String?>(initial.lastError);
    realtimeState = signal<RealtimeSyncState>(initial.realtimeState);
    lastLatencyMs = signal<int?>(initial.lastLatencyMs);
    pendingCount = signal<int>(0);
    pendingEvents = signal<List<SyncOutboxRow>>(const []);
    failedEvents = signal<List<SyncOutboxRow>>(const []);

    hasPendingChanges = computed(() => pendingCount.value > 0);
    hasFailedEvents = computed(() => failedEvents.value.isNotEmpty);

    _snapshotSub = engine.snapshots.listen((snap) {
      batch(() {
        isOnline.value = snap.isOnline;
        isSyncing.value = snap.isSyncing;
        lastSyncedAt.value = snap.lastSyncedAt;
        lastError.value = snap.lastError;
        realtimeState.value = snap.realtimeState;
        lastLatencyMs.value = snap.lastLatencyMs;
      });
    });

    _pendingSub = db.syncOutboxDao.watchPendingCount(orgId).listen((count) {
      pendingCount.value = count;
    });

    _pendingRowsSub = db.syncOutboxDao.watchPendingEvents(orgId).listen((rows) {
      pendingEvents.value = rows;
    });

    _failedSub = db.syncOutboxDao.watchFailedEvents(orgId).listen((rows) {
      failedEvents.value = rows;
    });
  }

  final AppDatabase _db;
  final SyncEngine _engine;
  final String _orgId;

  late final Signal<bool> isOnline;
  late final Signal<bool> isSyncing;
  late final Signal<DateTime?> lastSyncedAt;
  late final Signal<String?> lastError;
  late final Signal<RealtimeSyncState> realtimeState;
  late final Signal<int?> lastLatencyMs;
  late final Signal<int> pendingCount;
  late final Signal<List<SyncOutboxRow>> pendingEvents;
  late final Signal<List<SyncOutboxRow>> failedEvents;

  late final Computed<bool> hasPendingChanges;
  late final Computed<bool> hasFailedEvents;

  StreamSubscription<SyncEngineSnapshot>? _snapshotSub;
  StreamSubscription<int>? _pendingSub;
  StreamSubscription<List<SyncOutboxRow>>? _pendingRowsSub;
  StreamSubscription<List<SyncOutboxRow>>? _failedSub;

  Future<SyncCycleResult> syncNow() => _engine.syncNow();

  Future<void> retryAllFailed() async {
    await _db.syncOutboxDao.retryAllFailedEvents(_orgId);
    await _engine.syncNow();
  }

  Future<int> clearAckedEvents() => _db.syncOutboxDao.clearAckedEvents(_orgId);

  Future<void> updateAndRetryFailed(
    String idempotencyKey, {
    required String updatedPayloadJson,
  }) async {
    await _db.syncOutboxDao.updateAndRetryFailedEvent(
      idempotencyKey,
      updatedPayloadJson: updatedPayloadJson,
    );
    await _engine.syncNow();
  }

  Future<void> dispose() async {
    await _snapshotSub?.cancel();
    await _pendingSub?.cancel();
    await _pendingRowsSub?.cancel();
    await _failedSub?.cancel();
  }
}
