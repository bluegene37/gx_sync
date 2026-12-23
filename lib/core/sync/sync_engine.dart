import 'dart:async';
import 'dart:convert';

// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/services/connectivity_service.dart';
import 'package:genexync/core/services/supabase_sync_service.dart';

// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/models/sync_event.dart';
// import 'package:gx_sync/core/services/connectivity_service.dart';
// import 'package:gx_sync/core/services/supabase_sync_service.dart';

class SyncCycleResult {
  const SyncCycleResult({
    this.appliedCount = 0,
    this.duplicateCount = 0,
    this.rejectedCount = 0,
    this.pulledPages = 0,
    this.skippedOffline = false,
    this.errorMessage,
  });

  final int appliedCount;
  final int duplicateCount;
  final int rejectedCount;
  final int pulledPages;
  final bool skippedOffline;
  final String? errorMessage;

  bool get hasError => errorMessage != null;
}

class SyncEngineSnapshot {
  const SyncEngineSnapshot({
    required this.isOnline,
    required this.isSyncing,
    this.lastSyncedAt,
    this.lastError,
  });

  final bool isOnline;
  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final String? lastError;

  SyncEngineSnapshot copyWith({
    bool? isOnline,
    bool? isSyncing,
    DateTime? lastSyncedAt,
    String? lastError,
    bool clearError = false,
  }) {
    return SyncEngineSnapshot(
      isOnline: isOnline ?? this.isOnline,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

/// Orchestrates offline outbox batch pushes and monotonic cursor pulls with single-flight safety.
class SyncEngine {
  // Gene - Dec, 6, 2026: use Dart 3.14 private named initializing formal for _isOfflineModeEnabled
  SyncEngine({
    required this._db,
    required this._remote,
    required this._connectivity,
    required this._orgId,
    required this._deviceId,
    this.scopedNodeId,
    this.batchSize = 50,
    this.pullLimit = 500,
    this.periodicInterval = const Duration(seconds: 30),
    this.debounceDuration = const Duration(milliseconds: 500),
    DateTime Function()? clock,
    this._isOfflineModeEnabled,
  }) : _clock = clock ?? DateTime.now;

  // SyncEngine({
  //   required this._db,
  //   required this._remote,
  //   required this._connectivity,
  //   required this._orgId,
  //   required this._deviceId,
  //   this.scopedNodeId,
  //   this.batchSize = 50,
  //   this.pullLimit = 500,
  //   this.periodicInterval = const Duration(seconds: 30),
  //   this.debounceDuration = const Duration(milliseconds: 500),
  //   DateTime Function()? clock,
  //   Future<bool> Function()? isOfflineModeEnabled,
  // })  : _clock = clock ?? DateTime.now,
  //       _isOfflineModeEnabled = isOfflineModeEnabled;

  // // Gene - Dec, 6, 2026: use Dart 3.14 private named initializing formals to satisfy lints
  // SyncEngine({
  //   required this._db,
  //   required this._remote,
  //   required this._connectivity,
  //   required this._orgId,
  //   required this._deviceId,
  //   this.scopedNodeId,
  //   this.batchSize = 50,
  //   this.pullLimit = 500,
  //   this.periodicInterval = const Duration(seconds: 30),
  //   this.debounceDuration = const Duration(milliseconds: 500),
  //   DateTime Function()? clock,
  // }) : _clock = clock ?? DateTime.now;

  // SyncEngine({
  //   required AppDatabase db,
  //   required SyncRemoteService remote,
  //   required ConnectivityMonitor connectivity,
  //   required String orgId,
  //   required String deviceId,
  //   this.scopedNodeId,
  //   this.batchSize = 50,
  //   this.pullLimit = 500,
  //   this.periodicInterval = const Duration(seconds: 30),
  //   this.debounceDuration = const Duration(milliseconds: 500),
  //   DateTime Function()? clock,
  // })  : _db = db,
  //       _remote = remote,
  //       _connectivity = connectivity,
  //       _orgId = orgId,
  //       _deviceId = deviceId,
  //       _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final SyncRemoteService _remote;
  final ConnectivityMonitor _connectivity;
  final String _orgId;
  final String _deviceId;
  final String? scopedNodeId;
  final int batchSize;
  final int pullLimit;
  final Duration periodicInterval;
  final Duration debounceDuration;
  final DateTime Function() _clock;
  // Gene - Dec, 6, 2026: optional override for reading offline mode setting
  final Future<bool> Function()? _isOfflineModeEnabled;

  final _snapshotController = StreamController<SyncEngineSnapshot>.broadcast();
  SyncEngineSnapshot _snapshot = const SyncEngineSnapshot(
    isOnline: false,
    isSyncing: false,
  );

  StreamSubscription<bool>? _connectivitySub;
  Timer? _periodicTimer;
  Timer? _debounceTimer;
  Future<SyncCycleResult>? _inFlight;
  bool _rerunRequested = false;
  bool _disposed = false;

  String get _scopeKey => scopedNodeId ?? 'all';
  SyncEngineSnapshot get currentSnapshot => _snapshot;
  Stream<SyncEngineSnapshot> get snapshots => _snapshotController.stream;

  Future<void> start() async {
    final online = await _connectivity.isOnline();
    _emit(_snapshot.copyWith(isOnline: online));

    _connectivitySub = _connectivity.onOnlineChanged.listen((isOnline) {
      final wasOffline = !_snapshot.isOnline;
      _emit(_snapshot.copyWith(isOnline: isOnline));
      if (isOnline && wasOffline) {
        unawaited(syncNow());
      }
    });

    _periodicTimer = Timer.periodic(periodicInterval, (_) {
      unawaited(syncNow());
    });

    if (online) {
      unawaited(syncNow());
    }
  }

  void scheduleDebouncedSync() {
    if (_disposed) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounceDuration, () {
      unawaited(syncNow());
    });
  }

  // Gene - Dec, 20, 2026: preserve pushOutbox=true when syncNow coalesces onto an in-flight pullNow
  bool _pendingForceFlush = false;
  bool _pendingPushOutbox = false;

  Future<SyncCycleResult> pullNow() => syncNow(pushOutbox: false);

  Future<SyncCycleResult> syncNow({
    bool pushOutbox = true,
    bool forceFlushOutbox = false,
  }) {
    if (_disposed) {
      return Future.value(const SyncCycleResult());
    }
    if (forceFlushOutbox) {
      _pendingForceFlush = true;
    }
    if (pushOutbox) {
      _pendingPushOutbox = true;
    }
    if (_inFlight != null) {
      _rerunRequested = true;
      return _inFlight!;
    }
    _inFlight = _runLoop();
    return _inFlight!;
  }

  Future<SyncCycleResult> _runLoop() async {
    late SyncCycleResult lastResult;
    try {
      do {
        _rerunRequested = false;
        final forceFlush = _pendingForceFlush;
        final pushOutbox = _pendingPushOutbox;
        _pendingForceFlush = false;
        _pendingPushOutbox = false;
        lastResult = await _runSingleCycle(
          pushOutbox: pushOutbox,
          forceFlushOutbox: forceFlush,
        );
      } while (_rerunRequested && !_disposed);
      return lastResult;
    } finally {
      _inFlight = null;
    }
  }
  // // Gene - Dec, 6, 2026: allow force-flushing outbox before turning Offline Mode off, and add pullNow for Online-Only writes
  // bool _pendingForceFlush = false;
  //
  // Future<SyncCycleResult> pullNow() => syncNow(pushOutbox: false);
  //
  // Future<SyncCycleResult> syncNow({
  //   bool pushOutbox = true,
  //   bool forceFlushOutbox = false,
  // }) {
  //   if (_disposed) {
  //     return Future.value(const SyncCycleResult());
  //   }
  //   if (forceFlushOutbox) {
  //     _pendingForceFlush = true;
  //   }
  //   if (_inFlight != null) {
  //     _rerunRequested = true;
  //     return _inFlight!;
  //   }
  //   _inFlight = _runLoop(pushOutbox: pushOutbox);
  //   return _inFlight!;
  // }
  //
  // Future<SyncCycleResult> _runLoop({required bool pushOutbox}) async {
  //   late SyncCycleResult lastResult;
  //   try {
  //     do {
  //       _rerunRequested = false;
  //       final forceFlush = _pendingForceFlush;
  //       _pendingForceFlush = false;
  //       lastResult = await _runSingleCycle(
  //         pushOutbox: pushOutbox,
  //         forceFlushOutbox: forceFlush,
  //       );
  //     } while (_rerunRequested && !_disposed);
  //     return lastResult;
  //   } finally {
  //     _inFlight = null;
  //   }
  // }

  // Future<SyncCycleResult> syncNow() {
  //   if (_disposed) {
  //     return Future.value(const SyncCycleResult());
  //   }
  //   if (_inFlight != null) {
  //     _rerunRequested = true;
  //     return _inFlight!;
  //   }
  //   _inFlight = _runLoop();
  //   return _inFlight!;
  // }
  //
  // Future<SyncCycleResult> _runLoop() async {
  //   late SyncCycleResult lastResult;
  //   try {
  //     do {
  //       _rerunRequested = false;
  //       lastResult = await _runSingleCycle();
  //     } while (_rerunRequested && !_disposed);
  //     return lastResult;
  //   } finally {
  //     _inFlight = null;
  //   }
  // }

  Future<SyncCycleResult> _runSingleCycle({
    required bool pushOutbox,
    required bool forceFlushOutbox,
  }) async {
    final online = await _connectivity.isOnline();
    if (!online) {
      _emit(_snapshot.copyWith(isOnline: false, isSyncing: false));
      return const SyncCycleResult(skippedOffline: true);
    }

    _emit(
      _snapshot.copyWith(isOnline: true, isSyncing: true, clearError: true),
    );

    var appliedCount = 0;
    var duplicateCount = 0;
    var rejectedCount = 0;
    var pulledPages = 0;
    // Gene - Dec, 20, 2026: collect acks across all push batches and commit on final pull page to stop balance flicker
    final pendingAcksToCommit = <SyncEventAck>[];

    try {
      // Gene - Dec, 6, 2026: skip background outbox push when Offline Mode is off unless force-flushing
      final offlineEnabled =
          await (_isOfflineModeEnabled?.call() ??
              _db.settingsDao.getOfflineModeEnabled());
      final shouldPushOutbox =
          pushOutbox && (offlineEnabled || forceFlushOutbox);

      final seenKeys = <String>{};
      // 1. Push due outbox batches
      while (shouldPushOutbox) {
        final now = _clock();
        final dueRows = await _db.syncOutboxDao.fetchPendingBatch(
          _orgId,
          limit: batchSize,
          now: now,
        );
        final batchRows = dueRows
            .where((r) => seenKeys.add(r.idempotencyKey))
            .toList();
        if (batchRows.isEmpty) break;

        final payloadEvents = [
          for (final row in batchRows)
            Map<String, dynamic>.from(jsonDecode(row.payloadJson) as Map),
        ];

        List<SyncEventAck> acks;
        try {
          acks = await _remote.pushBatch(
            orgId: _orgId,
            deviceId: _deviceId,
            events: payloadEvents,
          );
        } catch (err) {
          await _db.syncOutboxDao.markBatchRetry(
            batchRows.map((r) => r.idempotencyKey).toList(),
            errorMessage: err.toString(),
            now: _clock(),
          );
          rethrow;
        }

        for (final ack in acks) {
          switch (ack.status) {
            case SyncAckStatus.applied:
              appliedCount++;
            case SyncAckStatus.duplicate:
              duplicateCount++;
            case SyncAckStatus.rejected:
              rejectedCount++;
          }
        }

        pendingAcksToCommit.addAll(acks);
        if (dueRows.length < batchSize) {
          break;
        }
      }

      // 2. Pull incremental server changes by monotonic cursor
      var cursor = await _db.syncOutboxDao.getCursor(_orgId, _scopeKey);
      var hasMore = true;

      while (hasMore) {
        final page = await _remote.pullChanges(
          orgId: _orgId,
          cursor: cursor,
          nodeId: scopedNodeId,
          limit: pullLimit,
        );
        pulledPages++;

        final cursorStalled = page.nextCursor <= cursor && page.hasMore;
        final isFinalPage = !page.hasMore || cursorStalled;

        if (isFinalPage && pendingAcksToCommit.isNotEmpty) {
          final acksToApply = List<SyncEventAck>.of(pendingAcksToCommit);
          pendingAcksToCommit.clear();
          await _db.transaction(() async {
            await _db.syncOutboxDao.applyPushAcks(acksToApply);
            await _db.syncOutboxDao.applyPullPage(
              _orgId,
              _scopeKey,
              page,
              syncedAt: _clock(),
            );
          });
        } else {
          await _db.syncOutboxDao.applyPullPage(
            _orgId,
            _scopeKey,
            page,
            syncedAt: _clock(),
          );
        }

        if (cursorStalled) {
          break;
        }
        cursor = page.nextCursor;
        hasMore = page.hasMore;
      }
      // var appliedCount = 0;
      // var duplicateCount = 0;
      // var rejectedCount = 0;
      // var pulledPages = 0;
      // List<SyncEventAck> pendingAcksToCommit = const [];
      //
      // try {
      //   final offlineEnabled = await (_isOfflineModeEnabled?.call() ??
      //       _db.settingsDao.getOfflineModeEnabled());
      //   final shouldPushOutbox = pushOutbox && (offlineEnabled || forceFlushOutbox);
      //
      //   while (shouldPushOutbox) {
      //     final now = _clock();
      //     final dueRows = await _db.syncOutboxDao.fetchPendingBatch(
      //       _orgId,
      //       limit: batchSize,
      //       now: now,
      //     );
      //     if (dueRows.isEmpty) break;
      //     ...
      //   }

      _emit(
        _snapshot.copyWith(
          isSyncing: false,
          lastSyncedAt: _clock().toUtc(),
          clearError: true,
        ),
      );

      return SyncCycleResult(
        appliedCount: appliedCount,
        duplicateCount: duplicateCount,
        rejectedCount: rejectedCount,
        pulledPages: pulledPages,
      );
    } catch (err) {
      // If push succeeded right before pull threw, still persist the push acks
      if (pendingAcksToCommit.isNotEmpty) {
        await _db.syncOutboxDao.applyPushAcks(pendingAcksToCommit);
      }
      final message = err.toString();
      _emit(_snapshot.copyWith(isSyncing: false, lastError: message));
      return SyncCycleResult(
        appliedCount: appliedCount,
        duplicateCount: duplicateCount,
        rejectedCount: rejectedCount,
        pulledPages: pulledPages,
        errorMessage: message,
      );
    }
  }

  void _emit(SyncEngineSnapshot next) {
    _snapshot = next;
    if (!_disposed && !_snapshotController.isClosed) {
      _snapshotController.add(next);
    }
  }

  // Gene - Dec, 6, 2026: split synchronous stopTimers() so callers can stop periodic timers before closing subscriber stores
  void stopTimers() {
    _disposed = true;
    _debounceTimer?.cancel();
    _periodicTimer?.cancel();
  }

  // Gene - Dec, 6, 2026: close broadcast snapshot controller without awaiting so FakeAsync/paused listeners never deadlock dispose
  Future<void> dispose() async {
    stopTimers();
    await _connectivitySub?.cancel();
    if (!_snapshotController.isClosed) {
      unawaited(_snapshotController.close());
    }
  }

  // Future<void> dispose() async {
  //   stopTimers();
  //   await _connectivitySub?.cancel();
  //   await _snapshotController.close();
  // }

  // Future<void> dispose() async {
  //   _disposed = true;
  //   _debounceTimer?.cancel();
  //   _periodicTimer?.cancel();
  //   await _connectivitySub?.cancel();
  //   await _snapshotController.close();
  // }
}
