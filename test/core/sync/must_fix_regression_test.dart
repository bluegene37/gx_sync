import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/stock_transfer.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/services/connectivity_service.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/services/supabase_sync_service.dart';
import 'package:genexync/core/services/workspace_admin_service.dart';
import 'package:genexync/core/state/inventory_store.dart';
import 'package:genexync/core/state/node_tree_store.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/core/sync/sync_engine.dart';

class _TestConnectivity implements ConnectivityMonitor {
  _TestConnectivity({bool initialOnline = true}) : _online = initialOnline;
  bool _online;
  final _ctrl = StreamController<bool>.broadcast();

  void setOnline(bool value) {
    _online = value;
    _ctrl.add(value);
  }

  @override
  Stream<bool> get onOnlineChanged => _ctrl.stream;

  @override
  Future<bool> isOnline() async => _online;

  Future<void> dispose() => _ctrl.close();
}

class _CoalescingRemote implements SyncRemoteService {
  Completer<void>? firstPullGate;
  int pushCalls = 0;
  int pullCalls = 0;
  int serverSeq = 5;
  int serverBal = 100;

  @override
  Future<List<SyncEventAck>> pushBatch({
    required String orgId,
    required String deviceId,
    required List<Map<String, dynamic>> events,
  }) async {
    pushCalls++;
    final acks = <SyncEventAck>[];
    for (final e in events) {
      serverSeq++;
      serverBal += 10;
      acks.add(
        SyncEventAck(
          idempotencyKey: e['idempotency_key'] as String,
          status: SyncAckStatus.applied,
          serverSyncSeq: serverSeq,
        ),
      );
    }
    return acks;
  }

  @override
  Future<SyncPullResponse> pullChanges({
    required String orgId,
    required int cursor,
    String? nodeId,
    int limit = 500,
  }) async {
    pullCalls++;
    if (pullCalls == 1 && firstPullGate != null) {
      await firstPullGate!.future;
    }
    return SyncPullResponse(nextCursor: serverSeq, hasMore: false);
  }
}

