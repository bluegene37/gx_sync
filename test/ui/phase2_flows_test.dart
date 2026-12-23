import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/app/genexync_app.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/widgets/genexync_logo.dart';
import 'package:material_ui/material_ui.dart';

// import 'package:gx_sync/app/gx_sync_app.dart';
// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/services/local_demo_backend.dart';
// import 'package:gx_sync/core/state/workspace_session_store.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets('Phase 2 Desktop (1280x800) end-to-end management workflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final session = WorkspaceSessionStore(db: db, isSupabaseConfigured: false);

    // Gene - Dec, 8, 2026: boot GenexyncApp and check GenexyncLogo in desktop flow
    await tester.pumpWidget(GenexyncApp(database: db, sessionStore: session));
    // await tester.pumpWidget(GxSyncApp(database: db, sessionStore: session));
    await tester.pump(const Duration(milliseconds: 100));

    // 1. Enter Local Demo Workspace from entry screen
    expect(find.byType(GenexyncLogo), findsAtLeastNWidgets(1));
    expect(find.text('Open Local Demo Workspace'), findsOneWidget);
    await tester.tap(find.text('Open Local Demo Workspace'));
    await tester.pump(const Duration(milliseconds: 300));

    // Verify Overview hierarchy & rollup
    expect(find.text('Warehouse & Location Tree'), findsOneWidget);
    expect(find.text('Main Warehouse'), findsWidgets);
    expect(find.text('North Sub-Warehouse'), findsOneWidget);
    expect(find.text('Mall Branch 1'), findsOneWidget);
    expect(find.text('Dedicated'), findsOneWidget);
    expect(find.text('864 pcs'), findsOneWidget);

    // 2. Navigate to Receive & Adjust and receive 1 case (24 pcs)
    await tester.tap(find.text('Receive & Adjust'));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Inbound Receiving (Supplier -> Node)'), findsOneWidget);

    await tester.ensureVisible(find.text('Post Inbound Receipt'));
    await tester.tap(find.text('Post Inbound Receipt'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Received +24 base units'), findsOneWidget);

    // 3. Navigate to Transfers and verify receipt with damage + shortage
    await tester.tap(find.text('Transfers'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('TRF-DEMO-001'), findsOneWidget);

    await tester.tap(find.text('Receive & Verify'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.enterText(
      find.byKey(const ValueKey('recv-${LocalDemoBackend.prodWaterId}')),
      '40',
    );
    await tester.enterText(
      find.byKey(const ValueKey('dmg-${LocalDemoBackend.prodWaterId}')),
      '3',
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Shortage: 5'), findsOneWidget);

    await tester.tap(find.text('Confirm Receipt'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Partial / Variance'), findsWidgets);

    // 4. Navigate to Catalog & Setup and create a Dedicated POS terminal
    await tester.tap(find.text('Catalog & Setup'));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('Add POS'));
    await tester.pump(const Duration(milliseconds: 200));

    await tester.enterText(
      find.byKey(const ValueKey('pos-code-field')),
      'POS-09',
    );
    await tester.enterText(
      find.byKey(const ValueKey('pos-name-field')),
      'Espresso Stand',
    );
    await tester.tap(find.byKey(const ValueKey('pos-dedicated-switch')));
    await tester.pump(const Duration(milliseconds: 150));

    await tester.tap(find.text('Create POS'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('POS-09 · Espresso Stand'), findsOneWidget);

    // 5. Navigate to Settings and toggle Offline Mode + Dark Theme
    await tester.tap(find.text('Settings'));
    await tester.pump(const Duration(milliseconds: 250));

    await tester.tap(find.text('Offline Mode'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(await db.settingsDao.getOfflineModeEnabled(), isTrue);

    await tester.tap(find.text('Dark'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(await db.settingsDao.getThemeModeName(), 'dark');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await session.dispose();
      await db.close();
    });
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets(
    'Phase 2 Mobile (390x844) navigates all 5 bottom tabs without layout overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );

      // Gene - Dec, 8, 2026: boot GenexyncApp in mobile flow
      await tester.pumpWidget(GenexyncApp(database: db, sessionStore: session));
      // await tester.pumpWidget(GxSyncApp(database: db, sessionStore: session));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.text('Open Local Demo Workspace'));
      await tester.pump(const Duration(milliseconds: 300));

      // Bottom NavigationBar renders on compact widths
      expect(find.byType(NavigationBar), findsOneWidget);

      for (final tabLabel in [
        'Receive',
        'Transfers',
        'Catalog',
        'Settings',
        'Overview',
      ]) {
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(tabLabel),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(tester.takeException(), isNull);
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
