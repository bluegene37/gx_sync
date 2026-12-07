import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/services/local_demo_backend.dart';
// import 'package:gx_sync/core/state/workspace_session_store.dart';

void main() {
  test('WorkspaceSessionStore boots Local Demo workspace with seeded hierarchy and disposes cleanly', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final session = WorkspaceSessionStore(
      db: db,
      isSupabaseConfigured: false,
    );
    addTearDown(session.dispose);

    expect(session.activeWorkspace.value, isNull);

    await session.enterDemoWorkspace();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final ws = session.activeWorkspace.value;
    expect(ws, isNotNull);
    expect(ws!.isDemoMode, isTrue);
    expect(ws.org.id, LocalDemoBackend.demoOrgId);
    expect(ws.nodeTreeStore.physicalNodes.value, hasLength(7));
    expect(ws.nodeTreeStore.terminals.value, hasLength(3));
    expect(ws.catalogStore.products.value, hasLength(3));
    expect(ws.transferStore.inTransitCount.value, 1);
    expect(ws.inventoryStore.openDiscrepancyCount.value, 1);

    // Main Warehouse is auto-selected; subtree rollup includes all 7 nodes
    expect(ws.nodeTreeStore.selectedNodeId.value, LocalDemoBackend.whMainId);
    expect(
      ws.inventoryStore.subtreeTotalsByProduct
          .value[LocalDemoBackend.prodWaterId],
      480 + 144 + 72 + 24 + 96 + 48,
    );

    await session.signOut();
    expect(session.activeWorkspace.value, isNull);
  });
}
