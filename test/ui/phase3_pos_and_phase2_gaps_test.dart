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
    'Phase 2 & 3 Desktop (1280x800): receive validation, POS scan/checkout/return, ledger, and barcodes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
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

      // 1. Overview Stock Ledger tab loads seeded entries
      await tester.tap(find.text('Stock Ledger'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Stock Movement Ledger'), findsOneWidget);
      expect(find.textContaining('Initial demo opening balance'), findsWidgets);

      // 2. Receive & Verify disables Confirm Receipt on blank/excess input (#4)
      await tester.tap(find.text('Transfers'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.textContaining('Disp: 48'), findsOneWidget);
      await tester.tap(find.text('Receive & Verify'));
      await tester.pump(const Duration(milliseconds: 250));

      await tester.enterText(
        find.byKey(const ValueKey('recv-${LocalDemoBackend.prodWaterId}')),
        '999',
      );
      await tester.pump(const Duration(milliseconds: 150));
      final confirmButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Confirm Receipt'),
      );
      expect(confirmButton.onPressed, isNull);
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 200));

      // 3. Catalog shows barcode chips on Products & Packs tab
      await tester.tap(find.text('Catalog & Setup'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text('Products & Packs'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.textContaining('480000100024'), findsOneWidget);

      // 4. Phase 3 Hybrid POS: scan case barcode, complete sale, verify receipt and return
      await tester.tap(find.text('POS'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Shared Pool'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('pos-barcode-field')),
        '480000100024',
      );
      await tester.tap(find.byKey(const ValueKey('pos-scan-button')));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text(r'$32.00'), findsWidgets);

      await tester.ensureVisible(
        find.byKey(const ValueKey('pos-complete-sale')),
      );
      await tester.tap(find.byKey(const ValueKey('pos-complete-sale')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Receipt RCP-'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 250));

      // Open Receipts tab and process a damaged return
      await tester.tap(find.text('Receipts'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Return'), findsOneWidget);
      await tester.tap(find.text('Return'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.byKey(const ValueKey('ret-dmg-0')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Post Return'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('refunded'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await session.dispose();
        await db.close();
      });
      await tester.pump(const Duration(milliseconds: 100));
    },
  );

  testWidgets(
    'Phase 3 Mobile (390x844): all 6 bottom tabs render without layout overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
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

      for (final tabLabel in [
        'Overview',
        'POS',
        'Receive',
        'Transfers',
        'Catalog',
        'Settings',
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
