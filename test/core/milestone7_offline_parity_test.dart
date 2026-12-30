import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/state/workspace_session_store.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('Milestone 7 Offline Parity', () {
    test('SyncEvent models for shift lifecycle, void, and return refundMethod serialize cleanly', () {
      final now = DateTime.utc(2026, 12, 30, 9, 0);

      final openEv = PosShiftOpenEvent(
        idempotencyKey: 'k-open',
        orgId: 'org-1',
        deviceId: 'dev-1',
        occurredAt: now,
        shiftId: 'sh-1',
        posTerminalId: 'pos-1',
        openingFloatMinor: 10000,
        notes: 'Morning float',
      );
      expect(openEv.eventType, 'pos_shift_open');
      expect(openEv.toLocalDeltas(), isEmpty);
      expect(openEv.toPayloadJson()['opening_float_minor'], 10000);

      final moveEv = PosCashMovementEvent(
        idempotencyKey: 'k-move',
        orgId: 'org-1',
        deviceId: 'dev-1',
        occurredAt: now,
        movementId: 'mv-1',
        shiftId: 'sh-1',
        movementType: CashMovementType.safeDrop,
        amountMinor: 2500,
        reason: 'Midday drop',
      );
      expect(moveEv.eventType, 'pos_cash_movement');
      expect(moveEv.toPayloadJson()['movement_type'], 'safe_drop');

      final closeEv = PosShiftCloseEvent(
        idempotencyKey: 'k-close',
        orgId: 'org-1',
        deviceId: 'dev-1',
        occurredAt: now,
        shiftId: 'sh-1',
        countedCashMinor: 7500,
        notes: 'Balanced',
      );
      expect(closeEv.eventType, 'pos_shift_close');
      expect(closeEv.toPayloadJson()['counted_cash_minor'], 7500);

      final voidEv = PosVoidEvent(
        idempotencyKey: 'k-void',
        orgId: 'org-1',
        deviceId: 'dev-1',
        occurredAt: now,
        saleId: 'sale-1',
        stockNodeId: 'dept-1',
        reason: 'Wrong item',
        lines: const [
          PosSaleLine(
            productId: 'prod-1',
            inputQty: 2,
            qtyBase: 12,
            unitPriceMinor: 500,
            lineTotalMinor: 1000,
          ),
        ],
      );
      expect(voidEv.eventType, 'pos_void');
      expect(voidEv.toPayloadJson()['reason'], 'Wrong item');
      expect(voidEv.toLocalDeltas(), [
        const LocalStockDelta(
          nodeId: 'dept-1',
          productId: 'prod-1',
          deltaBase: 12,
        ),
      ]);

      final retEv = PosReturnEvent(
        idempotencyKey: 'k-ret',
        orgId: 'org-1',
        deviceId: 'dev-1',
        occurredAt: now,
        posTerminalId: 'pos-1',
        stockNodeId: 'dept-1',
        originalSaleId: 'sale-1',
        refundMethod: 'cash',
        shiftId: 'sh-1',
        lines: const [
          PosReturnLinePayload(
            productId: 'prod-1',
            qtyBase: 3,
            isDamaged: false,
          ),
        ],
      );
      expect(retEv.toPayloadJson()['refund_method'], 'cash');
      expect(retEv.toPayloadJson()['shift_id'], 'sh-1');
    });

    test('offline shift lifecycle persists in Drift, reconciles cash, and syncs to LocalDemoBackend', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final backend = LocalDemoBackend();
      final connectivity = DemoConnectivityMonitor(initialOnline: true);
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );
      addTearDown(() async {
        await session.dispose();
        await db.close();
      });

      await session.enterDemoWorkspace(
        backend: backend,
        demoConnectivity: connectivity,
      );
      final ws = session.activeWorkspace.value!;
      final terminal = ws.posCartStore.boundTerminal.value!;

      // Enable Offline Mode and go offline
      await ws.settingsStore.setOfflineModeEnabled(true);
      connectivity.setOnline(false);

      final opened = await ws.inventoryRepository.openPosShift(
        orgId: ws.org.id,
        terminalId: terminal.id,
        deviceId: ws.deviceId,
        openingFloatMinor: 10000,
        notes: 'Offline shift',
      );
      expect(opened.isOpen, isTrue);
      expect(opened.expectedCashMinor, 10000);

      // Restored from Drift directly (simulates restart)
      final restored = await db.transferDao.getOpenShift(
        ws.org.id,
        terminal.id,
      );
      expect(restored?.id, opened.id);

      await ws.inventoryRepository.recordPosCashMovement(
        orgId: ws.org.id,
        shiftId: opened.id,
        deviceId: ws.deviceId,
        movementType: CashMovementType.safeDrop,
        amountMinor: 2000,
        reason: 'Safe drop',
      );
      await ws.inventoryRepository.recordPosCashMovement(
        orgId: ws.org.id,
        shiftId: opened.id,
        deviceId: ws.deviceId,
        movementType: CashMovementType.paidIn,
        amountMinor: 500,
        reason: 'Extra coins',
      );

      await ws.inventoryRepository.recordPosSale(
        orgId: ws.org.id,
        terminal: terminal,
        deviceId: ws.deviceId,
        shiftId: opened.id,
        lines: const [
          PosSaleLineInput(
            productId: LocalDemoBackend.prodWaterId,
            productUomId: LocalDemoBackend.uomWaterPcsId,
            inputQty: 10,
          ),
        ],
      );

      final beforeClose = await db.transferDao.getOpenShift(
        ws.org.id,
        terminal.id,
      );
      // 10000 float - 2000 drop + 500 paid_in + 1500 sale = 10000
      expect(beforeClose?.expectedCashMinor, 10000);

      final closed = await ws.inventoryRepository.closePosShift(
        orgId: ws.org.id,
        shiftId: opened.id,
        deviceId: ws.deviceId,
        countedCashMinor: 9900,
        notes: 'End of day',
      );
      expect(closed.isOpen, isFalse);
      expect(closed.cashVarianceMinor, -100);
      expect(await db.transferDao.getOpenShift(ws.org.id, terminal.id), isNull);

      // Reconnect and sync outbox to server
      connectivity.setOnline(true);
      await ws.syncEngine.syncNow(forceFlushOutbox: true);
      await ws.syncEngine.pullNow();

      final serverShifts = await backend.listPosShifts(
        orgId: ws.org.id,
        terminalId: terminal.id,
      );
      expect(serverShifts.any((s) => s.id == opened.id && !s.isOpen), isTrue);
      final syncedShift = serverShifts.firstWhere((s) => s.id == opened.id);
      expect(syncedShift.expectedCashMinor, 10000);
      expect(syncedShift.cashVarianceMinor, -100);
      expect(syncedShift.cashMovements, hasLength(2));
    });

    test('offline partial returns, over-return guard, cash refund shift adjustment, and void receipt parity', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final backend = LocalDemoBackend();
      final connectivity = DemoConnectivityMonitor(initialOnline: true);
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );
      addTearDown(() async {
        await session.dispose();
        await db.close();
      });

      await session.enterDemoWorkspace(
        backend: backend,
        demoConnectivity: connectivity,
      );
      final ws = session.activeWorkspace.value!;
      final terminal = ws.posCartStore.boundTerminal.value!;

      await ws.settingsStore.setOfflineModeEnabled(true);
      connectivity.setOnline(false);

      final shift = await ws.inventoryRepository.openPosShift(
        orgId: ws.org.id,
        terminalId: terminal.id,
        deviceId: ws.deviceId,
        openingFloatMinor: 5000,
      );

      final initialBal = (await db.inventoryDao.getEffectiveBalance(
        ws.org.id,
        terminal.stockNodeId,
        LocalDemoBackend.prodWaterId,
      )).effectiveOnHandBase;

      // Sale 1: 3x Water ($4.50 = 450 minor)
      final sale1 = await ws.inventoryRepository.recordPosSale(
        orgId: ws.org.id,
        terminal: terminal,
        deviceId: ws.deviceId,
        shiftId: shift.id,
        lines: const [
          PosSaleLineInput(
            productId: LocalDemoBackend.prodWaterId,
            productUomId: LocalDemoBackend.uomWaterPcsId,
            inputQty: 3,
          ),
        ],
      );

      // Partial return of 1 unit with cash refund
      await ws.inventoryRepository.recordPosReturn(
        orgId: ws.org.id,
        terminal: terminal,
        deviceId: ws.deviceId,
        originalSaleId: sale1.id,
        refundMethod: 'cash',
        shiftId: shift.id,
        lines: const [
          PosReturnLineInput(
            productId: LocalDemoBackend.prodWaterId,
            productUomId: LocalDemoBackend.uomWaterPcsId,
            inputQty: 1,
          ),
        ],
      );

      final afterPartial = await db.transferDao.getLocalPosSale(
        ws.org.id,
        sale1.id,
      );
      expect(afterPartial?.status, PosSaleStatus.partiallyRefunded);
      expect(afterPartial?.lines.first.returnedBase, 1);
      expect(afterPartial?.lines.first.remainingReturnableBase, 2);

      // Open shift expected cash: 5000 + 450 - 150 = 5300
      final shiftAfterPartial = await db.transferDao.getOpenShift(
        ws.org.id,
        terminal.id,
      );
      expect(shiftAfterPartial?.expectedCashMinor, 5300);

      // Over-return rejected locally offline
      await expectLater(
        ws.inventoryRepository.recordPosReturn(
          orgId: ws.org.id,
          terminal: terminal,
          deviceId: ws.deviceId,
          originalSaleId: sale1.id,
          lines: const [
            PosReturnLineInput(
              productId: LocalDemoBackend.prodWaterId,
              productUomId: LocalDemoBackend.uomWaterPcsId,
              inputQty: 3,
            ),
          ],
        ),
        throwsStateError,
      );

      // Cannot void a partially refunded sale
      await expectLater(
        ws.inventoryRepository.voidPosSale(
          orgId: ws.org.id,
          sale: afterPartial!,
          deviceId: ws.deviceId,
          reason: 'Should fail',
        ),
        throwsStateError,
      );

      // Return remaining 2 units -> status becomes refunded
      await ws.inventoryRepository.recordPosReturn(
        orgId: ws.org.id,
        terminal: terminal,
        deviceId: ws.deviceId,
        originalSaleId: sale1.id,
        refundMethod: 'cash',
        shiftId: shift.id,
        lines: const [
          PosReturnLineInput(
            productId: LocalDemoBackend.prodWaterId,
            productUomId: LocalDemoBackend.uomWaterPcsId,
            inputQty: 2,
          ),
        ],
      );
      final afterFull = await db.transferDao.getLocalPosSale(
        ws.org.id,
        sale1.id,
      );
      expect(afterFull?.status, PosSaleStatus.refunded);
      expect(afterFull?.lines.first.returnedBase, 3);

      // Sale 2: 2x Coffee ($15.00 = 1500 minor), then void offline
      final sale2 = await ws.inventoryRepository.recordPosSale(
        orgId: ws.org.id,
        terminal: terminal,
        deviceId: ws.deviceId,
        shiftId: shift.id,
        lines: const [
          PosSaleLineInput(
            productId: LocalDemoBackend.prodCoffeeId,
            productUomId: LocalDemoBackend.uomCoffeePcsId,
            inputQty: 2,
          ),
        ],
      );
      await ws.inventoryRepository.voidPosSale(
        orgId: ws.org.id,
        sale: sale2,
        deviceId: ws.deviceId,
        reason: 'Customer cancelled',
      );
      final voidedSale2 = await db.transferDao.getLocalPosSale(
        ws.org.id,
        sale2.id,
      );
      expect(voidedSale2?.status, PosSaleStatus.voided);
      expect(voidedSale2?.voidReason, 'Customer cancelled');

      final balAfter = (await db.inventoryDao.getEffectiveBalance(
        ws.org.id,
        terminal.stockNodeId,
        LocalDemoBackend.prodWaterId,
      )).effectiveOnHandBase;
      expect(balAfter, initialBal);

      // Sync online and confirm server mirrors all states
      connectivity.setOnline(true);
      await ws.syncEngine.syncNow(forceFlushOutbox: true);
      await ws.syncEngine.pullNow();

      final serverSales = await backend.listPosSales(
        orgId: ws.org.id,
        terminalId: terminal.id,
      );
      expect(
        serverSales.firstWhere((s) => s.id == sale1.id).status,
        PosSaleStatus.refunded,
      );
      expect(
        serverSales.firstWhere((s) => s.id == sale2.id).status,
        PosSaleStatus.voided,
      );
    });

    test('AnalyticsDao and AnalyticsStore compute offline snapshot from Drift when connectivity is off', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final backend = LocalDemoBackend();
      final connectivity = DemoConnectivityMonitor(initialOnline: true);
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );
      addTearDown(() async {
        await session.dispose();
        await db.close();
      });

      await session.enterDemoWorkspace(
        backend: backend,
        demoConnectivity: connectivity,
      );
      final ws = session.activeWorkspace.value!;
      final terminal = ws.posCartStore.boundTerminal.value!;

      // Online refresh sets isOfflineSnapshot = false
      await ws.analyticsStore.refresh();
      expect(ws.analyticsStore.isOfflineSnapshot.value, isFalse);

      // Go offline, record an offline POS sale, and refresh AnalyticsStore
      await ws.settingsStore.setOfflineModeEnabled(true);
      connectivity.setOnline(false);

      await ws.inventoryRepository.recordPosSale(
        orgId: ws.org.id,
        terminal: terminal,
        deviceId: ws.deviceId,
        lines: const [
          PosSaleLineInput(
            productId: LocalDemoBackend.prodWaterId,
            productUomId: LocalDemoBackend.uomWaterPcsId,
            inputQty: 4,
          ),
        ],
      );

      await ws.analyticsStore.refresh();
      expect(ws.analyticsStore.isOfflineSnapshot.value, isTrue);
      expect(ws.analyticsStore.valuation.value?.totalUnitsBase, greaterThan(0));
      expect(ws.analyticsStore.salesReport.value?.orderCount, 1);
      expect(ws.analyticsStore.salesReport.value?.revenueMinor, 600);
      expect(ws.analyticsStore.topProducts.value, isNotEmpty);
      expect(ws.analyticsStore.shrinkage.value, isNotNull);

      // Back online clears offline snapshot flag
      connectivity.setOnline(true);
      await ws.analyticsStore.refresh();
      expect(ws.analyticsStore.isOfflineSnapshot.value, isFalse);
    });
  });
}
