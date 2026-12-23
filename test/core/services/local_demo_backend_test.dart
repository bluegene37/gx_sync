import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/stock_transfer.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/state/transfer_store.dart';
import 'package:genexync/ui/widgets/formatters.dart';

// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/models/stock_transfer.dart';
// import 'package:gx_sync/core/models/sync_event.dart';
// import 'package:gx_sync/core/services/local_demo_backend.dart';
// import 'package:gx_sync/core/state/transfer_store.dart';
// import 'package:gx_sync/ui/widgets/formatters.dart';

void main() {
  test('GxFormatters parses and formats minor units without float drift', () {
    expect(GxFormatters.formatMinor(3250), '\$32.50');
    expect(GxFormatters.formatMinor(-75), '-\$0.75');
    expect(GxFormatters.parseMinor('19.99'), 1999);
    expect(GxFormatters.parseMinor('\$4.5'), 450);
    expect(GxFormatters.parseMinor('12'), 1200);
    expect(GxFormatters.parseMinor('invalid'), isNull);
  });

  test('LocalDemoBackend seeds hierarchy, creates dedicated POS node, and processes transfer variance', () async {
    final backend = LocalDemoBackend();
    final orgs = await backend.listOrganizations();
    expect(orgs, hasLength(1));
    expect(orgs.first.id, LocalDemoBackend.demoOrgId);

    // Create a dedicated POS terminal under Mall Branch 1 -> auto-creates child pos_station
    final dedicatedPos = await backend.createPosTerminal(
      orgId: LocalDemoBackend.demoOrgId,
      locationNodeId: LocalDemoBackend.branch1Id,
      code: 'POS-99',
      name: 'Pop-up Stand',
      dedicatedStockNode: true,
    );
    expect(dedicatedPos.usesSharedPool, isFalse);
    expect(dedicatedPos.locationNodeId, LocalDemoBackend.branch1Id);

    final initialPull = await backend.pullChanges(
      orgId: LocalDemoBackend.demoOrgId,
      cursor: 0,
    );
    expect(
      initialPull.stockNodes.any(
        (n) =>
            n.id == dedicatedPos.stockNodeId &&
            n.nodeType == StockNodeType.posStation &&
            n.parentId == LocalDemoBackend.branch1Id,
      ),
      isTrue,
    );

    // Receive the seeded in-transit transfer with damaged + shortage variance
    final acks = await backend.pushBatch(
      orgId: LocalDemoBackend.demoOrgId,
      deviceId: 'dev-test',
      events: [
        TransferReceiveEvent(
          idempotencyKey: 'idem-trf-recv',
          orgId: LocalDemoBackend.demoOrgId,
          deviceId: 'dev-test',
          occurredAt: DateTime.utc(2026, 12, 6),
          transferId: LocalDemoBackend.sampleTransferId,
          toNodeId: LocalDemoBackend.deptRetailId,
          lines: const [
            TransferReceiveLinePayload(
              productId: LocalDemoBackend.prodWaterId,
              receivedBase: 40,
              damagedBase: 3,
            ),
            TransferReceiveLinePayload(
              productId: LocalDemoBackend.prodCoffeeId,
              receivedBase: 24,
              damagedBase: 0,
            ),
          ],
        ).toRpcJson(),
      ],
    );
    expect(acks.first.status, SyncAckStatus.applied);

    final deltaPull = await backend.pullChanges(
      orgId: LocalDemoBackend.demoOrgId,
      cursor: initialPull.nextCursor,
    );
    final updatedTrf = deltaPull.stockTransfers.singleWhere(
      (t) => t.id == LocalDemoBackend.sampleTransferId,
    );
    expect(updatedTrf.status, TransferStatus.partiallyReceived);
    // 3 damaged + 5 shortage = 2 new discrepancies opened
    expect(deltaPull.stockDiscrepancies, hasLength(2));
  });

  test('TransferStore filters transfers reactively from Drift', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final backend = LocalDemoBackend();
    final page = await backend.pullChanges(
      orgId: LocalDemoBackend.demoOrgId,
      cursor: 0,
    );
    await db.syncOutboxDao.applyPullPage(
      LocalDemoBackend.demoOrgId,
      'all',
      page,
    );

    final store = TransferStore(db: db, orgId: LocalDemoBackend.demoOrgId);
    addTearDown(store.dispose);
    await Future<void>.delayed(const Duration(milliseconds: 40));

    expect(store.transfers.value, hasLength(1));
    expect(store.inTransitCount.value, 1);

    store.statusFilter.value = TransferStatus.received;
    expect(store.filteredTransfers.value, isEmpty);

    store.statusFilter.value = TransferStatus.dispatched;
    expect(store.filteredTransfers.value, hasLength(1));
  });
}
