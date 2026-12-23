import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/repositories/catalog_repository.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';

// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/models/sync_event.dart';
// import 'package:gx_sync/core/repositories/catalog_repository.dart';
// import 'package:gx_sync/core/repositories/inventory_repository.dart';

void main() {
  late AppDatabase db;
  late CatalogRepository catalogRepo;
  late InventoryRepository inventoryRepo;
  var mutationHookCount = 0;

  const orgId = 'org-1';
  const whMain = 'wh-main';
  const subWh = 'sub-north';
  const branch1 = 'branch-1';
  const pos2Station = 'pos2-station';
  const prodWater = 'prod-water';
  const uomPcs = 'uom-pcs';
  const uomCase = 'uom-case24';

  const pos1Shared = PosTerminal(
    id: 'pos-1',
    orgId: orgId,
    locationNodeId: branch1,
    stockNodeId: branch1,
    code: 'POS-01',
    name: 'Checkout 1 (Shared)',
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
    mutationHookCount = 0;
    db = AppDatabase.forTesting(NativeDatabase.memory());
    // Gene - Dec, 6, 2026: opt into Offline Mode explicitly since device default is Online-Only
    await db.settingsDao.setOfflineModeEnabled(true);
    catalogRepo = CatalogRepository(db);
    inventoryRepo = InventoryRepository(
      db,
      onLocalMutation: () => mutationHookCount++,
    );

    await db.syncOutboxDao.applyPullPage(
      orgId,
      'all',
      const SyncPullResponse(
        nextCursor: 20,
        hasMore: false,
        stockNodes: [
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
            syncSeq: 1,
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
            syncSeq: 2,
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
            syncSeq: 3,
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
            syncSeq: 4,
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
            syncSeq: 5,
          ),
        ],
        productUoms: [
          ProductUom(
            id: uomPcs,
            orgId: orgId,
            productId: prodWater,
            uomCode: 'pcs',
            name: 'Single Bottle',
            multiplierToBase: 1,
            sellPriceMinor: 150,
            isDefaultReceive: false,
            isDefaultSell: true,
            syncSeq: 6,
          ),
          ProductUom(
            id: uomCase,
            orgId: orgId,
            productId: prodWater,
            uomCode: 'case24',
            name: 'Case of 24',
            multiplierToBase: 24,
            sellPriceMinor: 3200,
            isDefaultReceive: true,
            isDefaultSell: false,
            syncSeq: 7,
          ),
        ],
        stockBalances: [
          ServerStockBalance(
            orgId: orgId,
            nodeId: branch1,
            productId: prodWater,
            onHandBase: 100,
            syncSeq: 20,
          ),
        ],
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('CatalogRepository traverses warehouse -> sub-warehouse -> branch -> POS subtree', () async {
    final ids = await catalogRepo.getNodeSubtreeIds(orgId, whMain);
    expect(ids, {whMain, subWh, branch1, pos2Station});

    final subIds = await catalogRepo.getNodeSubtreeIds(orgId, branch1);
    expect(subIds, {branch1, pos2Station});
  });

  test(
    'receiveStock converts pack UOM multiplier to base units and triggers hook',
    () async {
      await inventoryRepo.receiveStock(
        orgId: orgId,
        targetNodeId: whMain,
        deviceId: 'dev-wh',
        lines: const [
          MovementLineInput(productId: prodWater, uomId: uomCase, inputQty: 2),
        ],
      );

      final bal = await db.inventoryDao.getEffectiveBalance(
        orgId,
        whMain,
        prodWater,
      );
      expect(bal.effectiveOnHandBase, 48);
      expect(mutationHookCount, 1);
    },
  );

  test(
    'hybrid POS sales deduct shared vs dedicated nodes independently',
    () async {
      // Load 20 pcs from Branch 1 -> POS 2 dedicated station
      await inventoryRepo.directTransfer(
        orgId: orgId,
        fromNodeId: branch1,
        toNodeId: pos2Station,
        deviceId: 'dev-mgr',
        lines: const [MovementLineInput(productId: prodWater, inputQty: 20)],
      );

      // POS 1 (shared pool) sells 4 single bottles -> Branch 1 drops 80 -> 76
      final sale1 = await inventoryRepo.recordPosSale(
        orgId: orgId,
        terminal: pos1Shared,
        deviceId: 'dev-pos-1',
        lines: const [
          PosSaleLineInput(
            productId: prodWater,
            productUomId: uomPcs,
            inputQty: 4,
          ),
        ],
      );
      expect(sale1.totalMinor, 600);
      expect(sale1.stockNodeId, branch1);

      // POS 2 (dedicated station) sells 1 case (24 pcs) offline -> POS 2 goes 20 -> -4, Branch 1 untouched at 76
      final sale2 = await inventoryRepo.recordPosSale(
        orgId: orgId,
        terminal: pos2Dedicated,
        deviceId: 'dev-pos-2',
        lines: const [
          PosSaleLineInput(
            productId: prodWater,
            productUomId: uomCase,
            inputQty: 1,
          ),
        ],
      );
      expect(sale2.totalMinor, 3200);
      expect(sale2.stockNodeId, pos2Station);

      final branchBal = await db.inventoryDao.getEffectiveBalance(
        orgId,
        branch1,
        prodWater,
      );
      final pos2Bal = await db.inventoryDao.getEffectiveBalance(
        orgId,
        pos2Station,
        prodWater,
      );

      expect(branchBal.effectiveOnHandBase, 76);
      expect(pos2Bal.effectiveOnHandBase, -4);

      final localSales = await db.transferDao.watchLocalSales(orgId).first;
      expect(localSales, hasLength(2));
    },
  );

  test('damaged POS return does not inflate sellable POS stock', () async {
    await inventoryRepo.recordPosReturn(
      orgId: orgId,
      terminal: pos1Shared,
      deviceId: 'dev-pos-1',
      originalSaleId: 'sale-prev',
      lines: const [
        PosReturnLineInput(
          productId: prodWater,
          productUomId: uomPcs,
          inputQty: 2,
          isDamaged: false,
        ),
        PosReturnLineInput(
          productId: prodWater,
          productUomId: uomPcs,
          inputQty: 3,
          isDamaged: true,
        ),
      ],
    );

    final branchBal = await db.inventoryDao.getEffectiveBalance(
      orgId,
      branch1,
      prodWater,
    );
    expect(branchBal.effectiveOnHandBase, 102);
  });

  test(
    'rejects invalid quantities or self-transfers without writing to outbox',
    () async {
      await expectLater(
        inventoryRepo.receiveStock(
          orgId: orgId,
          targetNodeId: whMain,
          deviceId: 'dev-1',
          lines: const [MovementLineInput(productId: prodWater, inputQty: 0)],
        ),
        throwsArgumentError,
      );

      await expectLater(
        inventoryRepo.directTransfer(
          orgId: orgId,
          fromNodeId: branch1,
          toNodeId: branch1,
          deviceId: 'dev-1',
          lines: const [MovementLineInput(productId: prodWater, inputQty: 5)],
        ),
        throwsArgumentError,
      );

      expect(await db.syncOutboxDao.watchPendingCount(orgId).first, 0);
    },
  );
}
