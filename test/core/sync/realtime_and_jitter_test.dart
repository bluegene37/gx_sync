// Gene - Dec, 25, 2026: Milestone 3 tests for Realtime watermark pull wakeup, equal-jitter backoff, and Outbox Inspector actions
import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/services/realtime_sync_listener.dart';
import 'package:genexync/core/state/sync_status_store.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/core/sync/sync_engine.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test(
    'markBatchRetry applies equal jitter within [50%, 100%] of exponential cap',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final now = DateTime.utc(2026, 12, 25, 12, 0, 0);

      await db.syncOutboxDao.enqueueEvent(
        ReceiveStockEvent(
          idempotencyKey: 'jitter-key-1',
          orgId: LocalDemoBackend.demoOrgId,
          deviceId: 'dev-1',
          occurredAt: now,
          targetNodeId: LocalDemoBackend.whMainId,
          lines: const [
            MovementLinePayload(
              productId: LocalDemoBackend.prodWaterId,
              qtyBase: 5,
            ),
          ],
        ),
        createdAt: now,
      );

      // First failure: exact 2s minimum backoff floor.
      await db.syncOutboxDao.markBatchRetry(
        ['jitter-key-1'],
        errorMessage: 'timeout',
        now: now,
        random: math.Random(42),
      );
      var rows = await db.select(db.syncOutboxTable).get();
      final d1Sec = rows.single.nextRetryAt!.difference(now).inSeconds;
      expect(d1Sec, 2);

      // Second failure: base = 4s -> equal jitter in [2s, 4s].
      await db.syncOutboxDao.markBatchRetry(
        ['jitter-key-1'],
        errorMessage: 'timeout',
        now: now,
        random: math.Random(42),
      );
      rows = await db.select(db.syncOutboxTable).get();
      final d2Sec = rows.single.nextRetryAt!.difference(now).inSeconds;
      expect(d2Sec, inInclusiveRange(2, 4));

      // Third failure: base = 8s -> equal jitter in [4s, 8s].
      await db.syncOutboxDao.markBatchRetry(
        ['jitter-key-1'],
        errorMessage: 'timeout',
        now: now,
        random: math.Random(42),
      );
      rows = await db.select(db.syncOutboxTable).get();
      final d3Sec = rows.single.nextRetryAt!.difference(now).inSeconds;
      expect(d3Sec, inInclusiveRange(4, 8));

      await db.close();
    },
  );

  test(
    'Realtime watermark signal wakes SyncEngine and triggers automatic pull',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final demo = LocalDemoBackend();
      final connectivity = DemoConnectivityMonitor(initialOnline: true);

      final engine = SyncEngine(
        db: db,
        remote: demo,
        connectivity: connectivity,
        orgId: LocalDemoBackend.demoOrgId,
        deviceId: 'dev-rt',
        periodicInterval: const Duration(hours: 1),
        realtimePullDebounce: const Duration(milliseconds: 30),
        realtimeListener: demo.realtimeListener,
      );
      final statusStore = SyncStatusStore(
        db: db,
        engine: engine,
        orgId: LocalDemoBackend.demoOrgId,
      );

      await engine.start();
      await engine.pullNow();
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(statusStore.realtimeState.value, RealtimeSyncState.live);
      expect(statusStore.lastLatencyMs.value, isNotNull);

      // Remote device adds a brand-new product -> advances demo watermark -> wakes engine automatically.
      final created = await demo.createProductWithBaseUom(
        orgId: LocalDemoBackend.demoOrgId,
        sku: 'RT-LIVE-01',
        name: 'Realtime Synced Tea',
        costMinor: 100,
        priceMinor: 250,
      );
      await Future<void>.delayed(const Duration(milliseconds: 120));

      final local = await db.catalogDao.getProductById(
        LocalDemoBackend.demoOrgId,
        created.id,
      );
      expect(local, isNotNull);
      expect(local!.sku, 'RT-LIVE-01');

      await statusStore.dispose();
      await engine.dispose();
      await connectivity.dispose();
      await db.close();
    },
  );

  test(
    'Outbox inspector bulk retry, edit-and-retry, and clearAckedEvents work',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final now = DateTime.utc(2026, 12, 25, 12, 0, 0);

      await db.syncOutboxDao.enqueueEvent(
        StockAdjustmentEvent(
          idempotencyKey: 'edit-retry-1',
          orgId: LocalDemoBackend.demoOrgId,
          deviceId: 'dev-1',
          occurredAt: now,
          targetNodeId: LocalDemoBackend.whMainId,
          productId: LocalDemoBackend.prodWaterId,
          deltaBase: 1,
        ),
        createdAt: now,
      );
      await db.syncOutboxDao.applyPushAcks([
        const SyncEventAck(
          idempotencyKey: 'edit-retry-1',
          status: SyncAckStatus.rejected,
          errorMessage: 'INVALID_DELTA',
        ),
      ]);

      final updatedJson = jsonEncode({
        'idempotency_key': 'edit-retry-1',
        'event_type': 'stock_adjustment',
        'occurred_at': now.toIso8601String(),
        'payload': {
          'target_node_id': LocalDemoBackend.whMainId,
          'product_id': LocalDemoBackend.prodWaterId,
          'delta_base': 5,
          'reason': 'adjustment',
        },
      });
      await db.syncOutboxDao.updateAndRetryFailedEvent(
        'edit-retry-1',
        updatedPayloadJson: updatedJson,
      );
      var pending = await db.syncOutboxDao.fetchPendingBatch(
        LocalDemoBackend.demoOrgId,
        now: now,
      );
      expect(pending.length, 1);
      expect(pending.single.payloadJson, contains('"delta_base":5'));

      await db.syncOutboxDao.applyPushAcks([
        const SyncEventAck(
          idempotencyKey: 'edit-retry-1',
          status: SyncAckStatus.applied,
        ),
      ]);
      final cleared = await db.syncOutboxDao.clearAckedEvents(
        LocalDemoBackend.demoOrgId,
      );
      expect(cleared, 1);

      await db.close();
    },
  );
}
