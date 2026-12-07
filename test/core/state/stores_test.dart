import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/inventory_balance.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/repositories/catalog_repository.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/services/connectivity_service.dart';
import 'package:genexync/core/services/supabase_sync_service.dart';
import 'package:genexync/core/state/catalog_store.dart';
import 'package:genexync/core/state/inventory_store.dart';
import 'package:genexync/core/state/node_tree_store.dart';
import 'package:genexync/core/state/sync_status_store.dart';
import 'package:genexync/core/sync/sync_engine.dart';
// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/models/inventory_balance.dart';
// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/models/sync_event.dart';
// import 'package:gx_sync/core/repositories/catalog_repository.dart';
// import 'package:gx_sync/core/repositories/inventory_repository.dart';
// import 'package:gx_sync/core/services/connectivity_service.dart';
// import 'package:gx_sync/core/services/supabase_sync_service.dart';
// import 'package:gx_sync/core/state/catalog_store.dart';
// import 'package:gx_sync/core/state/inventory_store.dart';
// import 'package:gx_sync/core/state/node_tree_store.dart';
// import 'package:gx_sync/core/state/sync_status_store.dart';
// import 'package:gx_sync/core/sync/sync_engine.dart';

class _StubConnectivity implements ConnectivityMonitor {
  _StubConnectivity(this._online);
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

class _StubRemote implements SyncRemoteService {
  @override
  Future<List<SyncEventAck>> pushBatch({
    required String orgId,
    required String deviceId,
    required List<Map<String, dynamic>> events,
  }) async =>
      [
        for (final e in events)
          SyncEventAck(
            idempotencyKey: e['idempotency_key'] as String,
            status: SyncAckStatus.applied,
          ),
      ];

