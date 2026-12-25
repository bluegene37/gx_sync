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
    'Milestone 4 Commercial POS: shift lifecycle, split tender + discount + thermal preview, and parked cart recall',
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

      // Navigate to POS
      await tester.tap(find.text('POS'));
      await tester.pump(const Duration(milliseconds: 250));

      // 1. Open Cashier Shift ($100.00 opening float)
      await tester.tap(find.byKey(const ValueKey('pos-shift-button')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byKey(const ValueKey('shift-open-submit')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('shift-open-submit')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Shift Open'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Shift Open'), findsOneWidget);

      // 2. Scan Water Case ($32.00 + 8% demo tax) and split-pay with 10% cart discount
      await tester.enterText(
        find.byKey(const ValueKey('pos-barcode-field')),
        '480000100024',
      );
      await tester.tap(find.byKey(const ValueKey('pos-scan-button')));
      await tester.pump(const Duration(milliseconds: 250));

      // Park cart and recall it from Drift
      await tester.ensureVisible(find.byKey(const ValueKey('pos-hold-cart')));
      await tester.tap(find.byKey(const ValueKey('pos-hold-cart')));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Held (1)'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('pos-held-button')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Recall'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Cart (1)'), findsOneWidget);

      // Open Tender / Split Pay dialog
      await tester.ensureVisible(find.byKey(const ValueKey('pos-tender-pay')));
      await tester.tap(find.byKey(const ValueKey('pos-tender-pay')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));

      // Apply 10% cart discount ($32.00 - $3.20 = $28.80; + 8% tax $2.30 = $31.10)
      await tester.enterText(
        find.byKey(const ValueKey('tender-discount-pct')),
        '10',
      );
      await tester.pump(const Duration(milliseconds: 150));

      // Add $20.00 Cash
      await tester.enterText(
        find.byKey(const ValueKey('tender-amount-input')),
        '20.00',
      );
      await tester.tap(find.byKey(const ValueKey('tender-add-payment')));
      await tester.pump(const Duration(milliseconds: 150));

      // Switch to Card and pay remaining $11.10
      await tester.tap(find.text('Card'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const ValueKey('tender-add-payment')));
      await tester.pump(const Duration(milliseconds: 150));

      // Complete split-tender sale
      await tester.tap(find.byKey(const ValueKey('tender-confirm-sale')));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.textContaining('Receipt RCP-'), findsOneWidget);

      // Toggle Thermal 80mm preview inside commercial receipt dialog
      await tester.tap(find.text('Thermal 80mm'));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Standard View'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 200));

      // 3. Close shift and verify reconciliation variance shows
      await tester.tap(find.byKey(const ValueKey('pos-shift-button')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.ensureVisible(
        find.byKey(const ValueKey('shift-counted-cash')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('shift-counted-cash')),
        '119.00',
      );
      await tester.tap(find.byKey(const ValueKey('shift-close-submit')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Recent Closed Shifts'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 200));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await session.dispose();
        await db.close();
      });
      await tester.pump(const Duration(milliseconds: 100));
    },
  );
}
