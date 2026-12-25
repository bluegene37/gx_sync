import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/models/warehouse_ops.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/services/po_and_manifest_pdf_service.dart';
import 'package:genexync/core/services/workspace_admin_service.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('Milestone 5 Warehouse Ops', () {
    test('seeds alerts, commits stocktake variance, receives PO with lot, quarantines expiring lot, and renders PO PDF', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );
      await session.enterDemoWorkspace();
      final ws = session.activeWorkspace.value!;
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // 1. Seeded par-level low stock & FEFO expiry watchlists are populated
      expect(ws.warehouseOpsStore.lowStockAlerts.value, isNotEmpty);
      expect(ws.warehouseOpsStore.expiryWatchlist.value, isNotEmpty);
      expect(ws.warehouseOpsStore.suppliers.value.length, 2);
      expect(ws.warehouseOpsStore.purchaseOrders.value.length, 1);

      // 2. Upsert reorder policy and verify sync
      await ws.runAdminAction(
        (admin) => admin.upsertReorderPolicy(
          orgId: ws.org.id,
          nodeId: LocalDemoBackend.whMainId,
          productId: LocalDemoBackend.prodWaterId,
          minStockBase: 600,
          reorderQtyBase: 240,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(
        ws.warehouseOpsStore.lowStockAlerts.value.any(
          (a) =>
              a.nodeId == LocalDemoBackend.whMainId &&
              a.productId == LocalDemoBackend.prodWaterId,
        ),
        isTrue,
      );

      // 3. Commit stocktake with shortage (-10) on Main Warehouse Water
      final beforeWater = ws.inventoryStore.allBalances.value
          .firstWhere(
            (b) =>
                b.nodeId == LocalDemoBackend.whMainId &&
                b.productId == LocalDemoBackend.prodWaterId,
          )
          .effectiveOnHandBase;

      final sessionNo = await ws.inventoryRepository.commitStocktake(
        orgId: ws.org.id,
        nodeId: LocalDemoBackend.whMainId,
        deviceId: ws.deviceId,
        notes: 'Cycle count test',
        lines: [
          StocktakeCommitLinePayload(
            productId: LocalDemoBackend.prodWaterId,
            expectedBase: beforeWater,
            countedBase: beforeWater - 10,
          ),
        ],
      );
      expect(sessionNo, startsWith('STK-'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final afterStocktake = ws.inventoryStore.allBalances.value
          .firstWhere(
            (b) =>
                b.nodeId == LocalDemoBackend.whMainId &&
                b.productId == LocalDemoBackend.prodWaterId,
          )
          .effectiveOnHandBase;
      expect(afterStocktake, beforeWater - 10);
      expect(ws.warehouseOpsStore.stocktakeSessions.value, isNotEmpty);

      // 4. Create a new supplier + PO and receive partial GRN with lot tracking
      final sup = await ws.runAdminAction(
        (admin) => admin.createSupplier(
          orgId: ws.org.id,
          code: 'SUP-TEST',
          name: 'Test Logistics Ltd',
          leadTimeDays: 4,
        ),
      );
      final po = await ws.runAdminAction(
        (admin) => admin.createPurchaseOrder(
          orgId: ws.org.id,
          supplierId: sup.id,
          targetNodeId: LocalDemoBackend.whMainId,
          shippingCostMinor: 1500,
          lines: const [
            PurchaseOrderLineInput(
              productId: LocalDemoBackend.prodWaterId,
              orderedBase: 100,
              unitCostMinor: 60,
            ),
          ],
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      await ws.inventoryRepository.receivePurchaseOrder(
        orgId: ws.org.id,
        poId: po.id,
        targetNodeId: LocalDemoBackend.whMainId,
        deviceId: ws.deviceId,
        lines: [
          PoReceiveLinePayload(
            productId: LocalDemoBackend.prodWaterId,
            receivedBase: 40,
            lotCode: 'LOT-GRN-99',
            expiresAt: DateTime.now().toUtc().add(const Duration(days: 10)),
          ),
        ],
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final updatedPo = ws.warehouseOpsStore.purchaseOrders.value.firstWhere(
        (p) => p.id == po.id,
      );
      expect(updatedPo.status, PurchaseOrderStatus.partiallyReceived);
      expect(
        ws.warehouseOpsStore.inventoryLots.value.any(
          (l) => l.lotCode == 'LOT-GRN-99',
        ),
        isTrue,
      );

      // 5. Quarantine the nearest-expiry watchlist lot
      final firstExpiring = ws.warehouseOpsStore.expiryWatchlist.value.first;
      await ws.inventoryRepository.quarantineLot(
        orgId: ws.org.id,
        nodeId: firstExpiring.balance.nodeId,
        lotId: firstExpiring.lot.id,
        productId: firstExpiring.lot.productId,
        qtyBase: firstExpiring.balance.onHandBase,
        deviceId: ws.deviceId,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(
        ws.warehouseOpsStore.expiryWatchlist.value.any(
          (i) => i.lot.id == firstExpiring.lot.id,
        ),
        isFalse,
      );

      // 6. Generate PO PDF and verify valid %PDF- bytes
      final pdfBytes = await PoAndManifestPdfService.buildPurchaseOrderPdf(
        po: updatedPo,
        lines:
            ws.warehouseOpsStore.poLinesByPoId.value[updatedPo.id] ?? const [],
        supplier: sup,
        targetNode: ws.nodeTreeStore.physicalNodes.value.first,
        orgName: ws.org.name,
        currencySymbol: r'$',
        productById: {for (final p in ws.catalogStore.products.value) p.id: p},
        themeOverride: pw.ThemeData.base(),
      );
      expect(pdfBytes.length, greaterThan(500));
      expect(ascii.decode(pdfBytes.sublist(0, 5)), '%PDF-');

      await session.dispose();
      await db.close();
    });
  });
}
