// Gene - Dec, 30, 2026: Milestone 8 UI tests for Customers & Promos admin dialog, POS tier pricing, promo/loyalty checkout, and store-credit tender/return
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
    'Milestone 8 CRM & POS UI: create customer, top up store credit, configure tier price & promo, checkout with store credit, and return to store credit',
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

      // 1. Open Catalog & Setup -> Customers & Promos dialog
      await tester.tap(find.text('Catalog & Setup'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.byKey(const ValueKey('catalog-customers-promos-button')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('catalog-customers-promos-button')),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Customers & Promotions'), findsOneWidget);

      // Add a VIP customer and top up credit
      await tester.tap(find.byKey(const ValueKey('crm-add-customer-btn')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.enterText(
        find.byKey(const ValueKey('crm-cust-code')),
        'VIP-UI',
      );
      await tester.enterText(
        find.byKey(const ValueKey('crm-cust-name')),
        'Elena UI',
      );
      await tester.tap(find.widgetWithText(ChoiceChip, 'VIP').last);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const ValueKey('crm-save-customer')));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Elena UI'), findsWidgets);

      // Top up store credit by $25.00
      await tester.tap(find.byKey(const ValueKey('crm-topup-btn')).first);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.enterText(
        find.byKey(const ValueKey('crm-adjust-amount')),
        '25.00',
      );
      await tester.tap(find.byKey(const ValueKey('crm-adjust-submit')));
      await tester.pump(const Duration(milliseconds: 300));

      // Switch to Tier Prices tab and verify UI renders
      await tester.tap(find.text('Tier Prices'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        find.byKey(const ValueKey('crm-tier-price-input')),
        findsOneWidget,
      );

      // Switch to Promotions tab and create promo CODE10
      await tester.tap(find.text('Promotions'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('crm-add-promo-btn')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.enterText(
        find.byKey(const ValueKey('crm-promo-code')),
        'UI10',
      );
      await tester.enterText(
        find.byKey(const ValueKey('crm-promo-name')),
        'UI 10% Off',
      );
      await tester.enterText(
        find.byKey(const ValueKey('crm-promo-value')),
        '10',
      );
      await tester.tap(find.byKey(const ValueKey('crm-save-promo')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('UI10'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pump(const Duration(milliseconds: 250));

      // 2. Navigate to POS, select customer, add Water, apply promo, and pay via Store Credit
      await tester.tap(find.text('POS'));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const ValueKey('pos-customer-selector')));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.textContaining('Elena UI').last);
      await tester.pump(const Duration(milliseconds: 250));

      await tester.enterText(
        find.byKey(const ValueKey('pos-barcode-field')),
        '480000100001',
      );
      await tester.tap(find.byKey(const ValueKey('pos-scan-button')));
      await tester.pump(const Duration(milliseconds: 250));

      // Apply promo code UI10 in cart
      await tester.enterText(
        find.byKey(const ValueKey('pos-promo-input')),
        'UI10',
      );
      await tester.tap(find.byKey(const ValueKey('pos-promo-apply')));
      await tester.pump(const Duration(milliseconds: 200));

      // Open Tender dialog and pay with Store Credit
      await tester.ensureVisible(find.byKey(const ValueKey('pos-tender-pay')));
      await tester.tap(find.byKey(const ValueKey('pos-tender-pay')));
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.text('Store Credit'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.byKey(const ValueKey('tender-add-payment')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.byKey(const ValueKey('tender-confirm-sale')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 250));

      // 3. Return to Store Credit on Receipts tab
      await tester.tap(find.text('Receipts'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text('Return').first);
      await tester.pump(const Duration(milliseconds: 250));

      await tester.ensureVisible(find.text('Store Credit'));
      await tester.tap(find.text('Store Credit'));
      await tester.pump(const Duration(milliseconds: 150));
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
}
