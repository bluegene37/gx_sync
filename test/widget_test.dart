// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

// Gene - Dec, 6, 2026: swap counter smoke test for GxSyncApp bootstrap check with in-memory Drift DB
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/app/genexync_app.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/ui/widgets/genexync_logo.dart';
import 'package:material_ui/material_ui.dart';

// import 'package:gx_sync/app/gx_sync_app.dart';
// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/main.dart';

void main() {
  // Gene - Dec, 8, 2026: update bootstrap test for GenexyncApp and GenexyncLogo
  testWidgets(
    'GenexyncApp boots on WorkspaceEntryScreen and persists theme toggle',
    (WidgetTester tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());

      await tester.pumpWidget(GenexyncApp(database: db));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('genexync Inventory'), findsOneWidget);
      expect(find.byType(GenexyncLogo), findsAtLeastNWidgets(1));
      expect(find.text('Open Local Demo Workspace'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.brightness_auto_outlined));
      await tester.pump(const Duration(milliseconds: 150));
      expect(await db.settingsDao.getThemeModeName(), 'light');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      await db.close();
    },
  );

  // // Gene - Dec, 6, 2026: verify Phase 2 GxSyncApp boots on WorkspaceEntryScreen with theme toggle and Local Demo CTA
  // testWidgets('GxSyncApp boots on WorkspaceEntryScreen and persists theme toggle', (
  //   WidgetTester tester,
  // ) async {
  //   final db = AppDatabase.forTesting(NativeDatabase.memory());
  //
  //   await tester.pumpWidget(GxSyncApp(database: db));
  //   await tester.pump(const Duration(milliseconds: 100));
  //
  //   expect(find.text('gx_sync Inventory'), findsOneWidget);
  //   expect(find.text('Open Local Demo Workspace'), findsOneWidget);
  //
  //   await tester.tap(find.byIcon(Icons.brightness_auto_outlined));
  //   await tester.pump(const Duration(milliseconds: 150));
  //   expect(await db.settingsDao.getThemeModeName(), 'light');
  //
  //   await tester.pumpWidget(const SizedBox.shrink());
  //   await tester.pump(const Duration(milliseconds: 100));
  //   await db.close();
  // });

  // // Gene - Dec, 6, 2026: use bounded pump duration instead of pumpAndSettle so Drift/Signal streams finish cleanly in FakeAsync
  // testWidgets('GxSyncApp initializes Drift DB and toggles Offline Mode setting', (
  //   WidgetTester tester,
  // ) async {
  //   final db = AppDatabase.forTesting(NativeDatabase.memory());
  //
  //   await tester.pumpWidget(GxSyncApp(database: db));
  //   await tester.pump(const Duration(milliseconds: 100));
  //
  //   expect(find.text('gx_sync Core'), findsOneWidget);
  //   expect(find.textContaining('Drift offline DB ready'), findsOneWidget);
  //   expect(find.text('Offline Mode'), findsOneWidget);
  //   expect(find.textContaining('Off (Online-Only)'), findsOneWidget);
  //
  //   await tester.tap(find.text('Offline Mode'));
  //   await tester.pump(const Duration(milliseconds: 300));
  //
  //   expect(
  //     find.textContaining('Enabled: sales and transfers queue locally'),
  //     findsOneWidget,
  //   );
  //   expect(await db.settingsDao.getOfflineModeEnabled(), isTrue);
  //
  //   // Gene - Dec, 6, 2026: verify Neumorphic ThemeMode switch persists Dark mode
  //   await tester.tap(find.text('Dark'));
  //   await tester.pump(const Duration(milliseconds: 200));
  //   expect(await db.settingsDao.getThemeModeName(), 'dark');
  //
  //   await tester.pumpWidget(const SizedBox.shrink());
  //   await tester.pump(const Duration(milliseconds: 100));
  //   await db.close();
  // });

  // // Gene - Dec, 6, 2026: verify Offline Mode switch defaults off and persists toggle cleanly inside runAsync
  // testWidgets('GxSyncApp initializes Drift DB and toggles Offline Mode setting', (
  //   WidgetTester tester,
  // ) async {
  //   final db = AppDatabase.forTesting(NativeDatabase.memory());
  //
  //   await tester.pumpWidget(GxSyncApp(database: db));
  //   await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  //   await tester.pump();
  //
  //   expect(find.text('gx_sync Core'), findsOneWidget);
  //   expect(find.textContaining('Drift offline DB ready'), findsOneWidget);
  //   expect(find.text('Offline Mode'), findsOneWidget);
  //   expect(find.textContaining('Off (Online-Only)'), findsOneWidget);
  //
  //   await tester.tap(find.text('Offline Mode'));
  //   await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  //   await tester.pumpAndSettle();
  //
  //   expect(
  //     find.textContaining('Enabled: sales and transfers queue locally'),
  //     findsOneWidget,
  //   );
  //   final saved = await tester.runAsync(() => db.settingsDao.getOfflineModeEnabled());
  //   expect(saved, isTrue);
  //
  //   // Unmount widget and cancel Drift stream subscriptions before closing DB
  //   await tester.pumpWidget(const SizedBox.shrink());
  //   await tester.pump();
  //   await tester.runAsync(db.close);
  // });

  // // Gene - Dec, 6, 2026: verify Offline Mode switch defaults off and persists toggle
  // testWidgets('GxSyncApp initializes Drift DB and toggles Offline Mode setting', (
  //   WidgetTester tester,
  // ) async {
  //   final db = AppDatabase.forTesting(NativeDatabase.memory());
  //   addTearDown(db.close);
  //
  //   await tester.pumpWidget(GxSyncApp(database: db));
  //   await tester.pumpAndSettle();
  //
  //   expect(find.text('gx_sync Core'), findsOneWidget);
  //   expect(find.textContaining('Drift offline DB ready'), findsOneWidget);
  //   expect(find.text('Offline Mode'), findsOneWidget);
  //   expect(find.textContaining('Off (Online-Only)'), findsOneWidget);
  //
  //   await tester.tap(find.text('Offline Mode'));
  //   await tester.pumpAndSettle();
  //
  //   expect(find.textContaining('Enabled: sales and transfers queue locally'), findsOneWidget);
  //   expect(await db.settingsDao.getOfflineModeEnabled(), isTrue);
  // });

  // testWidgets('GxSyncApp initializes Drift DB and renders ready status', (
  //   WidgetTester tester,
  // ) async {
  //   final db = AppDatabase.forTesting(NativeDatabase.memory());
  //   addTearDown(db.close);
  //
  //   await tester.pumpWidget(GxSyncApp(database: db));
  //   await tester.pumpAndSettle();
  //
  //   expect(find.text('gx_sync Core'), findsOneWidget);
  //   expect(find.textContaining('Drift offline DB ready'), findsOneWidget);
  // });

  // testWidgets('Counter increments smoke test', (WidgetTester tester) async {
  //   // Build our app and trigger a frame.
  //   await tester.pumpWidget(const MyApp());
  //
  //   // Verify that our counter starts at 0.
  //   expect(find.text('0'), findsOneWidget);
  //   expect(find.text('1'), findsNothing);
  //
  //   // Tap the '+' icon and trigger a frame.
  //   await tester.tap(find.byIcon(Icons.add));
  //   await tester.pump();
  //
  //   // Verify that our counter has incremented.
  //   expect(find.text('0'), findsNothing);
  //   expect(find.text('1'), findsOneWidget);
  // });
}
