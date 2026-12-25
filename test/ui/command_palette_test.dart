// Gene - Dec, 25, 2026: verify global Cmd+K command palette filtering, route jump, and SKU quick-add
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/app/genexync_app.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/widgets/command_palette_dialog.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets(
    'Command palette opens, searches barcode/SKU, and adds item to POS',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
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
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const ValueKey('open-command-palette')));
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        find.byKey(const ValueKey('command-palette-input')),
        findsOneWidget,
      );

      // Search by seeded barcode and select matching product to jump straight to POS with item added.
      await tester.enterText(
        find.byKey(const ValueKey('command-palette-input')),
        '480000100024',
      );
      await tester.pump(const Duration(milliseconds: 150));

      final productTile = find.descendant(
        of: find.byType(CommandPaletteDialog),
        matching: find.textContaining('WATER-500'),
      );
      expect(productTile, findsOneWidget);
      await tester.tap(productTile);
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Shared Pool'), findsOneWidget);
      expect(
        session.activeWorkspace.value!.posCartStore.cartLines.value.length,
        1,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await session.dispose();
        await db.close();
      });
      await tester.pump(const Duration(milliseconds: 100));
    },
  );
}
