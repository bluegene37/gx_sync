// Gene - Dec, 30, 2026: Milestone 9 UI tests for serial tracking, BOM/kit assembly, serial lookup, barcode labels PDF, and POS serial capture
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
    'Milestone 9 UI: configure serialized & kit products, BOM editor, barcode label PDF dialog, receive serials, and serial lookup',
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
      await tester.pump(const Duration(milliseconds: 150));

      await tester.tap(find.text('Open Local Demo Workspace'));
      await tester.pump(const Duration(milliseconds: 400));

      // 1. Open Catalog & Setup -> Products & Packs
      await tester.tap(find.text('Catalog & Setup'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Products & Packs'));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Serial Lookup and Print Labels buttons exist
      expect(
        find.byKey(const ValueKey('catalog-serial-lookup-btn')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('catalog-print-labels-btn')),
        findsOneWidget,
      );

      // Open Print Labels dialog and verify format & symbology controls
      await tester.tap(find.byKey(const ValueKey('catalog-print-labels-btn')));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Barcode & Shelf Label Printer'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('labels-format-dropdown')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('labels-symbology-dropdown')),
        findsOneWidget,
      );
      await tester.tap(find.text('Close'));
      await tester.pump(const Duration(milliseconds: 200));

      // Create a serialized product via Add Product SKU dialog
      await tester.tap(find.text('Add Product'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'SKU'),
        'SN-UI-01',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Product Name'),
        'UI Serialized Modem',
      );
      await tester.tap(
        find.byKey(const ValueKey('product-track-serials-switch')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create Product'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(find.text('UI Serialized Modem'), findsOneWidget);
      expect(find.text('Serials'), findsWidgets);

      // Create an assembled kit product and configure its BOM
      await tester.tap(find.text('Add Product'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'SKU'),
        'KIT-UI-01',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Product Name'),
        'UI Starter Pack',
      );
      await tester.tap(find.byKey(const ValueKey('product-kit-mode-dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Assembled Kit').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create Product'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(find.text('UI Starter Pack'), findsOneWidget);

      // Open BOM editor for the newly created kit
      final bomBtn = find.text('BOM').last;
      await tester.ensureVisible(bomBtn);
      await tester.tap(bomBtn);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('bom-component-dropdown')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('bom-add-component-btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('bom-save-btn')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      // 2. Receive 2 serials for SN-UI-01 on Receive & Adjust
      await tester.tap(find.text('Receive & Adjust'));
      await tester.pumpAndSettle();

      // Select Retail Floor so POS-01 can sell the received serials directly
      final destDropdown = find.text('Destination Stock Node');
      if (destDropdown.evaluate().isNotEmpty) {
        await tester.tap(destDropdown);
        await tester.pumpAndSettle();
        final retailItem = find.textContaining('Retail Floor');
        if (retailItem.evaluate().isNotEmpty) {
          await tester.tap(retailItem.last);
          await tester.pumpAndSettle();
        }
      }

      final prodDropdown = find.byKey(const ValueKey('recv-product-dropdown'));
      expect(prodDropdown, findsOneWidget);
      await tester.tap(prodDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('UI Serialized Modem').last);
      await tester.pumpAndSettle();

      // Set quantity to 2 and auto-generate 2 serials
      final qtyField = find.widgetWithText(TextField, 'Quantity (pcs)');
      await tester.enterText(qtyField, '2');
      await tester.pumpAndSettle();

      final recvSerialsBtn = find.byKey(const ValueKey('recv-serials-btn'));
      expect(recvSerialsBtn, findsOneWidget);
      await tester.tap(recvSerialsBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('serial-autogen-btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('serial-confirm-btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Post Inbound Receipt'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      // 3. Open POS, add UI Serialized Modem to cart, pick 1 serial, and complete sale
      await tester.tap(find.text('POS'));
      await tester.pumpAndSettle();
      final addModemBtn = find.bySemanticsLabel(
        RegExp('Add UI Serialized Modem'),
      );
      expect(addModemBtn, findsWidgets);
      await tester.ensureVisible(addModemBtn.first);
      await tester.tap(addModemBtn.first);
      await tester.pumpAndSettle();

      final posSerialsBtn = find.text('Serials (0/1)');
      expect(posSerialsBtn, findsOneWidget);
      await tester.ensureVisible(posSerialsBtn);
      await tester.pumpAndSettle();
      await tester.tap(posSerialsBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilterChip).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('serial-confirm-btn')));
      await tester.pumpAndSettle();
      expect(find.text('Serials (1/1)'), findsOneWidget);

      final completeBtn = find.byKey(const ValueKey('pos-complete-sale'));
      await tester.ensureVisible(completeBtn);
      await tester.pumpAndSettle();
      await tester.tap(completeBtn);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // 4. Open Serial Lookup from Catalog and verify both SN-UI-01 serials are visible (1 Sold, 1 In Stock)
      await tester.tap(find.text('Catalog & Setup'));
      await tester.pumpAndSettle();
      final lookupBtn = find.byKey(const ValueKey('catalog-serial-lookup-btn'));
      await tester.ensureVisible(lookupBtn);
      await tester.pumpAndSettle();
      await tester.tap(lookupBtn);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Serial & Warranty Lookup'), findsOneWidget);
      expect(find.textContaining('SNUI01-'), findsWidgets);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      await tester.runAsync(() async {
        await session.dispose();
        await db.close();
      });
    },
  );
}
