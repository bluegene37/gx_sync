import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/app/genexync_app.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets(
    'Milestone 7 POS & Analytics Offline UI: offline shift, partial return, void receipt, and offline analytics badge',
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

      final ws = session.activeWorkspace.value!;
      await tester.runAsync(() async {
        await db.settingsDao.setOfflineModeEnabled(true);
      });
      ws.demoConnectivity!.setOnline(false);
      await tester.pump(const Duration(milliseconds: 100));

      // 1. Open Cashier Shift while offline
      expect(find.text('POS'), findsOneWidget);
      await tester.tap(find.text('POS'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const ValueKey('pos-shift-button')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byKey(const ValueKey('shift-open-submit')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('shift-open-submit')));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Shift Open'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 200));

      // 2. Complete Sale #1 (2x Bottled Water) offline
      await tester.enterText(
        find.byKey(const ValueKey('pos-barcode-field')),
        '480000100001',
      );
      await tester.tap(find.byKey(const ValueKey('pos-scan-button')));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.enterText(
        find.byKey(const ValueKey('pos-barcode-field')),
        '480000100001',
      );
      await tester.tap(find.byKey(const ValueKey('pos-scan-button')));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Cart (2)'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('pos-complete-sale')),
      );
      await tester.tap(find.byKey(const ValueKey('pos-complete-sale')));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 250));

      // 3. Complete Sale #2 (1x Coffee) offline
      await tester.ensureVisible(
        find.byKey(const ValueKey('pos-barcode-field')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('pos-barcode-field')),
        '480000200001',
      );
      await tester.tap(find.byKey(const ValueKey('pos-scan-button')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.ensureVisible(
        find.byKey(const ValueKey('pos-complete-sale')),
      );
      await tester.tap(find.byKey(const ValueKey('pos-complete-sale')));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 250));

      // 4. Open Receipts & Returns and partially return Sale #1 (1 of 2, Cash)
      await tester.tap(find.text('Receipts'));
      await tester.pump(const Duration(milliseconds: 250));

      final returnButtons = find.text('Return');
      expect(returnButtons, findsNWidgets(2));
      // Sale #1 (2x Water) is older, so it is second (.last) in newest-first order
      await tester.tap(returnButtons.last);
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Original Tender'), findsOneWidget);
      expect(find.text('Cash'), findsOneWidget);
      expect(find.text('Store Credit'), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey('ret-qty-0')), '1');
      await tester.pump(const Duration(milliseconds: 150));
      await tester.ensureVisible(find.text('Cash'));
      await tester.tap(find.text('Cash'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('Post Return'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('partially_refunded'), findsOneWidget);

      // Re-open Sale #1 Return dialog -> Void button disabled because returnedBase > 0
      await tester.tap(find.text('Return').last);
      await tester.pump(const Duration(milliseconds: 250));
      final voidBtnDisabled = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Void Entire Receipt'),
      );
      expect(voidBtnDisabled.onPressed, isNull);
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 200));

      // 5. Void Sale #2 (newest, .first in list)
      await tester.tap(find.text('Return').first);
      await tester.pump(const Duration(milliseconds: 250));
      await tester.enterText(
        find.byKey(const ValueKey('void-reason-input')),
        'Test void reason',
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const ValueKey('ret-void-receipt')));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('voided'), findsOneWidget);

      // 6. Navigate to Analytics while offline -> Local Snapshot (Offline) badge shows
      await tester.tap(find.text('Analytics'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Local Snapshot (Offline)'), findsOneWidget);
      expect(find.text('Analytics & Stock Valuation'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await session.dispose();
        await db.close();
      });
      await tester.pump(const Duration(milliseconds: 100));
    },
  );
}
