import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/app/genexync_app.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/pos_sale.dart';
// Gene - Dec, 25, 2026: import stock_node for node tree and tombstones regression tests
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/stock_transfer.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/repositories/catalog_repository.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/services/workspace_admin_service.dart';
import 'package:genexync/core/state/catalog_store.dart';
import 'package:genexync/core/state/inventory_store.dart';
import 'package:genexync/core/state/node_tree_store.dart';
import 'package:genexync/core/state/pos_cart_store.dart';
import 'package:genexync/core/state/settings_store.dart';
import 'package:genexync/core/state/sync_status_store.dart';
import 'package:genexync/core/state/transfer_store.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/core/sync/sync_engine.dart';
import 'package:genexync/ui/features/auth/workspace_entry_screen.dart';
import 'package:genexync/ui/features/shell/adaptive_workspace_shell.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
// Gene - Dec, 30, 2026: import go_router for Wave 2 multi-viewport QA checks
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Gene - Dec, 23, 2026: configure synced logical viewport and text scale for responsive QA tests
Future<void> _setViewport(
  WidgetTester tester,
  Size size, {
  double textScale = 1.0,
}) async {
  await tester.binding.setSurfaceSize(size);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

Future<void> _verifyA11y(WidgetTester tester) async {
  final handle = tester.ensureSemantics();
  try {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  } finally {
    handle.dispose();
  }
}

Future<ActiveWorkspace> _mountCustomRoleWorkspace({
  required AppDatabase db,
  required LocalDemoBackend demo,
  required DemoConnectivityMonitor connectivity,
  required OrgSummary org,
}) async {
  final engine = SyncEngine(
    db: db,
    remote: demo,
    connectivity: connectivity,
    orgId: org.id,
    deviceId: 'qa-device',
    scopedNodeId: org.scopedNodeId,
    periodicInterval: const Duration(hours: 1),
  );
  final catalogRepo = CatalogRepository(db);
  final inventoryRepo = InventoryRepository(
    db,
    remote: demo,
    connectivity: connectivity,
    onLocalMutation: engine.scheduleDebouncedSync,
    onOnlineWriteCommitted: engine.pullNow,
  );
  final nodeTreeStore = NodeTreeStore(db: db, orgId: org.id);
  final inventoryStore = InventoryStore(
    db: db,
    orgId: org.id,
    nodeTreeStore: nodeTreeStore,
  );
  final catalogStore = CatalogStore(
    catalogRepository: catalogRepo,
    orgId: org.id,
  );
  final transferStore = TransferStore(db: db, orgId: org.id);
  final syncStatusStore = SyncStatusStore(
    db: db,
    engine: engine,
    orgId: org.id,
  );
  final settingsStore = SettingsStore(
    db: db,
    orgId: org.id,
    syncEngine: engine,
  );
  final posCartStore = PosCartStore(
    db: db,
    orgId: org.id,
    nodeTreeStore: nodeTreeStore,
    catalogStore: catalogStore,
    inventoryRepository: inventoryRepo,
    scopedNodeId: org.scopedNodeId,
    orgRole: org.role,
  );

  await engine.start();
  await engine.pullNow();

  return ActiveWorkspace(
    org: org,
    isDemoMode: true,
    deviceId: 'qa-device',
    db: db,
    adminService: demo,
    catalogRepository: catalogRepo,
    inventoryRepository: inventoryRepo,
    syncEngine: engine,
    syncStatusStore: syncStatusStore,
    nodeTreeStore: nodeTreeStore,
    inventoryStore: inventoryStore,
    catalogStore: catalogStore,
    transferStore: transferStore,
    settingsStore: settingsStore,
    posCartStore: posCartStore,
    connectivity: connectivity,
    demoConnectivity: connectivity,
  );
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('Formatters & Error Mapping QA', () {
    test(
      'parseMinor handles all supported currency symbols and rejects overflow',
      () {
        expect(GxFormatters.parseMinor(r'$12.34'), 1234);
        expect(GxFormatters.parseMinor('₱99.5'), 9950);
        expect(GxFormatters.parseMinor('€1,200.00'), 120000);
        expect(GxFormatters.parseMinor('£0.99'), 99);
        expect(GxFormatters.parseMinor('¥500'), 50000);
        expect(GxFormatters.parseMinor('-4.25'), -425);
        expect(GxFormatters.parseMinor(''), isNull);
        expect(GxFormatters.parseMinor('12.345'), isNull);
        expect(GxFormatters.parseMinor('9999999999999'), isNull);
        expect(GxFormatters.parseMinor('abc'), isNull);
      },
    );

    test('friendlyError strips raw class names and Postgres error codes', () {
      expect(
        GxFormatters.friendlyError(
          const OfflineModeDisabledException('Internet required.'),
        ),
        'Internet required.',
      );
      expect(
        GxFormatters.friendlyError(
          const RemoteWriteRejectedException('INSUFFICIENT_STOCK: only 2 left'),
        ),
        'only 2 left',
      );
      expect(
        GxFormatters.friendlyError(
          const PostgrestException(message: 'RETURN_EXCEEDS_SOLD: too many'),
        ),
        'too many',
      );
      expect(
        GxFormatters.friendlyError(const AuthException('Invalid login')),
        'Invalid login',
      );
      expect(
        GxFormatters.friendlyError(StateError('INVALID_REASON: bad reason')),
        'bad reason',
      );
      expect(
        GxFormatters.friendlyError(ArgumentError('Must be positive')),
        'Must be positive',
      );
    });
  });

  group('Offline Rollback & Sale Retry QA', () {
    test('rollbackOptimisticTransfer restores requested/dispatched state and line counts', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      // 1. Synced requested transfer -> rejected cancel stays requested
      await db.transferDao.upsertOptimisticTransfer(
        const StockTransfer(
          id: 'trf-req-1',
          orgId: 'org-1',
          transferNo: 'REQ-1',
          fromNodeId: 'wh-1',
          toNodeId: 'br-1',
          status: TransferStatus.requested,
          syncSeq: 10,
        ),
        const [
          StockTransferLine(
            id: 'line-1',
            orgId: 'org-1',
            transferId: 'trf-req-1',
            productId: 'p-1',
            requestedBase: 12,
            dispatchedBase: 0,
            receivedBase: 0,
            damagedBase: 0,
            syncSeq: 10,
          ),
        ],
      );
      await db.transferDao.markOptimisticTransferCancelled(
        orgId: 'org-1',
        transferId: 'trf-req-1',
        outboxKey: 'k-cancel',
        reason: 'oops',
      );
      await db.transferDao.rollbackOptimisticTransfer(
        'k-cancel',
        eventType: 'transfer_cancel',
      );
      var trf = (await db.transferDao.watchTransfers('org-1').first)
          .singleWhere((t) => t.id == 'trf-req-1');
      expect(trf.status, TransferStatus.requested);

      // 2. Synced requested transfer -> rejected dispatch restores requested and dispatchedBase = 0
      await db.transferDao.upsertOptimisticTransfer(
        const StockTransfer(
          id: 'trf-req-1',
          orgId: 'org-1',
          transferNo: 'REQ-1',
          fromNodeId: 'wh-1',
          toNodeId: 'br-1',
          status: TransferStatus.dispatched,
          syncSeq: 10,
        ),
        const [
          StockTransferLine(
            id: 'line-1',
            orgId: 'org-1',
            transferId: 'trf-req-1',
            productId: 'p-1',
            requestedBase: 12,
            dispatchedBase: 12,
            receivedBase: 0,
            damagedBase: 0,
            syncSeq: 10,
          ),
        ],
        pendingOutboxKey: 'k-disp',
      );
      await db.transferDao.rollbackOptimisticTransfer(
        'k-disp',
        eventType: 'transfer_dispatch',
      );
      trf = (await db.transferDao.watchTransfers('org-1').first).singleWhere(
        (t) => t.id == 'trf-req-1',
      );
      final reqLine = (await db.transferDao.getTransferLines(
        'org-1',
        'trf-req-1',
      )).single;
      expect(trf.status, TransferStatus.requested);
      expect(reqLine.dispatchedBase, 0);

      // 3. Synced dispatched transfer -> rejected receive restores dispatched and zeros received/damaged
      await db.transferDao.upsertOptimisticTransfer(
        const StockTransfer(
          id: 'trf-disp-1',
          orgId: 'org-1',
          transferNo: 'TRF-1',
          fromNodeId: 'wh-1',
          toNodeId: 'br-1',
          status: TransferStatus.dispatched,
          syncSeq: 11,
        ),
        const [
          StockTransferLine(
            id: 'line-2',
            orgId: 'org-1',
            transferId: 'trf-disp-1',
            productId: 'p-1',
            requestedBase: 10,
            dispatchedBase: 10,
            receivedBase: 0,
            damagedBase: 0,
            syncSeq: 11,
          ),
        ],
      );
      await db.transferDao.markOptimisticTransferReceived(
        orgId: 'org-1',
        transferId: 'trf-disp-1',
        outboxKey: 'k-recv',
        optimisticStatus: TransferStatus.partiallyReceived,
        lines: const [(productId: 'p-1', receivedBase: 8, damagedBase: 2)],
      );
      await db.transferDao.rollbackOptimisticTransfer(
        'k-recv',
        eventType: 'transfer_receive',
      );
      final dispTrf = (await db.transferDao.watchTransfers('org-1').first)
          .singleWhere((t) => t.id == 'trf-disp-1');
      final dispLine = (await db.transferDao.getTransferLines(
        'org-1',
        'trf-disp-1',
      )).single;
      expect(dispTrf.status, TransferStatus.dispatched);
      expect(dispLine.receivedBase, 0);
      expect(dispLine.damagedBase, 0);
    });

    test('retried pos_sale restores local sale status from voided back to completed on ack', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final saleEvent = PosSaleEvent(
        idempotencyKey: 'k-sale-retry',
        orgId: 'org-1',
        deviceId: 'dev-1',
        occurredAt: DateTime.utc(2026, 12, 23),
        saleId: 'sale-retry-1',
        posTerminalId: 'pos-1',
        locationNodeId: 'br-1',
        stockNodeId: 'br-1',
        receiptNo: 'RCP-RETRY',
        totalMinor: 150,
        lines: const [
          PosSaleLine(
            productId: 'p-1',
            inputQty: 1,
            qtyBase: 1,
            unitPriceMinor: 150,
            lineTotalMinor: 150,
          ),
        ],
      );

      await db.syncOutboxDao.enqueueEvent(
        saleEvent,
        extraLocalWrites: () => db.transferDao.saveLocalPosSale(
          PosSale(
            id: 'sale-retry-1',
            orgId: 'org-1',
            posTerminalId: 'pos-1',
            locationNodeId: 'br-1',
            stockNodeId: 'br-1',
            receiptNo: 'RCP-RETRY',
            totalMinor: 150,
            status: PosSaleStatus.completed,
            idempotencyKey: 'k-sale-retry',
            soldAt: DateTime.utc(2026, 12, 23),
            lines: saleEvent.lines,
          ),
        ),
      );

      await db.syncOutboxDao.applyPushAcks(const [
        SyncEventAck(
          idempotencyKey: 'k-sale-retry',
          status: SyncAckStatus.rejected,
          errorMessage: 'TEMP_ERROR',
        ),
      ]);
      var row = (await db.transferDao.watchLocalSales('org-1').first).single;
      expect(row.status, 'voided');

      await db.syncOutboxDao.retryFailedEvent('k-sale-retry');
      await db.syncOutboxDao.applyPushAcks(const [
        SyncEventAck(
          idempotencyKey: 'k-sale-retry',
          status: SyncAckStatus.applied,
          serverSyncSeq: 99,
        ),
      ]);
      row = (await db.transferDao.watchLocalSales('org-1').first).single;
      expect(row.status, 'completed');
    });
  });

  group('LocalDemoBackend Parity & RBAC QA', () {
    test('enforces return bounds, adjustment allowlist, inactive SKU block, owner protection, and subtree pulls', () async {
      final demo = LocalDemoBackend();

      // Deactivate chips for inactive sale test
      await demo.updateProduct(
        orgId: LocalDemoBackend.demoOrgId,
        productId: LocalDemoBackend.prodChipsId,
        name: 'Sea Salt Chips 100g',
        costMinor: 110,
        priceMinor: 220,
        isActive: false,
      );

      // 1. Valid sale of 2 water bottles
      final saleRes = await demo.pushBatch(
        orgId: LocalDemoBackend.demoOrgId,
        deviceId: 'dev-qa',
        events: [
          PosSaleEvent(
            idempotencyKey: 'qa-sale-1',
            orgId: LocalDemoBackend.demoOrgId,
            deviceId: 'dev-qa',
            occurredAt: DateTime.utc(2026, 12, 23),
            saleId: 'qa-sale-id-1',
            posTerminalId: LocalDemoBackend.pos1Id,
            locationNodeId: LocalDemoBackend.deptRetailId,
            stockNodeId: LocalDemoBackend.deptRetailId,
            receiptNo: 'RCP-QA-1',
            totalMinor: 300,
            lines: const [
              PosSaleLine(
                productId: LocalDemoBackend.prodWaterId,
                productUomId: LocalDemoBackend.uomWaterPcsId,
                inputQty: 2,
                qtyBase: 2,
                unitPriceMinor: 150,
                lineTotalMinor: 300,
              ),
            ],
          ).toRpcJson(),
          // Inactive SKU sale rejected
          PosSaleEvent(
            idempotencyKey: 'qa-sale-inactive',
            orgId: LocalDemoBackend.demoOrgId,
            deviceId: 'dev-qa',
            occurredAt: DateTime.utc(2026, 12, 23),
            saleId: 'qa-sale-id-2',
            posTerminalId: LocalDemoBackend.pos1Id,
            locationNodeId: LocalDemoBackend.deptRetailId,
            stockNodeId: LocalDemoBackend.deptRetailId,
            receiptNo: 'RCP-QA-2',
            totalMinor: 220,
            lines: const [
              PosSaleLine(
                productId: LocalDemoBackend.prodChipsId,
                productUomId: LocalDemoBackend.uomChipsPcsId,
                inputQty: 1,
                qtyBase: 1,
                unitPriceMinor: 220,
                lineTotalMinor: 220,
              ),
            ],
          ).toRpcJson(),
          // Forged adjustment reason rejected
          StockAdjustmentEvent(
            idempotencyKey: 'qa-adj-bad',
            orgId: LocalDemoBackend.demoOrgId,
            deviceId: 'dev-qa',
            occurredAt: DateTime.utc(2026, 12, 23),
            targetNodeId: LocalDemoBackend.whMainId,
            productId: LocalDemoBackend.prodWaterId,
            deltaBase: 1,
            reason: 'pos_sale',
          ).toRpcJson(),
        ],
      );
      expect(saleRes[0].status, SyncAckStatus.applied);
      expect(saleRes[1].status, SyncAckStatus.rejected);
      expect(saleRes[1].errorMessage, contains('PRODUCT_INACTIVE'));
      expect(saleRes[2].status, SyncAckStatus.rejected);
      expect(saleRes[2].errorMessage, contains('INVALID_REASON'));

      // 2. Over-return and double-refund rejected
      final retRes = await demo.pushBatch(
        orgId: LocalDemoBackend.demoOrgId,
        deviceId: 'dev-qa',
        events: [
          PosReturnEvent(
            idempotencyKey: 'qa-ret-over',
            orgId: LocalDemoBackend.demoOrgId,
            deviceId: 'dev-qa',
            occurredAt: DateTime.utc(2026, 12, 23),
            posTerminalId: LocalDemoBackend.pos1Id,
            stockNodeId: LocalDemoBackend.deptRetailId,
            originalSaleId: 'qa-sale-id-1',
            lines: const [
              PosReturnLinePayload(
                productId: LocalDemoBackend.prodWaterId,
                qtyBase: 3,
                isDamaged: false,
              ),
            ],
          ).toRpcJson(),
          PosReturnEvent(
            idempotencyKey: 'qa-ret-ok',
            orgId: LocalDemoBackend.demoOrgId,
            deviceId: 'dev-qa',
            occurredAt: DateTime.utc(2026, 12, 23),
            posTerminalId: LocalDemoBackend.pos1Id,
            stockNodeId: LocalDemoBackend.deptRetailId,
            originalSaleId: 'qa-sale-id-1',
            markRefunded: true,
            lines: const [
              PosReturnLinePayload(
                productId: LocalDemoBackend.prodWaterId,
                qtyBase: 2,
                isDamaged: false,
              ),
            ],
          ).toRpcJson(),
          PosReturnEvent(
            idempotencyKey: 'qa-ret-again',
            orgId: LocalDemoBackend.demoOrgId,
            deviceId: 'dev-qa',
            occurredAt: DateTime.utc(2026, 12, 23),
            posTerminalId: LocalDemoBackend.pos1Id,
            stockNodeId: LocalDemoBackend.deptRetailId,
            originalSaleId: 'qa-sale-id-1',
            lines: const [
              PosReturnLinePayload(
                productId: LocalDemoBackend.prodWaterId,
                qtyBase: 1,
                isDamaged: false,
              ),
            ],
          ).toRpcJson(),
        ],
      );
      expect(retRes[0].status, SyncAckStatus.rejected);
      expect(retRes[0].errorMessage, contains('RETURN_EXCEEDS_SOLD'));
      expect(retRes[1].status, SyncAckStatus.applied);
      expect(retRes[2].status, SyncAckStatus.rejected);
      expect(retRes[2].errorMessage, contains('SALE_ALREADY_REFUNDED'));

      // 3. Last owner cannot be demoted
      await expectLater(
        demo.updateOrgMember(
          orgId: LocalDemoBackend.demoOrgId,
          userId: 'demo-owner',
          role: 'admin',
        ),
        throwsStateError,
      );

      // 4. pullChanges filters by full subtree including posTerminals
      final scopedPull = await demo.pullChanges(
        orgId: LocalDemoBackend.demoOrgId,
        cursor: 0,
        nodeId: LocalDemoBackend.deptRetailId,
      );
      expect(
        scopedPull.posTerminals.map((t) => t.id),
        containsAll([LocalDemoBackend.pos1Id, LocalDemoBackend.pos2Id]),
      );
      expect(
        scopedPull.posTerminals.map((t) => t.id),
        isNot(contains(LocalDemoBackend.pos3Id)),
      );
      expect(
        scopedPull.stockBalances.any(
          (b) => b.nodeId == LocalDemoBackend.whMainId,
        ),
        isFalse,
      );
    });

    test('PosCartStore deduplicates UOM merge, guards double-checkout, and filters scoped terminals', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final demo = LocalDemoBackend();
      final connectivity = DemoConnectivityMonitor(initialOnline: true);
      addTearDown(connectivity.dispose);

      final ws = await _mountCustomRoleWorkspace(
        db: db,
        demo: demo,
        connectivity: connectivity,
        org: const OrgSummary(
          id: LocalDemoBackend.demoOrgId,
          name: 'Scoped Demo',
          slug: 'scoped-demo',
          role: 'cashier',
          scopedNodeId: LocalDemoBackend.deptRetailId,
        ),
      );
      addTearDown(ws.dispose);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(ws.canManageInventory, isFalse);
      expect(ws.canManageCatalog, isFalse);
      expect(ws.canManagePosTerminals, isFalse);
      expect(ws.canManageRoles, isFalse);

      // Cashier scoped to deptRetailId sees POS-01 & POS-02, not POS-03
      expect(
        ws.posCartStore.accessibleTerminals.value.map((t) => t.id),
        containsAll([LocalDemoBackend.pos1Id, LocalDemoBackend.pos2Id]),
      );
      expect(
        ws.posCartStore.accessibleTerminals.value.map((t) => t.id),
        isNot(contains(LocalDemoBackend.pos3Id)),
      );

      // Adding water as pcs and pack6, then switching pack6 -> pcs merges lines
      final water = ws.catalogStore.products.value.singleWhere(
        (p) => p.id == LocalDemoBackend.prodWaterId,
      );
      final waterUoms = ws.catalogStore.uomsByProductId.value[water.id]!;
      final pcs = waterUoms.singleWhere(
        (u) => u.id == LocalDemoBackend.uomWaterPcsId,
      );
      final pack6 = waterUoms.singleWhere(
        (u) => u.id == LocalDemoBackend.uomWaterPack6Id,
      );
      ws.posCartStore.addProduct(water, uom: pcs);
      ws.posCartStore.addProduct(water, uom: pack6);
      expect(ws.posCartStore.cartLines.value, hasLength(2));
      ws.posCartStore.setLineUom(1, pcs);
      expect(ws.posCartStore.cartLines.value, hasLength(1));
      expect(ws.posCartStore.cartLines.value.single.inputQty, 2);

      // Double-submit guard
      ws.posCartStore.isSubmitting.value = true;
      await expectLater(
        ws.posCartStore.checkout(deviceId: ws.deviceId),
        throwsStateError,
      );
      ws.posCartStore.isSubmitting.value = false;

      // Offline runAdminAction throws even in non-demo check
      connectivity.setOnline(false);
      await expectLater(
        ws.runAdminAction(
          (admin) => admin.resolveDiscrepancy(
            orgId: ws.org.id,
            discrepancyId: LocalDemoBackend.sampleDiscrepancyId,
            resolutionNote: 'test',
          ),
        ),
        throwsA(isA<OfflineModeDisabledException>()),
      );
    });
  });

  group('Responsive, Theme & WCAG Guidelines QA', () {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      for (final spec in <(Size, double, String)>[
        (const Size(375, 812), 1.5, 'mobile-375x812-1.5x'),
        (const Size(768, 1024), 1.0, 'tablet-768x1024'),
        (const Size(1440, 900), 1.0, 'desktop-1440x900'),
      ]) {
        testWidgets(
          'All 6 tabs render without overflow (${mode.name}, ${spec.$3})',
          (tester) async {
            await _setViewport(tester, spec.$1, textScale: spec.$2);
            final db = AppDatabase.forTesting(NativeDatabase.memory());
            await db.settingsDao.setThemeModeName(mode.name);
            final session = WorkspaceSessionStore(
              db: db,
              isSupabaseConfigured: false,
            );

            await tester.pumpWidget(
              GenexyncApp(database: db, sessionStore: session),
            );
            await tester.pump(const Duration(milliseconds: 150));
            expect(tester.takeException(), isNull);

            await tester.tap(find.text('Open Local Demo Workspace'));
            await tester.pump(const Duration(milliseconds: 300));

            final tabs = spec.$1.width >= 900
                ? [
                    'Overview',
                    'POS',
                    'Receive & Adjust',
                    'Transfers',
                    'Catalog & Setup',
                    'Settings',
                  ]
                : spec.$1.width >= 600
                ? [
                    'Overview',
                    'POS',
                    'Receive & Adjust',
                    'Transfers',
                    'Catalog & Setup',
                    'Settings',
                  ]
                : [
                    'Overview',
                    'POS',
                    'Receive',
                    'Transfers',
                    'Catalog',
                    'Settings',
                  ];

            for (final label in tabs) {
              if (spec.$1.width < 600) {
                await tester.tap(
                  find.descendant(
                    of: find.byType(NavigationBar),
                    matching: find.text(label),
                  ),
                );
              } else if (spec.$1.width < 900) {
                await tester.tap(
                  find.descendant(
                    of: find.byType(NavigationRail),
                    matching: find.text(label),
                  ),
                );
              } else {
                await tester.tap(find.text(label).first);
              }
              await tester.pump(const Duration(milliseconds: 250));
              expect(
                tester.takeException(),
                isNull,
                reason: 'Exception on $label (${mode.name}, ${spec.$3})',
              );
            }

            await tester.pumpWidget(const SizedBox.shrink());
            await tester.runAsync(() async {
              await session.dispose();
              await db.close();
            });
            await tester.pump(const Duration(milliseconds: 100));
          },
        );
      }
    }

    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      // Gene - Dec, 25, 2026: verify WCAG guidelines across entry screen and all 6 workspace tabs
      testWidgets(
        'WCAG guidelines pass on entry and all 6 tabs (${mode.name})',
        (tester) async {
          await _setViewport(tester, const Size(1440, 900));
          final db = AppDatabase.forTesting(NativeDatabase.memory());
          await db.settingsDao.setThemeModeName(mode.name);
          final session = WorkspaceSessionStore(
            db: db,
            isSupabaseConfigured: false,
          );

          await tester.pumpWidget(
            GenexyncApp(database: db, sessionStore: session),
          );
          await tester.pump(const Duration(milliseconds: 150));
          await _verifyA11y(tester);

          await tester.tap(find.text('Open Local Demo Workspace'));
          await tester.pump(const Duration(milliseconds: 300));

          for (final label in [
            'Overview',
            'POS',
            'Receive & Adjust',
            'Transfers',
            'Catalog & Setup',
            'Settings',
          ]) {
            await tester.tap(find.text(label).first);
            await tester.pump(const Duration(milliseconds: 250));
            await _verifyA11y(tester);
          }

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.runAsync(() async {
            await session.dispose();
            await db.close();
          });
          await tester.pump(const Duration(milliseconds: 100));
        },
      );
    }
    // for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    //   testWidgets('WCAG guidelines pass on entry and shell (${mode.name})', (
    //     tester,
    //   ) async {
    //     ...
    //   });
    // }
  });

  group('Auth Validation & Role Gating UI QA', () {
    testWidgets(
      'WorkspaceEntryScreen validates malformed email and blank password inline',
      (tester) async {
        await _setViewport(tester, const Size(1280, 800));
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        final settings = SettingsStore(db: db);
        final session = WorkspaceSessionStore(
          db: db,
          isSupabaseConfigured: true,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: WorkspaceEntryScreen(
              sessionStore: session,
              settingsStore: settings,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        await tester.enterText(
          find.byKey(const ValueKey('auth-email-field')),
          'not-an-email',
        );
        await tester.tap(find.byKey(const ValueKey('auth-submit-btn')));
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Enter a valid email address.'), findsOneWidget);
        expect(find.text('Enter your password.'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          await settings.dispose();
          await session.dispose();
          await db.close();
        });
        await tester.pump(const Duration(milliseconds: 100));
      },
    );

    testWidgets(
      'CatalogSetupScreen gates Add Node and Add Product for location_manager',
      (tester) async {
        await _setViewport(tester, const Size(1280, 800));
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        final demo = LocalDemoBackend();
        final connectivity = DemoConnectivityMonitor(initialOnline: true);
        final session = WorkspaceSessionStore(
          db: db,
          isSupabaseConfigured: false,
        );
        late ActiveWorkspace ws;
        await tester.runAsync(() async {
          ws = await _mountCustomRoleWorkspace(
            db: db,
            demo: demo,
            connectivity: connectivity,
            org: const OrgSummary(
              id: LocalDemoBackend.demoOrgId,
              name: 'Branch Manager Demo',
              slug: 'branch-mgr-demo',
              role: 'location_manager',
              scopedNodeId: LocalDemoBackend.branch1Id,
            ),
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: AdaptiveWorkspaceShell(workspace: ws, sessionStore: session),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        await tester.tap(find.text('Catalog & Setup'));
        await tester.pump(const Duration(milliseconds: 250));

        final addNodeBtn = tester.widget<OutlinedButton>(
          find.widgetWithText(OutlinedButton, 'Add Node'),
        );
        final addPosBtn = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Add POS'),
        );
        expect(addNodeBtn.onPressed, isNull);
        expect(addPosBtn.onPressed, isNotNull);

        await tester.tap(find.text('Products & Packs'));
        await tester.pump(const Duration(milliseconds: 200));
        final addProductBtn = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Add Product'),
        );
        expect(addProductBtn.onPressed, isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          await ws.dispose();
          await session.dispose();
          await db.close();
        });
        await tester.pump(const Duration(milliseconds: 100));
      },
    );
  });

  // Gene - Dec, 25, 2026: regression tests for QA-001 through QA-019 production audit findings
  group('Production QA Fix Regressions (Dec 25)', () {
    test('QA-001: watchLocalPosSalesWithLines emits lines atomically on Online-Only sale', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final demo = LocalDemoBackend();
      final connectivity = DemoConnectivityMonitor(initialOnline: true);
      final ws = await _mountCustomRoleWorkspace(
        db: db,
        demo: demo,
        connectivity: connectivity,
        org: (await demo.listOrganizations()).first,
      );

      final emissions = <List<PosSale>>[];
      final sub = db.transferDao
          .watchLocalPosSalesWithLines(ws.org.id)
          .listen(emissions.add);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      final terminal =
          (await db.catalogDao.watchTerminals(ws.org.id).first).first;
      final sale = await ws.inventoryRepository.recordPosSale(
        orgId: ws.org.id,
        terminal: terminal,
        deviceId: ws.deviceId,
        lines: const [
          PosSaleLineInput(
            productId: LocalDemoBackend.prodWaterId,
            productUomId: LocalDemoBackend.uomWaterPcsId,
            inputQty: 2,
          ),
        ],
      );
      await Future<void>.delayed(const Duration(milliseconds: 60));
      await sub.cancel();

      final matching = emissions
          .expand((list) => list)
          .where((s) => s.id == sale.id)
          .toList();
      expect(matching, isNotEmpty);
      expect(matching.every((s) => s.lines.length == 1), isTrue);

      await ws.dispose();
      await db.close();
    });

    test(
      'QA-006: applyPullPage deletes tombstoned barcodes and products',
      () async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        final demo = LocalDemoBackend();
        final pull1 = await demo.pullChanges(
          orgId: LocalDemoBackend.demoOrgId,
          cursor: 0,
        );
        await db.syncOutboxDao.applyPullPage(
          LocalDemoBackend.demoOrgId,
          'org',
          pull1,
        );
        expect(
          await db.catalogDao.resolveBarcode(
            LocalDemoBackend.demoOrgId,
            '480000100001',
          ),
          isNotNull,
        );

        await db.syncOutboxDao.applyPullPage(
          LocalDemoBackend.demoOrgId,
          'org',
          SyncPullResponse(
            nextCursor: pull1.nextCursor + 1,
            hasMore: false,
            tombstones: const [
              SyncTombstone(
                tableName: 'product_barcodes',
                recordId: 'bc-1',
                syncSeq: 999999,
              ),
              SyncTombstone(
                tableName: 'products',
                recordId: LocalDemoBackend.prodChipsId,
                syncSeq: 1000000,
              ),
            ],
          ),
        );

        expect(
          await db.catalogDao.resolveBarcode(
            LocalDemoBackend.demoOrgId,
            '480000100001',
          ),
          isNull,
        );
        expect(
          await db.catalogDao.getProductById(
            LocalDemoBackend.demoOrgId,
            LocalDemoBackend.prodChipsId,
          ),
          isNull,
        );
        await db.close();
      },
    );

    test('QA-007: demo blocks deactivating active parents/terminals and NodeTreeStore prevents orphaned subtrees', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final demo = LocalDemoBackend();

      await expectLater(
        demo.updateStockNode(
          orgId: LocalDemoBackend.demoOrgId,
          nodeId: LocalDemoBackend.whMainId,
          name: 'Main Warehouse',
          allowNegativeStock: false,
          isActive: false,
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('NODE_HAS_ACTIVE_CHILDREN'),
          ),
        ),
      );

      await expectLater(
        demo.updateStockNode(
          orgId: LocalDemoBackend.demoOrgId,
          nodeId: LocalDemoBackend.deptRetailId,
          name: 'Retail Floor',
          allowNegativeStock: false,
          isActive: false,
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('NODE_HAS_ACTIVE_CHILDREN'),
          ),
        ),
      );

      await expectLater(
        demo.updateStockNode(
          orgId: LocalDemoBackend.demoOrgId,
          nodeId: LocalDemoBackend.outlet2Id,
          name: 'South Outlet 2',
          allowNegativeStock: false,
          isActive: false,
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('NODE_HAS_ACTIVE_TERMINALS'),
          ),
        ),
      );

      // If an inactive parent arrives in Drift, its active child must still appear in rootNodes.
      await db.syncOutboxDao.applyPullPage(
        LocalDemoBackend.demoOrgId,
        'org',
        const SyncPullResponse(
          nextCursor: 10,
          hasMore: false,
          stockNodes: [
            StockNode(
              id: 'inactive-parent',
              orgId: LocalDemoBackend.demoOrgId,
              parentId: null,
              nodeType: StockNodeType.warehouse,
              code: 'OLD_WH',
              name: 'Old Warehouse',
              isSystem: false,
              allowNegativeStock: false,
              isActive: false,
              syncSeq: 1,
            ),
            StockNode(
              id: 'active-child',
              orgId: LocalDemoBackend.demoOrgId,
              parentId: 'inactive-parent',
              nodeType: StockNodeType.location,
              code: 'LIVE_BR',
              name: 'Live Branch',
              isSystem: false,
              allowNegativeStock: false,
              isActive: true,
              syncSeq: 2,
            ),
          ],
        ),
      );
      final treeStore = NodeTreeStore(
        db: db,
        orgId: LocalDemoBackend.demoOrgId,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(
        treeStore.rootNodes.value.any((n) => n.id == 'active-child'),
        isTrue,
      );
      await treeStore.dispose();
      await db.close();
    });

    test('QA-008 & QA-009: clearAllOrgData wipes multiple orgs and rejected pos_return restores sale status', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      await db.syncOutboxDao.applyPullPage(
        'org-a',
        'org',
        const SyncPullResponse(
          nextCursor: 1,
          hasMore: false,
          stockNodes: [
            StockNode(
              id: 'n-a',
              orgId: 'org-a',
              parentId: null,
              nodeType: StockNodeType.warehouse,
              code: 'WH_A',
              name: 'Warehouse A',
              isSystem: false,
              allowNegativeStock: false,
              isActive: true,
              syncSeq: 1,
            ),
          ],
        ),
      );
      await db.syncOutboxDao.applyPullPage(
        'org-b',
        'org',
        const SyncPullResponse(
          nextCursor: 1,
          hasMore: false,
          stockNodes: [
            StockNode(
              id: 'n-b',
              orgId: 'org-b',
              parentId: null,
              nodeType: StockNodeType.warehouse,
              code: 'WH_B',
              name: 'Warehouse B',
              isSystem: false,
              allowNegativeStock: false,
              isActive: true,
              syncSeq: 1,
            ),
          ],
        ),
      );
      await db.syncOutboxDao.clearAllOrgData();
      expect(await db.catalogDao.getNodes('org-a'), isEmpty);
      expect(await db.catalogDao.getNodes('org-b'), isEmpty);

      // QA-009: rejected pos_return reverts refunded local sale back to completed.
      final now = DateTime.now().toUtc();
      await db.transferDao.saveLocalPosSale(
        PosSale(
          id: 'sale-ret-rollback',
          orgId: LocalDemoBackend.demoOrgId,
          posTerminalId: LocalDemoBackend.pos1Id,
          locationNodeId: LocalDemoBackend.deptRetailId,
          stockNodeId: LocalDemoBackend.deptRetailId,
          receiptNo: 'RCP-ROLLBACK',
          totalMinor: 150,
          status: PosSaleStatus.completed,
          idempotencyKey: 'idem-sale-rb',
          soldAt: now,
          lines: const [
            PosSaleLine(
              productId: LocalDemoBackend.prodWaterId,
              productUomId: LocalDemoBackend.uomWaterPcsId,
              inputQty: 1,
              qtyBase: 1,
              unitPriceMinor: 150,
              lineTotalMinor: 150,
            ),
          ],
        ),
      );
      await db.syncOutboxDao.enqueueEvent(
        PosReturnEvent(
          idempotencyKey: 'idem-ret-rb',
          orgId: LocalDemoBackend.demoOrgId,
          deviceId: 'dev-1',
          occurredAt: now,
          posTerminalId: LocalDemoBackend.pos1Id,
          stockNodeId: LocalDemoBackend.deptRetailId,
          originalSaleId: 'sale-ret-rollback',
          markRefunded: true,
          lines: const [
            PosReturnLinePayload(
              productId: LocalDemoBackend.prodWaterId,
              productUomId: LocalDemoBackend.uomWaterPcsId,
              inputQty: 1,
              qtyBase: 1,
              isDamaged: false,
            ),
          ],
        ),
        extraLocalWrites: () =>
            db.transferDao.markLocalSaleRefunded('sale-ret-rollback'),
      );
      await db.syncOutboxDao.applyPushAcks(const [
        SyncEventAck(
          idempotencyKey: 'idem-ret-rb',
          status: SyncAckStatus.rejected,
          errorCode: 'RETURN_EXCEEDS_SOLD',
          errorMessage: 'Rejected by server',
        ),
      ]);
      final restored = await db.transferDao
          .watchLocalPosSalesWithLines(LocalDemoBackend.demoOrgId)
          .first;
      expect(
        restored.firstWhere((s) => s.id == 'sale-ret-rollback').status,
        PosSaleStatus.completed,
      );
      await db.close();
    });

    test('QA-010, QA-011, QA-015, QA-017, QA-019: double-return guard, dark switch contrast, fail-closed scope, partial refund, and qty bounds', () async {
      // QA-011: dark switch selected thumb uses dark ink onAnchor (#0F172A) for >7:1 contrast.
      final darkThumb = AppTheme.darkTheme.switchTheme.thumbColor?.resolve({
        WidgetState.selected,
      });
      expect(darkThumb, const Color(0xFF0F172A));
      expect(
        AppTheme.darkTheme.colorScheme.outline,
        AppColors.controlBorderDark,
      );

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final demo = LocalDemoBackend();
      final connectivity = DemoConnectivityMonitor(initialOnline: true);

      // QA-015: null scopedNodeId on cashier fails closed.
      final unscopedCashier = await _mountCustomRoleWorkspace(
        db: db,
        demo: demo,
        connectivity: connectivity,
        org: const OrgSummary(
          id: LocalDemoBackend.demoOrgId,
          name: 'Unscoped Cashier',
          slug: 'unscoped-cashier',
          role: 'cashier',
          scopedNodeId: null,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(
        unscopedCashier.canAccessNode(LocalDemoBackend.deptRetailId),
        isFalse,
      );
      expect(unscopedCashier.accessiblePhysicalNodes, isEmpty);
      expect(unscopedCashier.posCartStore.accessibleTerminals.value, isEmpty);
      await unscopedCashier.dispose();

      // QA-015: demo backend rejects assigning cashier with null scope.
      await expectLater(
        demo.updateOrgMember(
          orgId: LocalDemoBackend.demoOrgId,
          userId: 'demo-cashier',
          role: 'cashier',
          scopedNodeId: null,
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('SCOPE_REQUIRED'),
          ),
        ),
      );

      // QA-010 & QA-017 & QA-019 on owner workspace.
      final ownerWs = await _mountCustomRoleWorkspace(
        db: db,
        demo: demo,
        connectivity: connectivity,
        org: (await demo.listOrganizations()).first,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final terminal = ownerWs.posCartStore.boundTerminal.value!;

      // QA-010: double-submit guard on submitReturn.
      ownerWs.posCartStore.isSubmitting.value = true;
      await expectLater(
        ownerWs.posCartStore.submitReturn(
          deviceId: ownerWs.deviceId,
          terminal: terminal,
          lines: const [
            PosReturnLineInput(
              productId: LocalDemoBackend.prodWaterId,
              productUomId: LocalDemoBackend.uomWaterPcsId,
              inputQty: 1,
            ),
          ],
        ),
        throwsStateError,
      );
      ownerWs.posCartStore.isSubmitting.value = false;

      // QA-017: partial return does not lock out remaining units on the sale.
      final sale = await ownerWs.inventoryRepository.recordPosSale(
        orgId: ownerWs.org.id,
        terminal: terminal,
        deviceId: ownerWs.deviceId,
        lines: const [
          PosSaleLineInput(
            productId: LocalDemoBackend.prodWaterId,
            productUomId: LocalDemoBackend.uomWaterPcsId,
            inputQty: 2,
          ),
        ],
      );
      await ownerWs.posCartStore.submitReturn(
        deviceId: ownerWs.deviceId,
        terminal: terminal,
        originalSaleId: sale.id,
        markRefunded: true,
        lines: const [
          PosReturnLineInput(
            productId: LocalDemoBackend.prodWaterId,
            productUomId: LocalDemoBackend.uomWaterPcsId,
            inputQty: 1,
          ),
        ],
      );
      final afterPartial = (await demo.listPosSales(
        orgId: ownerWs.org.id,
        terminalId: terminal.id,
      )).firstWhere((s) => s.id == sale.id);
      // Gene - Dec, 30, 2026: Milestone 7 sets partiallyRefunded on partial returns
      // expect(afterPartial.status, PosSaleStatus.completed);
      expect(afterPartial.status, PosSaleStatus.partiallyRefunded);

      await ownerWs.posCartStore.submitReturn(
        deviceId: ownerWs.deviceId,
        terminal: terminal,
        originalSaleId: sale.id,
        markRefunded: true,
        lines: const [
          PosReturnLineInput(
            productId: LocalDemoBackend.prodWaterId,
            productUomId: LocalDemoBackend.uomWaterPcsId,
            inputQty: 1,
          ),
        ],
      );
      final afterFull = (await demo.listPosSales(
        orgId: ownerWs.org.id,
        terminalId: terminal.id,
      )).firstWhere((s) => s.id == sale.id);
      expect(afterFull.status, PosSaleStatus.refunded);

      // QA-019: quantity bounds reject overflow quantities.
      await expectLater(
        ownerWs.inventoryRepository.receiveStock(
          orgId: ownerWs.org.id,
          targetNodeId: LocalDemoBackend.whMainId,
          deviceId: ownerWs.deviceId,
          lines: const [
            MovementLineInput(
              productId: LocalDemoBackend.prodWaterId,
              inputQty: InventoryRepository.maxInputQty + 1,
            ),
          ],
        ),
        throwsArgumentError,
      );
      await expectLater(
        ownerWs.inventoryRepository.adjustStock(
          orgId: ownerWs.org.id,
          targetNodeId: LocalDemoBackend.whMainId,
          productId: LocalDemoBackend.prodWaterId,
          deltaBase: InventoryRepository.maxBaseQty + 1,
          deviceId: ownerWs.deviceId,
        ),
        throwsArgumentError,
      );

      await ownerWs.dispose();
      await db.close();
    });

    testWidgets(
      'QA-007 & QA-008 UI: Show inactive surfaces deactivated products and sign-out warns on unsynced outbox',
      (tester) async {
        await _setViewport(tester, const Size(1440, 900));
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        final demo = LocalDemoBackend();
        final connectivity = DemoConnectivityMonitor(initialOnline: true);
        final session = WorkspaceSessionStore(
          db: db,
          isSupabaseConfigured: false,
        );
        await tester.runAsync(() async {
          await session.enterDemoWorkspace(
            backend: demo,
            demoConnectivity: connectivity,
          );
        });

        await tester.pumpWidget(
          GenexyncApp(database: db, sessionStore: session),
        );
        await tester.pump(const Duration(milliseconds: 300));

        // Deactivate Chips via backend + pull, then toggle Show inactive in Catalog & Setup.
        await tester.runAsync(() async {
          await demo.updateProduct(
            orgId: LocalDemoBackend.demoOrgId,
            productId: LocalDemoBackend.prodChipsId,
            name: 'Sea Salt Chips 100g',
            costMinor: 110,
            priceMinor: 220,
            isActive: false,
          );
          await session.activeWorkspace.value!.syncEngine.pullNow();
          await Future<void>.delayed(const Duration(milliseconds: 60));
        });
        await tester.tap(find.text('Catalog & Setup').first);
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.text('Products & Packs'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Sea Salt Chips 100g'), findsNothing);

        await tester.tap(find.text('Show inactive'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Sea Salt Chips 100g'), findsOneWidget);
        expect(find.text('Inactive'), findsOneWidget);

        // Queue an offline event, then tap Exit Demo in Settings and confirm warning dialog appears.
        await tester.runAsync(() async {
          final ws = session.activeWorkspace.value!;
          await ws.settingsStore.setOfflineModeEnabled(true);
          connectivity.setOnline(false);
          await ws.inventoryRepository.receiveStock(
            orgId: ws.org.id,
            targetNodeId: LocalDemoBackend.whMainId,
            deviceId: ws.deviceId,
            lines: const [
              MovementLineInput(
                productId: LocalDemoBackend.prodWaterId,
                inputQty: 1,
              ),
            ],
          );
          await Future<void>.delayed(const Duration(milliseconds: 60));
        });
        await tester.tap(find.text('Settings').first);
        await tester.pump(const Duration(milliseconds: 250));
        await tester.ensureVisible(find.text('Exit Demo'));
        await tester.tap(find.text('Exit Demo'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Unsynced Offline Events'), findsOneWidget);
        expect(find.text('Discard & Sign Out'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pump(const Duration(milliseconds: 200));

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          await session.dispose();
          await db.close();
        });
        await tester.pump(const Duration(milliseconds: 100));
      },
    );

    // Gene - Dec, 25, 2026: verify Flagship Milestone 5 & 6 screens pass overflow and WCAG 2.1 AA checks in light & dark
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets(
        'Flagship modules (Stocktakes, Procurement, Analytics) pass overflow and WCAG (${mode.name})',
        (WidgetTester tester) async {
          await _setViewport(tester, const Size(1440, 900));

          final db = AppDatabase.forTesting(NativeDatabase.memory());
          await db.settingsDao.setThemeModeName(mode.name);
          final session = WorkspaceSessionStore(
            db: db,
            isSupabaseConfigured: false,
          );

          await tester.pumpWidget(
            GenexyncApp(database: db, sessionStore: session),
          );
          await tester.pump(const Duration(milliseconds: 250));
          await tester.tap(find.text('Open Local Demo Workspace'));
          await tester.pump(const Duration(milliseconds: 300));
          await tester.pump(const Duration(milliseconds: 300));

          for (final label in ['Stocktakes', 'Procurement', 'Analytics']) {
            await tester.tap(find.text(label).first);
            await tester.pump(const Duration(milliseconds: 300));
            await tester.pump(const Duration(milliseconds: 300));
            await tester.pump(const Duration(milliseconds: 300));
            expect(tester.takeException(), isNull);
            await _verifyA11y(tester);
          }

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.runAsync(() async {
            await session.dispose();
            await db.close();
          });
          await tester.pump(const Duration(milliseconds: 100));
        },
      );
    }

    // Gene - Dec, 30, 2026: verify Wave 2 tabs/cards pass overflow and WCAG 2.1 AA across mobile, tablet, and desktop in light & dark
    final wave2Viewports = <(String, Size, double)>[
      ('375x812@1.5x', const Size(375, 812), 1.5),
      ('768x1024', const Size(768, 1024), 1.0),
      ('1440x900', const Size(1440, 900), 1.0),
    ];

    for (final vp in wave2Viewports) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets(
          'Wave 2 QA (${vp.$1}, ${mode.name}): AP tab, Intelligence, Printer/PIN/Audit, POS Customer & Receipts pass overflow and WCAG',
          (WidgetTester tester) async {
            await _setViewport(tester, vp.$2, textScale: vp.$3);

            final db = AppDatabase.forTesting(NativeDatabase.memory());
            await db.settingsDao.setThemeModeName(mode.name);
            final demo = LocalDemoBackend();
            final connectivity = DemoConnectivityMonitor(initialOnline: true);
            final session = WorkspaceSessionStore(
              db: db,
              isSupabaseConfigured: false,
            );
            await tester.runAsync(() async {
              await session.enterDemoWorkspace(
                backend: demo,
                demoConnectivity: connectivity,
              );
              final ws = session.activeWorkspace.value!;
              final term = ws.posCartStore.boundTerminal.value;
              if (term != null) {
                await ws.inventoryRepository.recordPosSale(
                  orgId: ws.org.id,
                  terminal: term,
                  deviceId: ws.deviceId,
                  lines: const [
                    PosSaleLineInput(
                      productId: LocalDemoBackend.prodWaterId,
                      productUomId: LocalDemoBackend.uomWaterPcsId,
                      inputQty: 1,
                    ),
                  ],
                );
              }
            });

            await tester.pumpWidget(
              GenexyncApp(database: db, sessionStore: session),
            );
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 120)),
            );
            await tester.pumpAndSettle();

            final router = GoRouter.of(
              tester.element(find.byType(Scaffold).first),
            );

            // 1. Procurement AP tab
            router.go('/procurement?tab=ap');
            await tester.pumpAndSettle();
            expect(
              find.byKey(const ValueKey('ap-aging-strip')),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
            await _verifyA11y(tester);

            // 2. Analytics Intelligence view
            router.go('/analytics?tab=intelligence');
            await tester.pump();
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 150)),
            );
            await tester.pumpAndSettle();
            expect(
              find.byKey(const ValueKey('inventory-intelligence-card')),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
            await _verifyA11y(tester);

            // 3. Settings Printer/PIN/Audit cards
            router.go('/settings?panel=audit');
            await tester.pumpAndSettle();
            expect(
              find.byKey(const ValueKey('settings-panel-printer')),
              findsOneWidget,
            );
            expect(
              find.byKey(const ValueKey('settings-panel-audit')),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
            await _verifyA11y(tester);

            // 4. POS Customer controls + Receipts Return/Void controls
            router.go('/pos?tab=register');
            await tester.pumpAndSettle();
            expect(
              find.byKey(const ValueKey('pos-customer-selector')),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
            await _verifyA11y(tester);

            router.go('/pos?tab=receipts');
            await tester.pump();
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 100)),
            );
            await tester.pumpAndSettle();
            expect(find.text('Recent Receipts & Returns'), findsOneWidget);
            expect(tester.takeException(), isNull);
            await _verifyA11y(tester);

            await tester.pumpWidget(const SizedBox.shrink());
            await tester.runAsync(() async {
              await session.dispose();
              await db.close();
            });
            await tester.pump(const Duration(milliseconds: 100));
          },
        );
      }
    }
  });
}
