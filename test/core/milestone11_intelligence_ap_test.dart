// Gene - Dec, 30, 2026: Milestone 11 TDD core tests for ABC intelligence, velocity/stockout, auto-replenishment, and 3-way AP
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/analytics_models.dart';
import 'package:genexync/core/models/ap_audit_models.dart';
import 'package:genexync/core/models/inventory_balance.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/models/warehouse_ops.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/services/auto_replenishment_planner.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/services/report_export_service.dart';
import 'package:genexync/core/state/ap_audit_store.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/core/sync/sync_engine.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('Milestone 11 Inventory Intelligence & Forecasting', () {
    test('assigns ABC Pareto tiers, integer velocity, days of supply, and dead-stock parity across demo & Drift', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final demo = LocalDemoBackend();
      final conn = DemoConnectivityMonitor(initialOnline: true);
      addTearDown(conn.dispose);

      final engine = SyncEngine(
        db: db,
        remote: demo,
        connectivity: conn,
        orgId: LocalDemoBackend.demoOrgId,
        deviceId: 'test-dev-m11',
        realtimeListener: demo.realtimeListener,
      );
      addTearDown(engine.dispose);

      // Add a dead-stock product with on-hand stock and zero sales
      final deadProd = await demo.createProductWithBaseUom(
        orgId: LocalDemoBackend.demoOrgId,
        sku: 'DEAD-001',
        name: 'Slow Display Stand',
        costMinor: 500,
        priceMinor: 1200,
        preferredSupplierId: LocalDemoBackend.supAquaId,
      );
      expect(deadProd.preferredSupplierId, LocalDemoBackend.supAquaId);

      final invRepo = InventoryRepository(
        db,
        remote: demo,
        connectivity: conn,
        onLocalMutation: engine.scheduleDebouncedSync,
        onOnlineWriteCommitted: engine.pullNow,
      );
      await engine.start();
      await engine.pullNow();

      await invRepo.receiveStock(
        orgId: LocalDemoBackend.demoOrgId,
        targetNodeId: LocalDemoBackend.whMainId,
        lines: [MovementLineInput(productId: deadProd.id, inputQty: 15)],
        deviceId: 'test-dev-m11',
      );

      // Online intelligence via LocalDemoBackend
      final onlineMetrics = await demo.getInventoryIntelligence(
        orgId: LocalDemoBackend.demoOrgId,
        days: 30,
      );
      expect(onlineMetrics.length, greaterThanOrEqualTo(4));

      final deadOnline = onlineMetrics.firstWhere(
        (m) => m.productId == deadProd.id,
      );
      expect(deadOnline.abcClass, AbcClass.c);
      expect(deadOnline.soldBase, 0);
      expect(deadOnline.onHandBase, 15);
      expect(deadOnline.dailyVelocityMilli, 0);
      expect(deadOnline.daysOfSupply, isNull);
      expect(deadOnline.isDeadStock, isTrue);

      // Verify at least one A-class SKU with positive velocity & days of supply
      final topOnline = onlineMetrics.first;
      expect(topOnline.abcClass, AbcClass.a);
      expect(topOnline.dailyVelocityMilli, greaterThan(0));
      expect(topOnline.daysOfSupply, isNotNull);
      expect(topOnline.isDeadStock, isFalse);

      // Offline intelligence via Drift AnalyticsDao matches dead stock & velocity math
      final terminal = (await db.catalogDao.getTerminalById(
        LocalDemoBackend.demoOrgId,
        LocalDemoBackend.pos1Id,
      ))!;
      await invRepo.recordPosSale(
        orgId: LocalDemoBackend.demoOrgId,
        terminal: terminal,
        deviceId: 'test-dev-m11',
        lines: const [
          PosSaleLineInput(
            productId: LocalDemoBackend.prodWaterId,
            inputQty: 10,
          ),
        ],
      );

      final offlineMetrics = await db.analyticsDao
          .computeLocalInventoryIntelligence(
            LocalDemoBackend.demoOrgId,
            days: 30,
          );
      final waterOffline = offlineMetrics.firstWhere(
        (m) => m.productId == LocalDemoBackend.prodWaterId,
      );
      final deadOffline = offlineMetrics.firstWhere(
        (m) => m.productId == deadProd.id,
      );
      expect(waterOffline.abcClass, AbcClass.a);
      expect(waterOffline.soldBase, greaterThanOrEqualTo(10));
      expect(waterOffline.dailyVelocityMilli, greaterThan(0));
      expect(deadOffline.isDeadStock, isTrue);
      expect(deadOffline.daysOfSupply, isNull);

      // CSV export contains ABC and velocity columns
      final csv = ReportExportService.exportIntelligenceCsv(
        offlineMetrics,
        currencySymbol: '\$',
      );
      expect(csv, contains('ABC Class'));
      expect(csv, contains('DEAD-001'));
    });
  });

  group('Milestone 11 Auto-Replenishment Planner', () {
    test('groups root POs by preferred supplier with lead-time demand and plans child Transfer Requests', () async {
      const orgId = 'org-1';
      const wh = StockNode(
        id: 'wh-1',
        orgId: orgId,
        parentId: null,
        nodeType: StockNodeType.warehouse,
        code: 'WH',
        name: 'Main WH',
        isSystem: false,
        allowNegativeStock: false,
        isActive: true,
        syncSeq: 1,
      );
      const branch = StockNode(
        id: 'br-1',
        orgId: orgId,
        parentId: 'wh-1',
        nodeType: StockNodeType.location,
        code: 'BR1',
        name: 'Branch 1',
        isSystem: false,
        allowNegativeStock: false,
        isActive: true,
        syncSeq: 2,
      );
      const supA = Supplier(
        id: 'sup-a',
        orgId: orgId,
        code: 'SA',
        name: 'Supplier A',
        leadTimeDays: 4,
      );
      const supB = Supplier(
        id: 'sup-b',
        orgId: orgId,
        code: 'SB',
        name: 'Supplier B',
        leadTimeDays: 2,
      );
      const prod1 = Product(
        id: 'p-1',
        orgId: orgId,
        sku: 'SKU-1',
        name: 'Prod 1',
        baseUom: 'pcs',
        costMinor: 100,
        priceMinor: 250,
        isActive: true,
        syncSeq: 1,
        preferredSupplierId: 'sup-a',
        reorderPointBase: 20,
        reorderQtyBase: 50,
      );
      const prod2 = Product(
        id: 'p-2',
        orgId: orgId,
        sku: 'SKU-2',
        name: 'Prod 2',
        baseUom: 'pcs',
        costMinor: 200,
        priceMinor: 400,
        isActive: true,
        syncSeq: 2,
        preferredSupplierId: null,
      );

      final plan = AutoReplenishmentPlanner.plan(
        nodes: const [wh, branch],
        products: const [prod1, prod2],
        balances: const [
          EffectiveBalance(
            orgId: orgId,
            nodeId: 'wh-1',
            productId: 'p-1',
            serverOnHandBase: 5,
            pendingDeltaBase: 0,
          ),
          EffectiveBalance(
            orgId: orgId,
            nodeId: 'br-1',
            productId: 'p-1',
            serverOnHandBase: 2,
            pendingDeltaBase: 0,
          ),
          EffectiveBalance(
            orgId: orgId,
            nodeId: 'wh-1',
            productId: 'p-2',
            serverOnHandBase: 4,
            pendingDeltaBase: 0,
          ),
        ],
        reorderPolicies: const [
          NodeReorderPolicy(
            orgId: orgId,
            nodeId: 'wh-1',
            productId: 'p-2',
            minStockBase: 10,
            reorderQtyBase: 30,
          ),
        ],
        suppliers: const [supA, supB],
        intelligenceMetrics: const [
          SkuIntelligenceMetric(
            productId: 'p-1',
            sku: 'SKU-1',
            productName: 'Prod 1',
            baseUom: 'pcs',
            onHandBase: 7,
            soldBase: 45,
            revenueMinor: 11250,
            cogsMinor: 4500,
            grossProfitMinor: 6750,
            cumulativeProfitBps: 7000,
            abcClass: AbcClass.a,
            dailyVelocityMilli: 1500,
            daysOfSupply: 4,
            isDeadStock: false,
          ),
          SkuIntelligenceMetric(
            productId: 'p-2',
            sku: 'SKU-2',
            productName: 'Prod 2',
            baseUom: 'pcs',
            onHandBase: 4,
            soldBase: 30,
            revenueMinor: 12000,
            cogsMinor: 6000,
            grossProfitMinor: 6000,
            cumulativeProfitBps: 10000,
            abcClass: AbcClass.b,
            dailyVelocityMilli: 1000,
            daysOfSupply: 4,
            isDeadStock: false,
          ),
        ],
        fallbackSupplierId: 'sup-b',
      );

      // Root warehouse restocks grouped into 2 PO batches (sup-a and fallback sup-b)
      expect(plan.poBatches.length, 2);
      final poA = plan.poBatches.firstWhere((b) => b.supplierId == 'sup-a');
      expect(poA.targetNodeId, 'wh-1');
      // 50 base reorder + ceil(1500 * 4 / 1000) = 50 + 6 = 56
      expect(poA.lines.single.orderQtyBase, 56);

      final poB = plan.poBatches.firstWhere((b) => b.supplierId == 'sup-b');
      // 30 base reorder + ceil(1000 * 2 / 1000) = 30 + 2 = 32
      expect(poB.lines.single.orderQtyBase, 32);

      // Child branch restock planned as Transfer Request from parent wh-1 -> br-1
      expect(plan.transferBatches.length, 1);
      expect(plan.transferBatches.single.fromNodeId, 'wh-1');
      expect(plan.transferBatches.single.toNodeId, 'br-1');
      expect(plan.transferBatches.single.lines.single.productId, 'p-1');
    });
  });

  group('Milestone 11 3-Way AP Invoices, Payments & Aging', () {
    test('3-way matches PO, flags variance disputes, enforces overpayment rejection, voids unpaid, and computes aging', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final demo = LocalDemoBackend();
      final conn = DemoConnectivityMonitor(initialOnline: true);
      addTearDown(conn.dispose);

      final engine = SyncEngine(
        db: db,
        remote: demo,
        connectivity: conn,
        orgId: LocalDemoBackend.demoOrgId,
        deviceId: 'test-dev-ap',
        realtimeListener: demo.realtimeListener,
      );
      addTearDown(engine.dispose);

      final invRepo = InventoryRepository(
        db,
        remote: demo,
        connectivity: conn,
        onLocalMutation: engine.scheduleDebouncedSync,
        onOnlineWriteCommitted: engine.pullNow,
      );
      await engine.start();
      await engine.pullNow();

      // Receive PO-2026-001 (240 Water @ 60, 100 Chips @ 110)
      await invRepo.receivePurchaseOrder(
        orgId: LocalDemoBackend.demoOrgId,
        poId: LocalDemoBackend.samplePoId,
        targetNodeId: LocalDemoBackend.whMainId,
        deviceId: 'test-dev-ap',
        lines: const [
          PoReceiveLinePayload(
            productId: LocalDemoBackend.prodWaterId,
            receivedBase: 240,
          ),
          PoReceiveLinePayload(
            productId: LocalDemoBackend.prodChipsId,
            receivedBase: 100,
          ),
        ],
      );

      // 1. Clean 3-way matched bill -> status = open, variance = 0
      final matchedInv = await demo.createSupplierInvoice(
        orgId: LocalDemoBackend.demoOrgId,
        supplierId: LocalDemoBackend.supAquaId,
        poId: LocalDemoBackend.samplePoId,
        invoiceNo: 'INV-MATCH-01',
        taxMinor: 500,
        dueAt: DateTime.now().toUtc().add(const Duration(days: 15)),
        lines: const [
          SupplierInvoiceLineInput(
            productId: LocalDemoBackend.prodWaterId,
            billedQtyBase: 240,
            unitCostMinor: 60,
          ),
          SupplierInvoiceLineInput(
            productId: LocalDemoBackend.prodChipsId,
            billedQtyBase: 100,
            unitCostMinor: 110,
          ),
        ],
      );
      expect(matchedInv.status, SupplierInvoiceStatus.open);
      expect(matchedInv.matchVarianceMinor, 0);
      expect(matchedInv.subtotalMinor, 240 * 60 + 100 * 110);
      expect(matchedInv.totalMinor, matchedInv.subtotalMinor + 500);

      // 2. Variance bill (billed 250 water @ 65 instead of 240 @ 60) -> disputed
      final disputedInv = await demo.createSupplierInvoice(
        orgId: LocalDemoBackend.demoOrgId,
        supplierId: LocalDemoBackend.supAquaId,
        poId: LocalDemoBackend.samplePoId,
        invoiceNo: 'INV-VAR-02',
        dueAt: DateTime.now().toUtc().subtract(const Duration(days: 40)),
        lines: const [
          SupplierInvoiceLineInput(
            productId: LocalDemoBackend.prodWaterId,
            billedQtyBase: 250,
            unitCostMinor: 65,
          ),
        ],
      );
      expect(disputedInv.status, SupplierInvoiceStatus.disputed);
      expect(disputedInv.matchVarianceMinor, isNot(0));

      // 3. Partial payment, overpayment rejection, and full payment
      final partial = await demo.recordSupplierPayment(
        orgId: LocalDemoBackend.demoOrgId,
        invoiceId: matchedInv.id,
        amountMinor: 10000,
        paymentMethod: 'bank_transfer',
        referenceNo: 'ACH-101',
      );
      expect(partial.status, SupplierInvoiceStatus.partiallyPaid);
      expect(partial.paidMinor, 10000);

      await expectLater(
        demo.recordSupplierPayment(
          orgId: LocalDemoBackend.demoOrgId,
          invoiceId: matchedInv.id,
          amountMinor: matchedInv.totalMinor,
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('OVERPAYMENT_REJECTED'),
          ),
        ),
      );

      final paid = await demo.recordSupplierPayment(
        orgId: LocalDemoBackend.demoOrgId,
        invoiceId: matchedInv.id,
        amountMinor: matchedInv.totalMinor - 10000,
      );
      expect(paid.status, SupplierInvoiceStatus.paid);
      expect(paid.paidMinor, matchedInv.totalMinor);

      // 4. Cannot void partially paid/paid invoice, can void unpaid invoice
      await expectLater(
        demo.voidSupplierInvoice(
          orgId: LocalDemoBackend.demoOrgId,
          invoiceId: matchedInv.id,
          reason: 'test',
        ),
        throwsA(isA<StateError>()),
      );

      final unpaidInv = await demo.createSupplierInvoice(
        orgId: LocalDemoBackend.demoOrgId,
        supplierId: LocalDemoBackend.supRoastId,
        invoiceNo: 'INV-VOID-03',
        lines: const [
          SupplierInvoiceLineInput(
            productId: LocalDemoBackend.prodCoffeeId,
            billedQtyBase: 10,
            unitCostMinor: 350,
          ),
        ],
      );
      final voided = await demo.voidSupplierInvoice(
        orgId: LocalDemoBackend.demoOrgId,
        invoiceId: unpaidInv.id,
        reason: 'Duplicate entry',
      );
      expect(voided.status, SupplierInvoiceStatus.voided);

      // 5. Pull into Drift and verify ApAuditStore + Aging
      await engine.pullNow();
      final apStore = ApAuditStore(db: db, orgId: LocalDemoBackend.demoOrgId);
      addTearDown(apStore.dispose);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(
        apStore.invoices.value.any((i) => i.invoiceNo == 'INV-MATCH-01'),
        isTrue,
      );
      expect(
        apStore.invoices.value.any((i) => i.invoiceNo == 'INV-VAR-02'),
        isTrue,
      );
      expect(apStore.disputedInvoicesCount.value, greaterThanOrEqualTo(1));

      final aging = apStore.agingSummary.value;
      expect(
        aging.days31To60Minor,
        greaterThanOrEqualTo(disputedInv.totalMinor),
      );

      // AP Aging CSV & PDF
      final agingCsv = ReportExportService.exportApAgingCsv(
        apStore.invoices.value,
        {
          for (final s in (await demo.pullChanges(
            orgId: LocalDemoBackend.demoOrgId,
            cursor: 0,
          )).suppliers)
            s.id: s,
        },
        currencySymbol: '\$',
      );
      expect(agingCsv, contains('INV-VAR-02'));
    });
  });
}
