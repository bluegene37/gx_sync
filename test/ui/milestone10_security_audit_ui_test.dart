// Gene - Dec, 30, 2026: Milestone 10 UI tests for thermal printer profile, floor PINs, audit trail, register lock, wedge scanner, and cashier manager overrides
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/app/genexync_app.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/repositories/catalog_repository.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/services/esc_pos_encoder.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/services/printer/printer_transport.dart';
import 'package:genexync/core/services/workspace_admin_service.dart';
import 'package:genexync/core/state/catalog_store.dart';
import 'package:genexync/core/state/crm_store.dart';
import 'package:genexync/core/state/inventory_store.dart';
import 'package:genexync/core/state/node_tree_store.dart';
import 'package:genexync/core/state/org_settings_store.dart';
import 'package:genexync/core/state/pos_cart_store.dart';
import 'package:genexync/core/state/settings_store.dart';
import 'package:genexync/core/state/sync_status_store.dart';
import 'package:genexync/core/state/transfer_store.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/core/sync/sync_engine.dart';
import 'package:genexync/ui/features/pos/pos_terminal_screen.dart';
import 'package:genexync/ui/features/receiving/receive_adjust_screen.dart';
import 'package:genexync/ui/features/stocktakes/stocktakes_screen.dart';
import 'package:genexync/ui/features/transfers/transfers_screen.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _settleAsync(WidgetTester tester, {int rounds = 5}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

Future<void> _simulateHidScan(
  ActiveWorkspace ws,
  String barcode, {
  bool editableFocused = false,
}) async {
  var t = DateTime.now();
  for (var i = 0; i < barcode.length; i++) {
    t = t.add(const Duration(milliseconds: 10));
    ws.hidScanner.handleKeyData(
      key: LogicalKeyboardKey(0x30 + i),
      character: barcode[i],
      isKeyDown: true,
      timestamp: t,
      editableTextFocused: editableFocused,
    );
  }
  ws.hidScanner.handleKeyData(
    key: LogicalKeyboardKey.enter,
    character: '\n',
    isKeyDown: true,
    timestamp: t.add(const Duration(milliseconds: 10)),
    editableTextFocused: editableFocused,
  );
}

