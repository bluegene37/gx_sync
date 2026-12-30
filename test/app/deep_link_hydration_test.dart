// Gene - Dec, 30, 2026: Milestone 12 TDD tests for parameterized deep-link query hydration, drill-down navigation, and expanded Cmd+K palette
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/app/genexync_app.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/ap_audit_models.dart';
import 'package:genexync/core/models/serial_kit_models.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/widgets/command_palette_dialog.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  Future<
    ({AppDatabase db, WorkspaceSessionStore session, LocalDemoBackend demo})
  >
  mountDemoApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final demo = LocalDemoBackend();
    final connectivity = DemoConnectivityMonitor(initialOnline: true);
    final session = WorkspaceSessionStore(db: db, isSupabaseConfigured: false);

    await tester.runAsync(() async {
      await session.enterDemoWorkspace(
        backend: demo,
        demoConnectivity: connectivity,
      );
    });

    await tester.pumpWidget(GenexyncApp(database: db, sessionStore: session));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 120)),
    );
    await tester.pumpAndSettle();

    return (db: db, session: session, demo: demo);
  }

  Future<void> teardownApp(
    WidgetTester tester,
    AppDatabase db,
    WorkspaceSessionStore session,
  ) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await session.dispose();
      await db.close();
    });
    await tester.pump(const Duration(milliseconds: 80));
  }

  testWidgets(
    'parameterized deep-link queries hydrate all 9 branches and update via didUpdateWidget when already mounted',
    (tester) async {
      final ctx = await mountDemoApp(tester);
      final ws = ctx.session.activeWorkspace.value!;
      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));

      // 1. /overview?nodeId=...
      router.go('/overview?nodeId=${LocalDemoBackend.branch1Id}');
      await tester.pumpAndSettle();
      expect(ws.nodeTreeStore.selectedNodeId.value, LocalDemoBackend.branch1Id);

      // Update query on already-mounted Overview branch
      router.go('/overview?nodeId=${LocalDemoBackend.whMainId}');
      await tester.pumpAndSettle();
      expect(ws.nodeTreeStore.selectedNodeId.value, LocalDemoBackend.whMainId);

      // 2. /pos?tab=receipts&terminalId=...&saleId=...
      router.go(
        '/pos?tab=receipts&terminalId=${LocalDemoBackend.pos2Id}&saleId=sample-sale-1',
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Recent Receipts & Returns'), findsOneWidget);
      expect(ws.posCartStore.boundTerminal.value?.id, LocalDemoBackend.pos2Id);

      // Update mounted POS branch back to register on pos1
      router.go('/pos?tab=register&terminalId=${LocalDemoBackend.pos1Id}');
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('pos-barcode-field')), findsOneWidget);
      expect(ws.posCartStore.boundTerminal.value?.id, LocalDemoBackend.pos1Id);

      // 3. /receiving?tab=adjust&productId=... and tab=lots
      router.go(
        '/receiving?tab=adjust&productId=${LocalDemoBackend.prodCoffeeId}',
      );
      await tester.pumpAndSettle();
      expect(find.text('Stocktake & Inventory Adjustment'), findsOneWidget);

      router.go(
        '/receiving?tab=lots&productId=${LocalDemoBackend.prodWaterId}',
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Lots & Expiry'), findsOneWidget);

      // 4. /transfers?transferId=...&fromNodeId=...
      router.go(
        '/transfers?transferId=${LocalDemoBackend.sampleTransferId}&fromNodeId=${LocalDemoBackend.whMainId}',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(
          const ValueKey('transfer-card-${LocalDemoBackend.sampleTransferId}'),
        ),
        findsOneWidget,
      );

      // 5. /stocktakes?nodeId=...
      router.go('/stocktakes?nodeId=${LocalDemoBackend.branch1Id}');
      await tester.pumpAndSettle();
      expect(find.text('Stocktakes & Cycle Counts'), findsOneWidget);

      // 6. /procurement?tab=ap&invoiceId=... and tab=po&poId=...
      await tester.runAsync(() async {
        await ws.db
            .into(ws.db.supplierInvoicesTable)
            .insert(
              SupplierInvoicesTableCompanion(
                id: const Value('inv-dl-1'),
                orgId: Value(ws.org.id),
                supplierId: const Value(LocalDemoBackend.supAquaId),
                poId: const Value(LocalDemoBackend.samplePoId),
                invoiceNo: const Value('BILL-DL-900'),
                status: Value(SupplierInvoiceStatus.open.wire),
                subtotalMinor: const Value(1000),
                taxMinor: const Value(0),
                totalMinor: const Value(1000),
                paidMinor: const Value(0),
                matchVarianceMinor: const Value(0),
                issuedAt: Value(DateTime.utc(2026, 12, 30)),
                createdAt: Value(DateTime.utc(2026, 12, 30)),
              ),
            );
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      router.go('/procurement?tab=ap&invoiceId=inv-dl-1');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('ap-aging-strip')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('ap-invoice-card-inv-dl-1')),
        findsOneWidget,
      );

      router.go('/procurement?tab=po&poId=${LocalDemoBackend.samplePoId}');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('po-card-${LocalDemoBackend.samplePoId}')),
        findsOneWidget,
      );

      // 7. /catalog?tab=products&sku=COFFEE-250
      router.go('/catalog?tab=products&sku=COFFEE-250');
      await tester.pumpAndSettle();
      expect(ws.catalogStore.searchQuery.value, 'COFFEE-250');
      expect(find.text('Roast Coffee Beans 250g'), findsOneWidget);

      // 8. /analytics?days=7&tab=intelligence&nodeId=...
      router.go(
        '/analytics?days=7&tab=intelligence&nodeId=${LocalDemoBackend.whMainId}',
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();
      expect(ws.analyticsStore.periodDays.value, 7);
      expect(
        find.byKey(const ValueKey('inventory-intelligence-card')),
        findsOneWidget,
      );

      // 9. /settings?panel=audit
      router.go('/settings?panel=audit');
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('settings-panel-audit')),
        findsOneWidget,
      );

      await teardownApp(tester, ctx.db, ctx.session);
    },
  );

  testWidgets(
    'expanded CommandPaletteDialog indexes Customers, Serials, POs, AP Invoices, and Wave 2 destinations',
    (tester) async {
      final ctx = await mountDemoApp(tester);
      final ws = ctx.session.activeWorkspace.value!;

      await tester.runAsync(() async {
        await ws.db
            .into(ws.db.inventorySerialsTable)
            .insert(
              InventorySerialsTableCompanion(
                id: const Value('ser-cmd-1'),
                orgId: Value(ws.org.id),
                productId: const Value(LocalDemoBackend.prodCoffeeId),
                serialNo: const Value('SN-PALETTE-777'),
                nodeId: const Value(LocalDemoBackend.whMainId),
                status: Value(SerialStatus.inStock.wire),
                updatedAt: Value(DateTime.utc(2026, 12, 30)),
              ),
            );
        await ws.db
            .into(ws.db.supplierInvoicesTable)
            .insert(
              SupplierInvoicesTableCompanion(
                id: const Value('inv-cmd-1'),
                orgId: Value(ws.org.id),
                supplierId: const Value(LocalDemoBackend.supAquaId),
                poId: const Value(LocalDemoBackend.samplePoId),
                invoiceNo: const Value('BILL-CMD-555'),
                status: Value(SupplierInvoiceStatus.open.wire),
                subtotalMinor: const Value(2500),
                taxMinor: const Value(0),
                totalMinor: const Value(2500),
                paidMinor: const Value(0),
                matchVarianceMinor: const Value(0),
                issuedAt: Value(DateTime.utc(2026, 12, 30)),
                createdAt: Value(DateTime.utc(2026, 12, 30)),
              ),
            );
        await Future<void>.delayed(const Duration(milliseconds: 80));
      });

      // Open Command Palette
      await tester.tap(find.byKey(const ValueKey('open-command-palette')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pumpAndSettle();

      // Search Wave 2 quick destination: Governance Audit Trail -> /settings?panel=audit
      await tester.enterText(
        find.byKey(const ValueKey('command-palette-input')),
        'Governance Audit',
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(CommandPaletteDialog),
          matching: find.text('Governance Audit Trail'),
        ),
        findsOneWidget,
      );

      // Search Serial number -> /catalog?tab=products&sku=...
      await tester.enterText(
        find.byKey(const ValueKey('command-palette-input')),
        'SN-PALETTE-777',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('cmd-serial-ser-cmd-1')),
        findsOneWidget,
      );

      // Search Customer -> /catalog?tab=customers
      await tester.enterText(
        find.byKey(const ValueKey('command-palette-input')),
        'VIP',
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.textContaining('VIP'),
        ),
        findsWidgets,
      );

      // Search Purchase Order -> /procurement?tab=po&poId=...
      await tester.enterText(
        find.byKey(const ValueKey('command-palette-input')),
        'PO-2026',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('cmd-po-${LocalDemoBackend.samplePoId}')),
        findsOneWidget,
      );

      // Search Supplier Invoice -> /procurement?tab=ap&invoiceId=...
      await tester.enterText(
        find.byKey(const ValueKey('command-palette-input')),
        'BILL-CMD-555',
      );
      await tester.pumpAndSettle();
      final invItem = find.byKey(const ValueKey('cmd-inv-inv-cmd-1'));
      expect(invItem, findsOneWidget);
      await tester.tap(invItem);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('ap-aging-strip')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('ap-invoice-card-inv-cmd-1')),
        findsOneWidget,
      );

      await teardownApp(tester, ctx.db, ctx.session);
    },
  );

  testWidgets(
    'LowStockAlertsCard and Analytics Top/Dead-Stock drill-down rows navigate to target routes',
    (tester) async {
      final ctx = await mountDemoApp(tester);
      final ws = ctx.session.activeWorkspace.value!;

      // Navigate to Overview and tap the first Low-Stock Alert item.
      final firstAlert = ws.warehouseOpsStore.lowStockAlerts.value.firstOrNull;
      if (firstAlert != null) {
        final alertTile = find.byKey(
          ValueKey(
            'low-stock-item-${firstAlert.nodeId}-${firstAlert.productId}',
          ),
        );
        await tester.ensureVisible(alertTile);
        await tester.tap(alertTile);
        await tester.pumpAndSettle();
        expect(ws.catalogStore.searchQuery.value, firstAlert.sku);
      }

      // Navigate to Analytics and tap a SKU in Inventory Intelligence.
      await tester.tap(find.text('Analytics').first);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 180)),
      );
      await tester.pumpAndSettle();

      final firstMetric =
          ws.analyticsStore.intelligenceMetrics.value.firstOrNull;
      expect(firstMetric, isNotNull);
      final intelTile = find.byKey(
        ValueKey('intelligence-sku-${firstMetric!.sku}'),
      );
      await tester.ensureVisible(intelTile);
      await tester.tap(intelTile);
      await tester.pumpAndSettle();
      expect(ws.catalogStore.searchQuery.value, firstMetric.sku);

      await teardownApp(tester, ctx.db, ctx.session);
    },
  );
}