  @override
  Future<SyncPullResponse> pullChanges({
    required String orgId,
    required int cursor,
    String? nodeId,
    int limit = 500,
  }) async =>
      SyncPullResponse(nextCursor: cursor, hasMore: false);
}

void main() {
  late AppDatabase db;
  late _StubConnectivity connectivity;
  late SyncEngine engine;
  late InventoryRepository inventoryRepo;
  late CatalogRepository catalogRepo;
  late NodeTreeStore nodeTreeStore;
  late InventoryStore inventoryStore;
  late SyncStatusStore syncStatusStore;
  late CatalogStore catalogStore;

  const orgId = 'org-1';
  const whMain = 'wh-main';
  const subWh = 'sub-north';
  const branch1 = 'branch-1';
  const pos2Station = 'pos2-station';
  const prodWater = 'prod-water';
  const uomPcs = 'uom-pcs';

  const pos1Shared = PosTerminal(
    id: 'pos-1',
    orgId: orgId,
    locationNodeId: branch1,
    stockNodeId: branch1,
    code: 'POS-01',
    name: 'Lane 1 (Shared)',
    isActive: true,
    syncSeq: 10,
  );
  const pos2Dedicated = PosTerminal(
    id: 'pos-2',
    orgId: orgId,
    locationNodeId: branch1,
    stockNodeId: pos2Station,
    code: 'POS-02',
    name: 'Kiosk 2 (Dedicated)',
    isActive: true,
    syncSeq: 11,
  );

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    // Gene - Dec, 6, 2026: enable Offline Mode explicitly for offline store tests
    await db.settingsDao.setOfflineModeEnabled(true);
    connectivity = _StubConnectivity(false);
    engine = SyncEngine(
      db: db,
      remote: _StubRemote(),
      connectivity: connectivity,
      orgId: orgId,
      deviceId: 'dev-1',
      periodicInterval: const Duration(hours: 1),
    );
    catalogRepo = CatalogRepository(db);
    inventoryRepo = InventoryRepository(db);

    await db.syncOutboxDao.applyPullPage(
      orgId,
      'all',
      const SyncPullResponse(
        nextCursor: 30,
        hasMore: false,
        stockNodes: [
          StockNode(
            id: 'sys-cust',
            orgId: orgId,
            parentId: null,
            nodeType: StockNodeType.customer,
            code: 'SYS_CUSTOMER',
            name: 'Customers',
            isSystem: true,
            allowNegativeStock: true,
            isActive: true,
            syncSeq: 1,
          ),
          StockNode(
            id: whMain,
            orgId: orgId,
            parentId: null,
            nodeType: StockNodeType.warehouse,
            code: 'WH_MAIN',
            name: 'Main Warehouse',
            isSystem: false,
            allowNegativeStock: false,
            isActive: true,
            syncSeq: 2,
          ),
          StockNode(
            id: subWh,
            orgId: orgId,
            parentId: whMain,
            nodeType: StockNodeType.subWarehouse,
            code: 'SUB_NORTH',
            name: 'North Sub-Warehouse',
            isSystem: false,
            allowNegativeStock: false,
            isActive: true,
            syncSeq: 3,
          ),
          StockNode(
            id: branch1,
            orgId: orgId,
            parentId: subWh,
            nodeType: StockNodeType.location,
            code: 'BR_1',
            name: 'Branch 1',
            isSystem: false,
            allowNegativeStock: false,
            isActive: true,
            syncSeq: 4,
          ),
          StockNode(
            id: pos2Station,
            orgId: orgId,
            parentId: branch1,
            nodeType: StockNodeType.posStation,
            code: 'POS2_STOCK',
            name: 'Kiosk 2 Stock',
            isSystem: false,
            allowNegativeStock: false,
            isActive: true,
            syncSeq: 5,
          ),
        ],
        posTerminals: [pos1Shared, pos2Dedicated],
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
            syncSeq: 6,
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
            syncSeq: 7,
          ),
        ],
        productBarcodes: [
          ProductBarcode(
            id: 'bc-1',
            orgId: orgId,
            productId: prodWater,
            productUomId: uomPcs,
            barcode: '480000100001',
            syncSeq: 8,
          ),
        ],
        stockBalances: [
          ServerStockBalance(
            orgId: orgId,
            nodeId: whMain,
            productId: prodWater,
            onHandBase: 200,
            syncSeq: 20,
          ),
          ServerStockBalance(
            orgId: orgId,
            nodeId: subWh,
            productId: prodWater,
            onHandBase: 50,
            syncSeq: 21,
          ),
          ServerStockBalance(
            orgId: orgId,
            nodeId: branch1,
            productId: prodWater,
            onHandBase: 30,
            syncSeq: 22,
          ),
          ServerStockBalance(
            orgId: orgId,
            nodeId: pos2Station,
            productId: prodWater,
            onHandBase: 10,
            syncSeq: 23,
          ),
        ],
        stockDiscrepancies: [
          StockDiscrepancy(
            id: 'disc-1',
            orgId: orgId,
            nodeId: pos2Station,
            productId: prodWater,
            discrepancyType: DiscrepancyType.negativeStock,
            expectedBase: 0,
            actualBase: -2,
            varianceBase: -2,
            status: 'open',
            syncSeq: 24,
          ),
        ],
      ),
    );

    nodeTreeStore = NodeTreeStore(db: db, orgId: orgId);
    inventoryStore = InventoryStore(
      db: db,
      orgId: orgId,
      nodeTreeStore: nodeTreeStore,
    );
    syncStatusStore = SyncStatusStore(
      db: db,
      engine: engine,
      orgId: orgId,
    );
    catalogStore = CatalogStore(
      catalogRepository: catalogRepo,
      orgId: orgId,
    );

    await Future<void>.delayed(const Duration(milliseconds: 50));
  });

  tearDown(() async {
    await nodeTreeStore.dispose();
    await inventoryStore.dispose();
    await syncStatusStore.dispose();
    await catalogStore.dispose();
    await engine.dispose();
    await connectivity.dispose();
    await db.close();
  });

  test('NodeTreeStore builds physical hierarchy and resolves hybrid activeStockNodeId', () {
    expect(nodeTreeStore.physicalNodes.value, hasLength(4));
    expect(nodeTreeStore.rootNodes.value.map((n) => n.id), [whMain]);

    nodeTreeStore.selectTerminal(pos1Shared.id);
    expect(nodeTreeStore.activeStockNodeId.value, branch1);

    nodeTreeStore.selectTerminal(pos2Dedicated.id);
    expect(nodeTreeStore.activeStockNodeId.value, pos2Station);
  });

  test('InventoryStore computes warehouse subtree rollup and reacts live to offline POS sales', () async {
    // Select Main Warehouse -> subtree rollup = 200 + 50 + 30 + 10 = 290
    nodeTreeStore.selectNode(whMain);
    expect(inventoryStore.subtreeTotalsByProduct.value[prodWater], 290);
    expect(inventoryStore.openDiscrepancyCount.value, 1);

    // Select POS 2 (dedicated) and ring up an offline sale of 3 bottles
    nodeTreeStore.selectTerminal(pos2Dedicated.id);
    expect(
      inventoryStore.balancesForActiveNode.value.first.effectiveOnHandBase,
      10,
    );

    await inventoryRepo.recordPosSale(
      orgId: orgId,
      terminal: pos2Dedicated,
      deviceId: 'dev-1',
      lines: const [
        PosSaleLineInput(
          productId: prodWater,
          productUomId: uomPcs,
          inputQty: 3,
        ),
      ],
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(
      inventoryStore.balancesForActiveNode.value.first.effectiveOnHandBase,
      7,
    );

    // Main Warehouse rollup drops automatically 290 -> 287
    nodeTreeStore.selectNode(whMain);
    expect(inventoryStore.subtreeTotalsByProduct.value[prodWater], 287);
  });

  test('SyncStatusStore tracks pendingCount from 0 -> 1 -> 0 across offline write and syncNow', () async {
    expect(syncStatusStore.pendingCount.value, 0);

    await inventoryRepo.adjustStock(
      orgId: orgId,
      targetNodeId: whMain,
      productId: prodWater,
      deltaBase: 5,
      deviceId: 'dev-1',
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(syncStatusStore.pendingCount.value, 1);
    expect(syncStatusStore.hasPendingChanges.value, isTrue);

    connectivity.setOnline(true);
    await syncStatusStore.syncNow();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(syncStatusStore.pendingCount.value, 0);
    expect(syncStatusStore.hasPendingChanges.value, isFalse);
    expect(syncStatusStore.lastSyncedAt.value, isNotNull);
  });

  test('CatalogStore filters products by SKU/name and resolves barcodes offline', () async {
    catalogStore.searchQuery.value = 'water';
    expect(catalogStore.filteredProducts.value, hasLength(1));

    catalogStore.searchQuery.value = 'soda';
    expect(catalogStore.filteredProducts.value, isEmpty);

    final item = await catalogStore.resolveBarcode('480000100001');
    expect(item, isNotNull);
    expect(item!.product.id, prodWater);
  });
}
