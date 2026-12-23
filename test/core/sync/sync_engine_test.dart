import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/services/connectivity_service.dart';
import 'package:genexync/core/services/supabase_sync_service.dart';
import 'package:genexync/core/sync/sync_engine.dart';

// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/models/sync_event.dart';
// import 'package:gx_sync/core/repositories/inventory_repository.dart';
// import 'package:gx_sync/core/services/connectivity_service.dart';
// import 'package:gx_sync/core/services/supabase_sync_service.dart';
// import 'package:gx_sync/core/sync/sync_engine.dart';

class FakeConnectivityMonitor implements ConnectivityMonitor {
  FakeConnectivityMonitor({bool initialOnline = true})
    : _online = initialOnline;

  bool _online;
  final _controller = StreamController<bool>.broadcast();

  void setOnline(bool value) {
    _online = value;
    _controller.add(value);
  }

  @override
  Stream<bool> get onOnlineChanged => _controller.stream;

  @override
  Future<bool> isOnline() async => _online;

  Future<void> dispose() => _controller.close();
}

class FakeSyncRemoteService implements SyncRemoteService {
  Future<List<SyncEventAck>> Function(
    String orgId,
    String deviceId,
    List<Map<String, dynamic>> events,
  )?
  onPush;

  Future<SyncPullResponse> Function(
    String orgId,
    int cursor,
    String? nodeId,
    int limit,
  )?
  onPull;

  int pushCalls = 0;
  int pullCalls = 0;

  @override
  Future<List<SyncEventAck>> pushBatch({
    required String orgId,
    required String deviceId,
    required List<Map<String, dynamic>> events,
  }) async {
    pushCalls++;
    if (onPush != null) {
      return onPush!(orgId, deviceId, events);
    }
    return [
      for (final e in events)
        SyncEventAck(
          idempotencyKey: e['idempotency_key'] as String,
          status: SyncAckStatus.applied,
        ),
    ];
  }

  @override
  Future<SyncPullResponse> pullChanges({
    required String orgId,
    required int cursor,
    String? nodeId,
    int limit = 500,
  }) async {
    pullCalls++;
    if (onPull != null) {
      return onPull!(orgId, cursor, nodeId, limit);
    }
    return SyncPullResponse(nextCursor: cursor, hasMore: false);
  }
}

