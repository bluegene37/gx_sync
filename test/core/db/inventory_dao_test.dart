import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/inventory_balance.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/sync_event.dart';

// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/models/inventory_balance.dart';
// import 'package:gx_sync/core/models/pos_sale.dart';
// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/models/sync_event.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  const orgId = 'org-1';
  const whMain = 'wh-main';
  const deptRetail = 'dept-retail';
  const prodWater = 'prod-water';
  const uomPcs = 'uom-pcs';
  const uomCase = 'uom-case24';

  Future<void> seedCatalogAndBalances() async {
    await db.syncOutboxDao.applyPullPage(
      orgId,
      'all',
      const SyncPullResponse(
        nextCursor: 10,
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
            id: deptRetail,
            orgId: orgId,
            parentId: whMain,
            nodeType: StockNodeType.department,
            code: 'DEPT_RETAIL',
            name: 'Retail Floor',
            isSystem: false,
            allowNegativeStock: false,
            isActive: true,
            syncSeq: 2,
          ),
        ],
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
            syncSeq: 3,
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
            syncSeq: 4,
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
            syncSeq: 5,
          ),
        ],
        productBarcodes: [
          ProductBarcode(
            id: 'bc-1',
            orgId: orgId,
            productId: prodWater,
            productUomId: uomPcs,
            barcode: '480000100001',
            syncSeq: 6,
          ),
          ProductBarcode(
            id: 'bc-2',
            orgId: orgId,
            productId: prodWater,
            productUomId: uomCase,
            barcode: '480000100024',
            syncSeq: 7,
          ),
        ],
        stockBalances: [
          ServerStockBalance(
            orgId: orgId,
            nodeId: deptRetail,
            productId: prodWater,
            onHandBase: 50,
            syncSeq: 10,
          ),
        ],
      ),
    );
  }

  test('CatalogDao resolves barcode with exact pack UOM multiplier', () async {
    await seedCatalogAndBalances();

    final caseItem = await db.catalogDao.resolveBarcode(orgId, '480000100024');
    expect(caseItem, isNotNull);
    expect(caseItem!.product.sku, 'WATER-500');
    expect(caseItem.uom.uomCode, 'case24');
    expect(caseItem.uom.multiplierToBase, 24);
    expect(caseItem.effectiveUnitPriceMinor, 3200);

    final missing = await db.catalogDao.resolveBarcode(orgId, '999999');
    expect(missing, isNull);
  });

  test('InventoryDao computes server + local pending deltas and reconciles cleanly', () async {
    await seedCatalogAndBalances();

    final now = DateTime.utc(2026, 12, 6, 9, 0);
    // Initial server balance on deptRetail is 50
    var bal = await db.inventoryDao.getEffectiveBalance(
      orgId,
      deptRetail,
      prodWater,
    );
    expect(bal.effectiveOnHandBase, 50);

    // Enqueue offline POS sale (-3 pcs)
    await db.syncOutboxDao.enqueueEvent(
      PosSaleEvent(
        idempotencyKey: 'idem-sale-1',
        orgId: orgId,
        deviceId: 'dev-1',
        occurredAt: now,
        saleId: 'sale-1',
        posTerminalId: 'pos-1',
        locationNodeId: deptRetail,
        stockNodeId: deptRetail,
        receiptNo: 'R-001',
        totalMinor: 450,
        lines: const [
          PosSaleLine(
            productId: prodWater,
            productUomId: uomPcs,
            inputQty: 3,
            qtyBase: 3,
            unitPriceMinor: 150,
            lineTotalMinor: 450,
          ),
        ],
      ),
      createdAt: now,
    );

    bal = await db.inventoryDao.getEffectiveBalance(
      orgId,
      deptRetail,
      prodWater,
    );
    expect(bal.serverOnHandBase, 50);
    expect(bal.pendingDeltaBase, -3);
    expect(bal.effectiveOnHandBase, 47);

    // Enqueue offline receive on whMain (which had no server_stock_balances row yet)
    await db.syncOutboxDao.enqueueEvent(
      ReceiveStockEvent(
        idempotencyKey: 'idem-recv-1',
        orgId: orgId,
        deviceId: 'dev-1',
        occurredAt: now,
        targetNodeId: whMain,
        lines: const [
          MovementLinePayload(
            productId: prodWater,
            inputUomId: uomCase,
            inputQty: 2,
            qtyBase: 48,
          ),
        ],
      ),
      createdAt: now.add(const Duration(seconds: 1)),
    );

    final whList = await db.inventoryDao
        .watchEffectiveBalances(orgId, whMain)
        .first;
    expect(whList, [
      const EffectiveBalance(
        orgId: orgId,
        nodeId: whMain,
        productId: prodWater,
        serverOnHandBase: 0,
        pendingDeltaBase: 48,
      ),
    ]);

    // Apply ack: sale applied, receive rejected -> both pending deltas cleared
    await db.syncOutboxDao.applyPushAcks(const [
      SyncEventAck(
        idempotencyKey: 'idem-sale-1',
        status: SyncAckStatus.applied,
        serverSyncSeq: 11,
      ),
      SyncEventAck(
        idempotencyKey: 'idem-recv-1',
        status: SyncAckStatus.rejected,
        errorMessage: 'FORBIDDEN',
      ),
    ]);

    // Apply server pull showing authoritative balance 47
    await db.syncOutboxDao.applyPullPage(
      orgId,
      'all',
      const SyncPullResponse(
        nextCursor: 11,
        hasMore: false,
        stockBalances: [
          ServerStockBalance(
            orgId: orgId,
            nodeId: deptRetail,
            productId: prodWater,
            onHandBase: 47,
            syncSeq: 11,
          ),
        ],
      ),
    );

    bal = await db.inventoryDao.getEffectiveBalance(
      orgId,
      deptRetail,
      prodWater,
    );
    expect(bal.serverOnHandBase, 47);
    expect(bal.pendingDeltaBase, 0);
    expect(bal.effectiveOnHandBase, 47);

    // Rejected receive rolled back cleanly (whMain back to 0)
    final whBal = await db.inventoryDao.getEffectiveBalance(
      orgId,
      whMain,
      prodWater,
    );
    expect(whBal.effectiveOnHandBase, 0);

    final failed = await db.syncOutboxDao.watchFailedEvents(orgId).first;
    expect(failed.map((e) => e.idempotencyKey), ['idem-recv-1']);
    expect(failed.first.errorMessage, 'FORBIDDEN');
    expect(await db.syncOutboxDao.getCursor(orgId, 'all'), 11);
  });

  test(
    'SyncOutboxDao applies exponential backoff on transient failures',
    () async {
      final t0 = DateTime.utc(2026, 12, 6, 10, 0, 0);
      await db.syncOutboxDao.enqueueEvent(
        StockAdjustmentEvent(
          idempotencyKey: 'idem-adj-1',
          orgId: orgId,
          deviceId: 'dev-1',
          occurredAt: t0,
          targetNodeId: whMain,
          productId: prodWater,
          deltaBase: 5,
        ),
        createdAt: t0,
      );

      await db.syncOutboxDao.markBatchRetry(
        ['idem-adj-1'],
        errorMessage: 'SocketException',
        now: t0,
      );

      // Not eligible 1s later (backoff is 2s on retry 1)
      var due = await db.syncOutboxDao.fetchPendingBatch(
        orgId,
        now: t0.add(const Duration(seconds: 1)),
      );
      expect(due, isEmpty);

      // Eligible 2s later
      due = await db.syncOutboxDao.fetchPendingBatch(
        orgId,
        now: t0.add(const Duration(seconds: 2)),
      );
      expect(due, hasLength(1));
      expect(due.first.retryCount, 1);
    },
  );
}
