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
import 'package:genexync/core/state/settings_store.dart';
import 'package:genexync/core/sync/sync_engine.dart';
import 'package:material_ui/material_ui.dart';

// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/models/sync_event.dart';
// import 'package:gx_sync/core/repositories/inventory_repository.dart';
// import 'package:gx_sync/core/services/connectivity_service.dart';
// import 'package:gx_sync/core/services/supabase_sync_service.dart';
// import 'package:gx_sync/core/state/settings_store.dart';
// import 'package:gx_sync/core/sync/sync_engine.dart';

class _ToggleConnectivity implements ConnectivityMonitor {
  _ToggleConnectivity(this._online);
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

class _FakeRemote implements SyncRemoteService {
  int pushCalls = 0;
  int pullCalls = 0;
  bool rejectNextPush = false;
  int serverBalance = 100;
  int serverSeq = 10;

  @override
  Future<List<SyncEventAck>> pushBatch({
    required String orgId,
    required String deviceId,
    required List<Map<String, dynamic>> events,
  }) async {
    pushCalls++;
    if (rejectNextPush) {
      rejectNextPush = false;
      return [
        for (final e in events)
          SyncEventAck(
            idempotencyKey: e['idempotency_key'] as String,
            status: SyncAckStatus.rejected,
            errorCode: 'P0001',
            errorMessage: 'INSUFFICIENT_STOCK',
          ),
      ];
    }
    for (final _ in events) {
      serverBalance -= 2;
      serverSeq++;
    }
    return [
      for (final e in events)
        SyncEventAck(
          idempotencyKey: e['idempotency_key'] as String,
          status: SyncAckStatus.applied,
          serverSyncSeq: serverSeq,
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
    return SyncPullResponse(
      nextCursor: serverSeq,
      hasMore: false,
      stockBalances: [
        ServerStockBalance(
          orgId: orgId,
          nodeId: 'branch-1',
          productId: 'prod-water',
          onHandBase: serverBalance,
          syncSeq: serverSeq,
        ),
      ],
    );
  }
}

void main() {
  late AppDatabase db;
  late _ToggleConnectivity connectivity;
  late _FakeRemote remote;
  late SyncEngine engine;
  late InventoryRepository repo;
  late SettingsStore settingsStore;

  const orgId = 'org-1';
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
    connectivity = _ToggleConnectivity(true);
    remote = _FakeRemote();
    engine = SyncEngine(
      db: db,
      remote: remote,
      connectivity: connectivity,
      orgId: orgId,
      deviceId: 'dev-1',
      periodicInterval: const Duration(hours: 1),
    );
    repo = InventoryRepository(
      db,
      remote: remote,
      connectivity: connectivity,
      onOnlineWriteCommitted: () => engine.pullNow(),
    );
    settingsStore = SettingsStore(db: db, orgId: orgId, syncEngine: engine);

    await db.syncOutboxDao.applyPullPage(
      orgId,
      'all',
      const SyncPullResponse(
        nextCursor: 10,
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
            onHandBase: 100,
            syncSeq: 10,
          ),
        ],
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));
  });

  tearDown(() async {
    await settingsStore.dispose();
    await engine.dispose();
    await connectivity.dispose();
    await db.close();
  });

  test(
    'Offline Mode defaults to false (Online-Only) on a fresh device',
    () async {
      expect(settingsStore.offlineModeEnabled.value, isFalse);
      expect(await db.settingsDao.getOfflineModeEnabled(), isFalse);
    },
  );

  test(
    'Online-Only mode blocks writes when offline without queueing locally',
    () async {
      connectivity.setOnline(false);

      await expectLater(
        repo.recordPosSale(
          orgId: orgId,
          terminal: pos1,
          deviceId: 'dev-1',
          lines: const [
            PosSaleLineInput(
              productId: prodWater,
              productUomId: uomPcs,
              inputQty: 2,
            ),
          ],
        ),
        throwsA(isA<OfflineModeDisabledException>()),
      );

      expect(remote.pushCalls, 0);
      expect(await db.syncOutboxDao.countPending(orgId: orgId), 0);
      final bal = await db.inventoryDao.getEffectiveBalance(
        orgId,
        branch1,
        prodWater,
      );
      expect(bal.effectiveOnHandBase, 100);
    },
  );

  test('Online-Only mode pushes directly to Supabase when online and pulls updated balance', () async {
    connectivity.setOnline(true);

    await repo.recordPosSale(
      orgId: orgId,
      terminal: pos1,
      deviceId: 'dev-1',
      lines: const [
        PosSaleLineInput(
          productId: prodWater,
          productUomId: uomPcs,
          inputQty: 2,
        ),
      ],
    );

    expect(remote.pushCalls, 1);
    expect(remote.pullCalls, 1);
    expect(await db.syncOutboxDao.countPending(orgId: orgId), 0);

    final bal = await db.inventoryDao.getEffectiveBalance(
      orgId,
      branch1,
      prodWater,
    );
    expect(bal.serverOnHandBase, 98);
    expect(bal.pendingDeltaBase, 0);
    expect(bal.effectiveOnHandBase, 98);
  });

  test('Online-Only mode throws RemoteWriteRejectedException immediately on server rejection', () async {
    connectivity.setOnline(true);
    remote.rejectNextPush = true;

    await expectLater(
      repo.directTransfer(
        orgId: orgId,
        fromNodeId: branch1,
        toNodeId: 'pos-2',
        deviceId: 'dev-1',
        lines: const [MovementLineInput(productId: prodWater, inputQty: 500)],
      ),
      throwsA(isA<RemoteWriteRejectedException>()),
    );

    expect(await db.syncOutboxDao.countPending(orgId: orgId), 0);
  });

  test('disabling Offline Mode blocks while unsynced events are offline, then flushes and disables once online', () async {
    // Enable Offline Mode and record an offline sale
    await settingsStore.setOfflineModeEnabled(true);
    expect(settingsStore.offlineModeEnabled.value, isTrue);

    connectivity.setOnline(false);
    await repo.recordPosSale(
      orgId: orgId,
      terminal: pos1,
      deviceId: 'dev-1',
      lines: const [
        PosSaleLineInput(
          productId: prodWater,
          productUomId: uomPcs,
          inputQty: 2,
        ),
      ],
    );
    expect(await db.syncOutboxDao.countPending(orgId: orgId), 1);

    // Trying to turn Offline Mode OFF while offline with 1 pending event must fail safely
    await expectLater(
      settingsStore.setOfflineModeEnabled(false),
      throwsA(isA<PendingSyncEventsException>()),
    );
    expect(settingsStore.offlineModeEnabled.value, isTrue);

    // Reconnect -> turning Offline Mode OFF auto-flushes outbox and succeeds
    connectivity.setOnline(true);
    await settingsStore.setOfflineModeEnabled(false);

    expect(settingsStore.offlineModeEnabled.value, isFalse);
    expect(await db.syncOutboxDao.countPending(orgId: orgId), 0);
    expect(remote.pushCalls, 1);
  });

  // Gene - Dec, 6, 2026: verify ThemeMode persists cleanly across SettingsDao and SettingsStore
  test(
    'themeMode defaults to system and persists light/dark changes',
    () async {
      expect(settingsStore.themeMode.value, ThemeMode.system);
      expect(await db.settingsDao.getThemeModeName(), 'system');

      await settingsStore.setThemeMode(ThemeMode.dark);
      expect(settingsStore.themeMode.value, ThemeMode.dark);
      expect(await db.settingsDao.getThemeModeName(), 'dark');

      await settingsStore.setThemeMode(ThemeMode.light);
      expect(settingsStore.themeMode.value, ThemeMode.light);
      expect(await db.settingsDao.getThemeModeName(), 'light');
    },
  );
}