void main() {
  test('dispatch -> pull -> receive preserves single line per product without duplication (#1)', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final demo = LocalDemoBackend();
    final session = WorkspaceSessionStore(db: db, isSupabaseConfigured: false);
    addTearDown(session.dispose);

    await session.enterDemoWorkspace(backend: demo);
    final ws = session.activeWorkspace.value!;

    final trf = await ws.inventoryRepository.dispatchTransfer(
      orgId: ws.org.id,
      fromNodeId: LocalDemoBackend.whMainId,
      toNodeId: LocalDemoBackend.deptRetailId,
      deviceId: ws.deviceId,
      lines: const [
        MovementLineInput(
          productId: LocalDemoBackend.prodWaterId,
          uomId: LocalDemoBackend.uomWaterCase24Id,
          inputQty: 2,
        ),
      ],
    );

    final linesAfterDispatch = await ws.transferStore.getLines(trf.id);
    expect(linesAfterDispatch, hasLength(1));
    expect(linesAfterDispatch.single.dispatchedBase, 48);

    await ws.inventoryRepository.receiveTransfer(
      orgId: ws.org.id,
      transferId: trf.id,
      toNodeId: LocalDemoBackend.deptRetailId,
      deviceId: ws.deviceId,
      lines: const [
        TransferReceiveLineInput(
          productId: LocalDemoBackend.prodWaterId,
          receivedBase: 48,
          damagedBase: 0,
        ),
      ],
    );

    final deptBal = await db.inventoryDao.getEffectiveBalance(
      ws.org.id,
      LocalDemoBackend.deptRetailId,
      LocalDemoBackend.prodWaterId,
    );
    // Seeded 72 + received 48 = 120 (not double-credited!)
    expect(deptBal.effectiveOnHandBase, 120);
  });

  test('LocalDemoBackend rejects incomplete/duplicate transfer_receive and system nodes (#2, #3)', () async {
    final demo = LocalDemoBackend();

    final acks = await demo.pushBatch(
      orgId: LocalDemoBackend.demoOrgId,
      deviceId: 'dev-test',
      events: [
        TransferReceiveEvent(
          idempotencyKey: 'k-incomplete',
          orgId: LocalDemoBackend.demoOrgId,
          deviceId: 'dev-test',
          occurredAt: DateTime.utc(2026, 12, 20),
          transferId: LocalDemoBackend.sampleTransferId,
          toNodeId: LocalDemoBackend.deptRetailId,
          lines: const [
            TransferReceiveLinePayload(
              productId: LocalDemoBackend.prodWaterId,
              receivedBase: 48,
            ),
          ],
        ).toRpcJson(),
        TransferReceiveEvent(
          idempotencyKey: 'k-duplicate',
          orgId: LocalDemoBackend.demoOrgId,
          deviceId: 'dev-test',
          occurredAt: DateTime.utc(2026, 12, 20),
          transferId: LocalDemoBackend.sampleTransferId,
          toNodeId: LocalDemoBackend.deptRetailId,
          lines: const [
            TransferReceiveLinePayload(
              productId: LocalDemoBackend.prodWaterId,
              receivedBase: 24,
            ),
            TransferReceiveLinePayload(
              productId: LocalDemoBackend.prodWaterId,
              receivedBase: 24,
            ),
          ],
        ).toRpcJson(),
        DirectTransferEvent(
          idempotencyKey: 'k-sys-node',
          orgId: LocalDemoBackend.demoOrgId,
          deviceId: 'dev-test',
          occurredAt: DateTime.utc(2026, 12, 20),
          transferId: 't-sys',
          fromNodeId: 'SYS_SUPPLIER',
          toNodeId: LocalDemoBackend.whMainId,
          lines: const [
            MovementLinePayload(
              productId: LocalDemoBackend.prodWaterId,
              qtyBase: 10,
            ),
          ],
        ).toRpcJson(),
      ],
    );

    expect(acks[0].status, SyncAckStatus.rejected);
    expect(acks[0].errorMessage, contains('INCOMPLETE_TRANSFER_RECEIVE'));
    expect(acks[1].status, SyncAckStatus.rejected);
    expect(acks[1].errorMessage, contains('DUPLICATE_TRANSFER_LINE'));
    expect(acks[2].status, SyncAckStatus.rejected);
    expect(acks[2].errorMessage, contains('INVALID_NODE'));
  });

  test(
    'Demo re-entry resets cursor so fresh backend changes pull cleanly (#6)',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );
      addTearDown(session.dispose);

      await session.enterDemoWorkspace();
      final ws1 = session.activeWorkspace.value!;
      // Push cursor far ahead via several receipts
      for (var i = 0; i < 6; i++) {
        await ws1.inventoryRepository.receiveStock(
          orgId: ws1.org.id,
          targetNodeId: LocalDemoBackend.whMainId,
          deviceId: ws1.deviceId,
          lines: const [
            MovementLineInput(
              productId: LocalDemoBackend.prodWaterId,
              inputQty: 10,
            ),
          ],
        );
      }
      final cursorBefore = await db.syncOutboxDao.getCursor(ws1.org.id, 'all');
      expect(cursorBefore, greaterThan(40));

      await session.signOut();
      await session.enterDemoWorkspace();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final ws2 = session.activeWorkspace.value!;
      expect(ws2.nodeTreeStore.physicalNodes.value, hasLength(7));
      final whBal = await db.inventoryDao.getEffectiveBalance(
        ws2.org.id,
        LocalDemoBackend.whMainId,
        LocalDemoBackend.prodWaterId,
      );
      expect(whBal.effectiveOnHandBase, 480);
    },
  );

  test('rejected offline dispatch removes ghost transfer and offline receive marks status (#7)', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.settingsDao.setOfflineModeEnabled(true);

    final demo = LocalDemoBackend();
    final connectivity = DemoConnectivityMonitor(initialOnline: true);
    addTearDown(connectivity.dispose);
    final session = WorkspaceSessionStore(db: db, isSupabaseConfigured: false);
    addTearDown(session.dispose);

    await session.enterDemoWorkspace(
      backend: demo,
      demoConnectivity: connectivity,
    );
    final ws = session.activeWorkspace.value!;

    // Go offline and dispatch more than available -> later rejected on sync
    connectivity.setOnline(false);
    final ghost = await ws.inventoryRepository.dispatchTransfer(
      orgId: ws.org.id,
      fromNodeId: LocalDemoBackend.whMainId,
      toNodeId: LocalDemoBackend.deptRetailId,
      deviceId: ws.deviceId,
      lines: const [
        MovementLineInput(
          productId: LocalDemoBackend.prodWaterId,
          inputQty: 9999,
        ),
      ],
    );
    expect(
      (await db.transferDao.watchTransfers(ws.org.id).first).any(
        (t) => t.id == ghost.id,
      ),
      isTrue,
    );

    // Offline receive marks seeded transfer received immediately
    await ws.inventoryRepository.receiveTransfer(
      orgId: ws.org.id,
      transferId: LocalDemoBackend.sampleTransferId,
      toNodeId: LocalDemoBackend.deptRetailId,
      deviceId: ws.deviceId,
      lines: const [
        TransferReceiveLineInput(
          productId: LocalDemoBackend.prodWaterId,
          receivedBase: 48,
        ),
        TransferReceiveLineInput(
          productId: LocalDemoBackend.prodCoffeeId,
          receivedBase: 24,
        ),
      ],
    );
    final localSeeded = (await db.transferDao.watchTransfers(ws.org.id).first)
        .singleWhere((t) => t.id == LocalDemoBackend.sampleTransferId);
    expect(localSeeded.status, TransferStatus.received);

    // Reconnect and sync -> ghost transfer must roll back and disappear
    connectivity.setOnline(true);
    await ws.syncEngine.syncNow();
    final afterSync = await db.transferDao.watchTransfers(ws.org.id).first;
    expect(afterSync.any((t) => t.id == ghost.id), isFalse);
    expect(
      afterSync
          .singleWhere((t) => t.id == LocalDemoBackend.sampleTransferId)
          .status,
      TransferStatus.received,
    );
  });

  test('SyncEngine preserves pushOutbox when syncNow coalesces onto in-flight pullNow (#9)', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.settingsDao.setOfflineModeEnabled(true);

    final connectivity = _TestConnectivity(initialOnline: true);
    addTearDown(connectivity.dispose);
    final remote = _CoalescingRemote()..firstPullGate = Completer<void>();
    final repo = InventoryRepository(db);
    final engine = SyncEngine(
      db: db,
      remote: remote,
      connectivity: connectivity,
      orgId: 'org-1',
      deviceId: 'dev-1',
      periodicInterval: const Duration(hours: 1),
    );
    addTearDown(engine.dispose);

    // Start pullNow() and let it pause mid-pull
    final pullFuture = engine.pullNow();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    // Enqueue offline write and request syncNow() while pullNow() is still running
    await repo.receiveStock(
      orgId: 'org-1',
      targetNodeId: 'wh-1',
      deviceId: 'dev-1',
      lines: const [MovementLineInput(productId: 'p-1', inputQty: 10)],
    );
    final syncFuture = engine.syncNow();

    // Release first pull -> rerun must push outbox!
    remote.firstPullGate!.complete();
    await Future.wait([pullFuture, syncFuture]);

    expect(remote.pushCalls, 1);
    expect(await db.syncOutboxDao.countPending(orgId: 'org-1'), 0);
  });

  test(
    'SyncEngine holds acks across multi-page pull until final page (#13)',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await db.settingsDao.setOfflineModeEnabled(true);
      await db.syncOutboxDao.applyPullPage(
        'org-1',
        'all',
        const SyncPullResponse(
          nextCursor: 1,
          hasMore: false,
          stockBalances: [
            ServerStockBalance(
              orgId: 'org-1',
              nodeId: 'wh-1',
              productId: 'p-1',
              onHandBase: 50,
              syncSeq: 1,
            ),
          ],
        ),
      );

      final connectivity = _TestConnectivity(initialOnline: true);
      addTearDown(connectivity.dispose);
      final remote = _MultiPageRemote();
      final repo = InventoryRepository(db);
      await repo.adjustStock(
        orgId: 'org-1',
        targetNodeId: 'wh-1',
        productId: 'p-1',
        deltaBase: 5,
        deviceId: 'dev-1',
      );

      final seen = <int>[];
      final sub = db.inventoryDao
          .watchEffectiveBalances('org-1', 'wh-1')
          .listen((rows) {
            if (rows.isNotEmpty) seen.add(rows.first.effectiveOnHandBase);
          });

      final engine = SyncEngine(
        db: db,
        remote: remote,
        connectivity: connectivity,
        orgId: 'org-1',
        deviceId: 'dev-1',
        periodicInterval: const Duration(hours: 1),
      );
      addTearDown(engine.dispose);

      final res = await engine.syncNow();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await sub.cancel();

      expect(res.pulledPages, 2);
      expect(seen.every((v) => v == 55), isTrue);
    },
  );

  test('persists unique deviceId, cached org, adjustment note, and subtree pending rollup (#5, #10, #11, #12)', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final d1 = await db.settingsDao.getOrCreateDeviceId();
    final d2 = await db.settingsDao.getOrCreateDeviceId();
    expect(d1, d2);
    expect(d1, startsWith('gx-'));

    const org = OrgSummary(
      id: 'org-cached',
      name: 'Cached Retail',
      slug: 'cached-retail',
      role: 'location_manager',
      scopedNodeId: 'br-1',
    );
    await db.settingsDao.saveCachedOrg(org, userId: 'u-1');
    final loaded = await db.settingsDao.getCachedOrg();
    expect(loaded?.org.id, 'org-cached');
    expect(loaded?.org.scopedNodeId, 'br-1');

    // Adjustment note persisted in demo ledger + child pending delta shows in subtree rollup
    await db.settingsDao.setOfflineModeEnabled(true);
    final demo = LocalDemoBackend();
    final connectivity = DemoConnectivityMonitor(initialOnline: false);
    addTearDown(connectivity.dispose);
    final session = WorkspaceSessionStore(db: db, isSupabaseConfigured: false);
    addTearDown(session.dispose);

    await session.enterDemoWorkspace(
      backend: demo,
      demoConnectivity: connectivity,
    );
    final ws = session.activeWorkspace.value!;
    final tree = NodeTreeStore(db: db, orgId: ws.org.id);
    final inv = InventoryStore(db: db, orgId: ws.org.id, nodeTreeStore: tree);
    addTearDown(tree.dispose);
    addTearDown(inv.dispose);

    connectivity.setOnline(true);
    await ws.syncEngine.syncNow();
    connectivity.setOnline(false);

    await ws.inventoryRepository.adjustStock(
      orgId: ws.org.id,
      targetNodeId: LocalDemoBackend.pos2StationId,
      productId: LocalDemoBackend.prodWaterId,
      deltaBase: 7,
      deviceId: ws.deviceId,
      note: 'Found unopened pack behind kiosk',
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));

    tree.selectNode(LocalDemoBackend.whMainId);
    expect(
      inv.subtreePendingDeltasByProduct.value[LocalDemoBackend.prodWaterId],
      7,
    );

    connectivity.setOnline(true);
    await ws.syncEngine.syncNow();
    final ledger = await demo.listLedgerEntries(
      orgId: ws.org.id,
      nodeId: LocalDemoBackend.pos2StationId,
      reason: 'adjustment',
    );
    expect(ledger, isNotEmpty);
    expect(ledger.first.note, 'Found unopened pack behind kiosk');
  });
}

class _MultiPageRemote implements SyncRemoteService {
  @override
  Future<List<SyncEventAck>> pushBatch({
    required String orgId,
    required String deviceId,
    required List<Map<String, dynamic>> events,
  }) async => [
    for (final e in events)
      SyncEventAck(
        idempotencyKey: e['idempotency_key'] as String,
        status: SyncAckStatus.applied,
        serverSyncSeq: 3,
      ),
  ];

  @override
  Future<SyncPullResponse> pullChanges({
    required String orgId,
    required int cursor,
    String? nodeId,
    int limit = 500,
  }) async {
    if (cursor < 2) {
      return const SyncPullResponse(nextCursor: 2, hasMore: true);
    }
    return const SyncPullResponse(
      nextCursor: 3,
      hasMore: false,
      stockBalances: [
        ServerStockBalance(
          orgId: 'org-1',
          nodeId: 'wh-1',
          productId: 'p-1',
          onHandBase: 55,
          syncSeq: 3,
        ),
      ],
    );
  }
}