Future<ActiveWorkspace> _mountCashierWorkspace(AppDatabase db) async {
  final demo = LocalDemoBackend();
  final connectivity = DemoConnectivityMonitor(initialOnline: true);
  const org = OrgSummary(
    id: LocalDemoBackend.demoOrgId,
    name: 'Acme Cashier Scope',
    slug: 'acme-cashier',
    role: 'cashier',
    scopedNodeId: LocalDemoBackend.deptRetailId,
  );

  final engine = SyncEngine(
    db: db,
    remote: demo,
    connectivity: connectivity,
    orgId: org.id,
    deviceId: 'cashier-dev-1',
    scopedNodeId: org.scopedNodeId,
    realtimeListener: demo.realtimeListener,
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
  final orgSettingsStore = OrgSettingsStore(db: db, orgId: org.id);
  final crmStore = CrmStore(db: db, orgId: org.id);
  final posCartStore = PosCartStore(
    db: db,
    orgId: org.id,
    nodeTreeStore: nodeTreeStore,
    catalogStore: catalogStore,
    inventoryRepository: inventoryRepo,
    orgSettingsStore: orgSettingsStore,
    crmStore: crmStore,
    scopedNodeId: org.scopedNodeId,
    orgRole: org.role,
  );

  await engine.start();
  await engine.pullNow();

  return ActiveWorkspace(
    org: org,
    isDemoMode: true,
    deviceId: 'cashier-dev-1',
    currentUserId: 'demo-cashier',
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
    crmStore: crmStore,
    orgSettingsStore: orgSettingsStore,
    posCartStore: posCartStore,
    connectivity: connectivity,
    demoConnectivity: connectivity,
  );
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets(
    'Settings: Printer & Pins card persists profile, sets/clears floor PIN, and Audit Trail filters & copies CSV',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );

      await tester.pumpWidget(GenexyncApp(database: db, sessionStore: session));
      await tester.pump(const Duration(milliseconds: 150));

      await tester.tap(find.text('Open Local Demo Workspace'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 120)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      // Configure Printer Profile to TCP 9100 + 58mm + Kick Drawer
      final tcpOption = find.text('TCP/IP Port 9100');
      await tester.ensureVisible(tcpOption);
      await tester.tap(tcpOption);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('printer-host-input')),
        '192.168.1.88',
      );
      await tester.enterText(
        find.byKey(const ValueKey('printer-port-input')),
        '9100',
      );
      await tester.tap(find.text('58mm'));
      await tester.pumpAndSettle();

      final kickSwitch = find.byKey(
        const ValueKey('printer-kick-drawer-switch'),
      );
      await tester.ensureVisible(kickSwitch);
      await tester.tap(kickSwitch);
      await tester.pumpAndSettle();

      final savePrinterBtn = find.byKey(
        const ValueKey('save-printer-profile-btn'),
      );
      await tester.ensureVisible(savePrinterBtn);
      await tester.tap(savePrinterBtn);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      final ws = session.activeWorkspace.value!;
      expect(
        ws.settingsStore.printerProfile.value.mode,
        PrinterTransportMode.tcpRaw,
      );
      expect(ws.settingsStore.printerProfile.value.host, '192.168.1.88');
      expect(
        ws.settingsStore.printerProfile.value.paperWidth,
        ThermalPaperWidth.mm58,
      );
      expect(ws.settingsStore.printerProfile.value.kickDrawerOnCash, isTrue);

      // Set Floor PIN for current user
      final pinField = find.byKey(const ValueKey('my-floor-pin-input'));
      await tester.ensureVisible(pinField);
      await tester.enterText(pinField, '4826');
      await tester.tap(find.byKey(const ValueKey('set-my-pin-btn')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();

      // Verify Audit Trail Card shows pin_set and supports search & Copy CSV
      final auditSearch = find.byKey(const ValueKey('audit-search-input'));
      await tester.ensureVisible(auditSearch);
      await tester.enterText(auditSearch, 'floor PIN');
      await tester.pumpAndSettle();
      expect(find.textContaining('pin_set'), findsWidgets);

      final copyCsvBtn = find.byKey(const ValueKey('audit-copy-csv-btn'));
      await tester.ensureVisible(copyCsvBtn);
      await tester.tap(copyCsvBtn);
      await tester.pumpAndSettle();

      // Clear Floor PIN
      final clearPinBtn = find.byKey(const ValueKey('clear-my-pin-btn'));
      await tester.ensureVisible(clearPinBtn);
      await tester.tap(clearPinBtn);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('pin_cleared'), findsWidgets);

      await tester.runAsync(() async {
        await session.dispose();
        await db.close();
      });
    },
  );

  testWidgets(
    'POS Register Lock overlay, Direct Thermal Print button, and global HID wedge subscriptions across 4 screens',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );

      await tester.pumpWidget(GenexyncApp(database: db, sessionStore: session));
      await tester.pump(const Duration(milliseconds: 150));

      await tester.tap(find.text('Open Local Demo Workspace'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 120)),
      );
      await tester.pumpAndSettle();

      final ws = session.activeWorkspace.value!;
      await tester.runAsync(
        () => ws.settingsStore.setPrinterProfile(
          const PrinterProfile(
            mode: PrinterTransportMode.tcpRaw,
            host: '192.168.1.99',
            port: 9100,
          ),
        ),
      );

      // Go to POS
      await tester.tap(find.text('POS'));
      await tester.pumpAndSettle();

      // Lock register
      await tester.tap(find.byKey(const ValueKey('pos-lock-register-btn')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Register Locked'), findsOneWidget);

      // Wrong PIN rejected
      await tester.enterText(
        find.byKey(const ValueKey('pin-input-field')),
        '9999',
      );
      await tester.tap(find.byKey(const ValueKey('pin-key-submit')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Invalid PIN'), findsOneWidget);
      expect(find.text('Register Locked'), findsOneWidget);

      // Valid owner PIN 1234 unlocks
      await tester.enterText(
        find.byKey(const ValueKey('pin-input-field')),
        '1234',
      );
      await tester.tap(find.byKey(const ValueKey('pin-key-submit')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Register Locked'), findsNothing);

      // HID Wedge scan adds Water Case (480000100024) to POS cart
      await _simulateHidScan(ws, '480000100024');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pumpAndSettle();
      expect(ws.posCartStore.cartLines.value, hasLength(1));

      // Complete sale -> ReceiptPreviewDialog shows Direct Thermal Print button
      await tester.tap(find.byKey(const ValueKey('pos-complete-sale')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('receipt-direct-print-btn')),
        findsOneWidget,
      );
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // Receive & Adjust screen HID scan selects scanned SKU/UOM
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ReceiveAdjustScreen(workspace: ws)),
        ),
      );
      await tester.pumpAndSettle();
      await _simulateHidScan(ws, '480000200012');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Roast Coffee Beans 250g'), findsWidgets);

      // Stocktakes screen HID scan increments counted qty
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: StocktakesScreen(workspace: ws)),
        ),
      );
      await tester.pumpAndSettle();
      await _simulateHidScan(ws, '480000100006');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Counted: 1 SKU(s)'), findsOneWidget);

      // Transfers screen HID scan adds scanned SKU to transfer lines
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: TransfersScreen(workspace: ws)),
        ),
      );
      await tester.pumpAndSettle();
      await _simulateHidScan(ws, '480000300020');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Sea Salt Chips 100g'), findsWidgets);

      await tester.runAsync(() async {
        await session.dispose();
        await db.close();
      });
    },
  );

  testWidgets(
    'Cashier Manager Override: excessive discount, manual price override, receipt void, and shift variance close',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      late ActiveWorkspace ws;
      await tester.runAsync(() async {
        ws = await _mountCashierWorkspace(db);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: PosTerminalScreen(workspace: ws)),
        ),
      );
      await tester.pumpAndSettle();

      // Add Bottled Water to cart
      final addWater = find.bySemanticsLabel(RegExp('Add Bottled Water 500ml'));
      await tester.ensureVisible(addWater.first);
      await tester.tap(addWater.first);
      await tester.pumpAndSettle();

      // 1. Cashier attempts manual unit price override -> prompts Manager Override PIN
      await tester.tap(find.byKey(const ValueKey('pos-edit-price-0')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('pos-manual-price-input')),
        '1.00',
      );
      await tester.tap(find.text('Apply Price'));
      await tester.pumpAndSettle();

      // Manager Override dialog opens; cashier PIN 0000 fails, manager PIN 1234 succeeds
      expect(find.text('Manager Override Required'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('pin-input-field')),
        '0000',
      );
      await tester.tap(find.byKey(const ValueKey('pin-key-submit')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Manager role required'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('pin-input-field')),
        '1234',
      );
      await tester.tap(find.byKey(const ValueKey('pin-key-submit')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pumpAndSettle();
      expect(ws.posCartStore.cartLines.value.single.unitPriceMinor, 100);

      // Clear cart and test 2: Cashier attempts 25% discount (> 10% default cap) in TenderCheckoutDialog
      ws.posCartStore.clearCart();
      await tester.pumpAndSettle();
      await tester.tap(addWater.first);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('pos-tender-pay')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('tender-discount-pct')),
        '25',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Exact '));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tender-confirm-sale')));
      await tester.pumpAndSettle();

      // Manager Override required for >10% discount
      expect(find.text('Manager Override Required'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('pin-input-field')),
        '1234',
      );
      await tester.tap(find.byKey(const ValueKey('pin-key-submit')));
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();

      // Close Receipt dialog
      expect(find.text('Done'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // 3. Cashier attempts Receipt Void in PosReturnAndVoidDialog -> prompts Manager Override
      await tester.tap(find.text('Receipts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Return').first);
      await tester.pumpAndSettle();

      final voidBtn = find.byKey(const ValueKey('ret-void-receipt'));
      await tester.ensureVisible(voidBtn);
      await tester.tap(voidBtn);
      await tester.pumpAndSettle();
      expect(find.text('Manager Override Required'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('pin-input-field')),
        '1234',
      );
      await tester.tap(find.byKey(const ValueKey('pin-key-submit')));
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();

      // 4. Cashier opens shift then closes with variance -> prompts Manager Override
      await tester.tap(find.byKey(const ValueKey('pos-shift-button')));
      await _settleAsync(tester, rounds: 2);
      await tester.tap(find.byKey(const ValueKey('shift-open-submit')));
      await _settleAsync(tester);

      await tester.enterText(
        find.byKey(const ValueKey('shift-counted-cash')),
        '95.00',
      );
      final closeShiftBtn = find.byKey(const ValueKey('shift-close-submit'));
      await tester.ensureVisible(closeShiftBtn);
      await tester.pumpAndSettle();
      await tester.tap(closeShiftBtn);
      await tester.pumpAndSettle();
      expect(find.text('Manager Override Required'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('pin-input-field')),
        '1234',
      );
      await tester.tap(find.byKey(const ValueKey('pin-key-submit')));
      await _settleAsync(tester);
      expect(find.text('Recent Closed Shifts'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      final logs = await ws.adminService.listAuditLogs(orgId: ws.org.id);
      expect(logs.any((l) => l.action == 'pos_override_sale'), isTrue);
      expect(logs.any((l) => l.action == 'pos_void'), isTrue);
      expect(logs.any((l) => l.action == 'pos_shift_variance'), isTrue);

      await tester.runAsync(() async {
        await ws.dispose();
        await db.close();
      });
    },
  );
}
