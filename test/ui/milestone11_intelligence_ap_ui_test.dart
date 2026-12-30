// Gene - Dec, 30, 2026: Milestone 11 TDD UI tests for Inventory Intelligence, Auto-Replenishment, and 3-Way AP Invoices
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
    'AnalyticsScreen renders Inventory Intelligence ABC card & filters, and copies CSV',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );
      addTearDown(() async {
        await tester.runAsync(() async {
          await session.dispose();
          await db.close();
        });
      });

      await tester.pumpWidget(GenexyncApp(database: db, sessionStore: session));
      await tester.pump(const Duration(milliseconds: 150));

      await tester.tap(find.text('Open Local Demo Workspace'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Analytics'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('inventory-intelligence-card')),
        findsOneWidget,
      );
      expect(find.textContaining('ABC Pareto'), findsOneWidget);
      expect(find.byKey(const ValueKey('abc-filter-A')), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('intelligence-copy-csv-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('intelligence-copy-csv-btn')));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Intelligence CSV copied'), findsOneWidget);
    },
  );

  testWidgets(
    'ProcurementScreen executes 1-click Auto-Replenishment and 3-way AP Invoice + Payment flow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );
      addTearDown(() async {
        await tester.runAsync(() async {
          await session.dispose();
          await db.close();
        });
      });

      await tester.pumpWidget(GenexyncApp(database: db, sessionStore: session));
      await tester.pump(const Duration(milliseconds: 150));

      await tester.tap(find.text('Open Local Demo Workspace'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Procurement'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();

      // 1. Open Auto-Replenishment Dialog and execute batch
      final autoBtn = find.byKey(const ValueKey('auto-replenish-btn'));
      await tester.ensureVisible(autoBtn);
      await tester.tap(autoBtn);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('auto-replenish-execute-btn')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('auto-replenish-execute-btn')),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Created'), findsWidgets);

      // 2. Switch to Accounts Payable tab (Tab 3)
      await tester.tap(find.textContaining('Accounts Payable'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('ap-aging-strip')), findsOneWidget);
      expect(find.byKey(const ValueKey('ap-new-invoice-btn')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('ap-new-invoice-btn')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('ap-invoice-no-input')),
        'INV-UI-101',
      );
      await tester.tap(find.byKey(const ValueKey('ap-invoice-submit-btn')));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('INV-UI-101 ·'), findsOneWidget);

      // Record Payment on the new invoice
      final payButtons = find.text('Record Payment');
      expect(payButtons, findsWidgets);
      await tester.ensureVisible(payButtons.first);
      await tester.tap(payButtons.first);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('ap-payment-submit-btn')));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Payment recorded'), findsOneWidget);
      expect(find.text('Paid'), findsWidgets);
    },
  );
}