void main() {
  late AppDatabase db;
  late FakeConnectivityMonitor connectivity;
  late FakeSyncRemoteService remote;
  late InventoryRepository repo;

  const orgId = 'org-1';
  const deviceId = 'dev-pos-1';
  const branch1 = 'branch-1';
  const prodWater = 'prod-water';
  const uomPcs = 'uom-pcs';

  const pos1 = PosTerminal(
    id: 'pos-1',
    orgId: orgId,
    locationNodeId: branch1,
    stockNodeId: branch1,
    code: 'POS-01',
    name: 'Checkout 1',
    isActive: true,
    syncSeq: 1,
  );

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    // Gene - Dec, 6, 2026: enable Offline Mode explicitly for offline SyncEngine suite
    await db.settingsDao.setOfflineModeEnabled(true);
    connectivity = FakeConnectivityMonitor(initialOnline: false);
    remote = FakeSyncRemoteService();
    repo = InventoryRepository(db);

    await db.syncOutboxDao.applyPullPage(
      orgId,
      'all',
      const SyncPullResponse(
        nextCursor: 5,
        hasMore: false,
        products: [
          Product(
            id: prodWater,
            orgId: orgId,
            sku: 'WATER-500',
            name: 'Bottled Water',
            baseUom: 'pcs',
            costMinor: 80,
            priceMinor: 150,
            isActive: true,
            syncSeq: 1,
          ),
        ],
        productUoms: [
          ProductUom(
            id: uomPcs,
            orgId: orgId,
            productId: prodWater,
            uomCode: 'pcs',
            name: 'Bottle',
            multiplierToBase: 1,
            sellPriceMinor: 150,
            isDefaultReceive: false,
            isDefaultSell: true,
            syncSeq: 2,
          ),
        ],
        stockBalances: [
          ServerStockBalance(
            orgId: orgId,
            nodeId: branch1,
            productId: prodWater,
            onHandBase: 50,
            syncSeq: 5,
          ),
        ],
      ),
    );
  });

  tearDown(() async {
    await connectivity.dispose();
    await db.close();
  });

  test('offline sale queues while offline and reconciles with zero double-count on reconnect', () async {
    var serverBalance = 50;
    var serverSeq = 5;

    remote.onPush = (orgId, deviceId, events) async {
      final acks = <SyncEventAck>[];
      for (final e in events) {
        serverBalance -= 4;
        serverSeq++;
        acks.add(
          SyncEventAck(
            idempotencyKey: e['idempotency_key'] as String,
            status: SyncAckStatus.applied,
            serverSyncSeq: serverSeq,
          ),
        );
      }
      return acks;
    };
    remote.onPull = (orgId, cursor, nodeId, limit) async {
      if (cursor >= serverSeq) {
        return SyncPullResponse(nextCursor: cursor, hasMore: false);
      }
      return SyncPullResponse(
        nextCursor: serverSeq,
        hasMore: false,
        stockBalances: [
          ServerStockBalance(
            orgId: orgId,
            nodeId: branch1,
            productId: prodWater,
            onHandBase: serverBalance,
            syncSeq: serverSeq,
          ),
        ],
      );
    };

    final engine = SyncEngine(
      db: db,
      remote: remote,
      connectivity: connectivity,
      orgId: orgId,
      deviceId: deviceId,
      periodicInterval: const Duration(hours: 1),
    );
    await engine.start();

    // Record sale while offline
    await repo.recordPosSale(
      orgId: orgId,
      terminal: pos1,
      deviceId: deviceId,
      lines: const [
        PosSaleLineInput(
          productId: prodWater,
          productUomId: uomPcs,
          inputQty: 4,
        ),
      ],
    );

    final offlineResult = await engine.syncNow();
    expect(offlineResult.skippedOffline, isTrue);
    expect(remote.pushCalls, 0);

    var bal = await db.inventoryDao.getEffectiveBalance(
      orgId,
      branch1,
      prodWater,
    );
    expect(bal.effectiveOnHandBase, 46);
    expect(bal.pendingDeltaBase, -4);

    // Track every emitted balance during reconnect sync -> must NEVER flicker away from 46
    final seenEffective = <int>[];
    final sub = db.inventoryDao.watchEffectiveBalances(orgId, branch1).listen((
      list,
    ) {
      if (list.isNotEmpty) {
        seenEffective.add(list.first.effectiveOnHandBase);
      }
    });

    connectivity.setOnline(true);
    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(remote.pushCalls, 1);
    expect(remote.pullCalls, 1);

    bal = await db.inventoryDao.getEffectiveBalance(orgId, branch1, prodWater);
    expect(bal.serverOnHandBase, 46);
    expect(bal.pendingDeltaBase, 0);
    expect(bal.effectiveOnHandBase, 46);
    expect(seenEffective.every((v) => v == 46), isTrue);

    await sub.cancel();
    await engine.dispose();
  });

  test('partial batch rejection rolls back rejected event without blocking applied peer', () async {
    connectivity.setOnline(true);

    final key1 = await repo.receiveStock(
      orgId: orgId,
      targetNodeId: branch1,
      deviceId: deviceId,
      lines: const [MovementLineInput(productId: prodWater, inputQty: 10)],
    );
    final key2 = await repo.directTransfer(
      orgId: orgId,
      fromNodeId: branch1,
      toNodeId: 'pos-2',
      deviceId: deviceId,
      lines: const [MovementLineInput(productId: prodWater, inputQty: 999)],
    );

    remote.onPush = (_, _, events) async => [
      SyncEventAck(
        idempotencyKey: key1,
        status: SyncAckStatus.applied,
        serverSyncSeq: 6,
      ),
      SyncEventAck(
        idempotencyKey: key2,
        status: SyncAckStatus.rejected,
        errorMessage: 'INSUFFICIENT_STOCK',
      ),
    ];
    remote.onPull = (_, _, _, _) async => const SyncPullResponse(
      nextCursor: 6,
      hasMore: false,
      stockBalances: [
        ServerStockBalance(
          orgId: orgId,
          nodeId: branch1,
          productId: prodWater,
          onHandBase: 60,
          syncSeq: 6,
        ),
      ],
    );

    final engine = SyncEngine(
      db: db,
      remote: remote,
      connectivity: connectivity,
      orgId: orgId,
      deviceId: deviceId,
    );

    final result = await engine.syncNow();
    expect(result.appliedCount, 1);
    expect(result.rejectedCount, 1);

    final bal = await db.inventoryDao.getEffectiveBalance(
      orgId,
      branch1,
      prodWater,
    );
    expect(bal.effectiveOnHandBase, 60);
    expect(bal.pendingDeltaBase, 0);

    final failed = await db.syncOutboxDao.watchFailedEvents(orgId).first;
    expect(failed.map((r) => r.idempotencyKey), [key2]);
    await engine.dispose();
  });

  test('transient push error schedules exponential backoff retry without losing outbox row', () async {
    connectivity.setOnline(true);
    await repo.adjustStock(
      orgId: orgId,
      targetNodeId: branch1,
      productId: prodWater,
      deltaBase: 5,
      deviceId: deviceId,
    );

    remote.onPush = (_, _, _) async => throw Exception('Network timeout');

    var fakeNow = DateTime.utc(2026, 12, 6, 12, 0, 0);
    final engine = SyncEngine(
      db: db,
      remote: remote,
      connectivity: connectivity,
      orgId: orgId,
      deviceId: deviceId,
      clock: () => fakeNow,
    );

    final res = await engine.syncNow();
    expect(res.errorMessage, contains('Network timeout'));
    expect(await db.syncOutboxDao.watchPendingCount(orgId).first, 1);

    // 1 second later still backed off -> zero push calls
    fakeNow = fakeNow.add(const Duration(seconds: 1));
    await engine.syncNow();
    expect(remote.pushCalls, 1);

    // 2 seconds later eligible again
    fakeNow = fakeNow.add(const Duration(seconds: 2));
    remote.onPush = null;
    await engine.syncNow();
    expect(remote.pushCalls, 2);
    expect(await db.syncOutboxDao.watchPendingCount(orgId).first, 0);

    await engine.dispose();
  });

  test(
    'multi-page pull loops until hasMore is false and saves final cursor',
    () async {
      connectivity.setOnline(true);

      remote.onPull = (_, cursor, _, _) async {
        if (cursor == 5) {
          return const SyncPullResponse(
            nextCursor: 8,
            hasMore: true,
            stockBalances: [
              ServerStockBalance(
                orgId: orgId,
                nodeId: branch1,
                productId: prodWater,
                onHandBase: 55,
                syncSeq: 8,
              ),
            ],
          );
        }
        return const SyncPullResponse(
          nextCursor: 12,
          hasMore: false,
          stockBalances: [
            ServerStockBalance(
              orgId: orgId,
              nodeId: branch1,
              productId: prodWater,
              onHandBase: 62,
              syncSeq: 12,
            ),
          ],
        );
      };

      final engine = SyncEngine(
        db: db,
        remote: remote,
        connectivity: connectivity,
        orgId: orgId,
        deviceId: deviceId,
      );

      final res = await engine.syncNow();
      expect(res.pulledPages, 2);
      expect(remote.pullCalls, 2);
      expect(await db.syncOutboxDao.getCursor(orgId, 'all'), 12);

      final bal = await db.inventoryDao.getEffectiveBalance(
        orgId,
        branch1,
        prodWater,
      );
      expect(bal.serverOnHandBase, 62);
      await engine.dispose();
    },
  );
}
