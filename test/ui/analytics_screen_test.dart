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
    'Milestone 6 Analytics Desktop (1280x900): renders KPIs, custom charts, period switcher, and leaderboard',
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

      await tester.tap(find.text('Analytics'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Analytics & Stock Valuation'), findsOneWidget);
      expect(find.text('Stock Value (Cost)'), findsOneWidget);
      expect(find.text('Revenue & Gross Profit Trend'), findsOneWidget);
      expect(find.text('Inventory Value by Category'), findsOneWidget);
      expect(find.text('Sales by Location & Tender Mix'), findsOneWidget);
      expect(find.text('Top SKUs by Gross Margin & Revenue'), findsOneWidget);

      // Switch period to 7d
      await tester.tap(find.text('7d'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Revenue (7d)'), findsOneWidget);

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await session.dispose();
        await db.close();
      });
      await tester.pump(const Duration(milliseconds: 100));
    },
  );
}
