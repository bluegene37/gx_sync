// Gene - Dec, 25, 2026: verify go_router auth redirects, deep links, and sign-out return to /entry
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/app/app_router.dart';
import 'package:genexync/app/genexync_app.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets(
    'unauthenticated deep link redirects to /entry then enters /overview',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );

      await tester.pumpWidget(
        GenexyncApp(
          database: db,
          sessionStore: session,
          initialLocation: AppRoutes.pos,
        ),
      );
      await tester.pump(const Duration(milliseconds: 150));

      // Redirects to entry when no workspace is mounted.
      expect(find.text('Open Local Demo Workspace'), findsOneWidget);

      await tester.tap(find.text('Open Local Demo Workspace'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Warehouse & Location Tree'), findsOneWidget);

      // Switching branches via shell preserves state across tabs.
      await tester.tap(find.text('POS').first);
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Shared Pool'), findsOneWidget);

      // Signing out via Settings redirects cleanly back to /entry.
      await tester.tap(find.text('Settings').first);
      await tester.pump(const Duration(milliseconds: 250));
      final exitButton = find.text('Exit Demo');
      await tester.ensureVisible(exitButton);
      await tester.tap(exitButton);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Open Local Demo Workspace'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      await session.dispose();
      await db.close();
    },
  );
}
