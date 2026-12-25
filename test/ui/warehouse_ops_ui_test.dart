import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/app/genexync_app.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets(
    'Milestone 5 Desktop (1280x900): Overview alerts, Stocktake commit, and Procurement GRN',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );

      await tester.pumpWidget(GenexyncApp(database: db, sessionStore: session));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.text('Open Local Demo Workspace'));
      await tester.pump(const Duration(milliseconds: 300));

      // 1. Overview shows Low-Stock Par Alerts & FEFO Expiry Watchlist
      expect(find.textContaining('Low-Stock Par Alerts'), findsOneWidget);
      expect(find.textContaining('FEFO Expiry Watchlist'), findsOneWidget);

      // 2. Navigate to Stocktakes and commit a count
      await tester.tap(find.text('Stocktakes'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Stocktakes & Cycle Counts'), findsOneWidget);

      await tester.enterText(
        find.byKey(
          const ValueKey('stocktake-count-${LocalDemoBackend.prodWaterId}'),
        ),
        '470',
      );
      await tester.pump(const Duration(milliseconds: 150));
      await tester.ensureVisible(
        find.byKey(const ValueKey('stocktake-commit-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('stocktake-commit-btn')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('STK-'), findsWidgets);

      // 3. Navigate to Procurement and receive seeded PO
      await tester.tap(find.text('Procurement'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Procurement & Suppliers'), findsOneWidget);
      expect(find.textContaining('PO-2026-001'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('po-receive-${LocalDemoBackend.samplePoId}')),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.byKey(const ValueKey('grn-confirm-btn')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Received'), findsWidgets);

      // Switch to Suppliers tab
      await tester.tap(find.textContaining('Suppliers ('));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Pacific Beverage Supply'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await session.dispose();
        await db.close();
      });
      await tester.pump(const Duration(milliseconds: 100));
    },
  );
}
