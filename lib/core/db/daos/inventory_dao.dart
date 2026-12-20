import 'package:drift/drift.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/db/tables/inventory_tables.dart';
import 'package:genexync/core/db/tables/sync_tables.dart';
import 'package:genexync/core/models/inventory_balance.dart';
// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/db/tables/inventory_tables.dart';
// import 'package:gx_sync/core/db/tables/sync_tables.dart';
// import 'package:gx_sync/core/models/inventory_balance.dart';

part 'inventory_dao.g.dart';

@DriftAccessor(
  tables: [
    StockBalancesTable,
    StockDiscrepanciesTable,
    LocalPendingDeltasTable,
  ],
)
class InventoryDao extends DatabaseAccessor<AppDatabase>
    with _$InventoryDaoMixin {
  InventoryDao(super.db);

  /// Watches server_on_hand + SUM(unsynced local deltas) for a single stock node.
  Stream<List<EffectiveBalance>> watchEffectiveBalances(
    String orgId,
    String nodeId,
  ) {
    return customSelect(
      '''
      WITH keys AS (
        SELECT org_id, node_id, product_id
        FROM stock_balances
        WHERE org_id = ?1 AND node_id = ?2
        UNION
        SELECT org_id, node_id, product_id
        FROM local_pending_deltas
        WHERE org_id = ?1 AND node_id = ?2
      ),
      pending AS (
        SELECT org_id, node_id, product_id, SUM(delta_base) AS pending_delta
        FROM local_pending_deltas
        WHERE org_id = ?1 AND node_id = ?2
        GROUP BY org_id, node_id, product_id
      )
      SELECT
        k.org_id,
        k.node_id,
        k.product_id,
        COALESCE(b.on_hand_base, 0) AS server_on_hand_base,
        COALESCE(p.pending_delta, 0) AS pending_delta_base,
        COALESCE(b.sync_seq, 0) AS sync_seq
      FROM keys k
      LEFT JOIN stock_balances b
        ON b.org_id = k.org_id AND b.node_id = k.node_id AND b.product_id = k.product_id
      LEFT JOIN pending p
        ON p.org_id = k.org_id AND p.node_id = k.node_id AND p.product_id = k.product_id
      ORDER BY k.product_id
      ''',
      variables: [
        Variable.withString(orgId),
        Variable.withString(nodeId),
      ],
      readsFrom: {stockBalancesTable, localPendingDeltasTable},
    ).watch().map((rows) => rows.map(_mapEffective).toList());
  }

  /// Watches effective balances across every node in an organization (for rollup views).
  Stream<List<EffectiveBalance>> watchAllEffectiveBalances(String orgId) {
    return customSelect(
      '''
      WITH keys AS (
        SELECT org_id, node_id, product_id
        FROM stock_balances
        WHERE org_id = ?1
        UNION
        SELECT org_id, node_id, product_id
        FROM local_pending_deltas
        WHERE org_id = ?1
      ),
      pending AS (
        SELECT org_id, node_id, product_id, SUM(delta_base) AS pending_delta
        FROM local_pending_deltas
        WHERE org_id = ?1
        GROUP BY org_id, node_id, product_id
      )
      SELECT
        k.org_id,
        k.node_id,
        k.product_id,
        COALESCE(b.on_hand_base, 0) AS server_on_hand_base,
        COALESCE(p.pending_delta, 0) AS pending_delta_base,
        COALESCE(b.sync_seq, 0) AS sync_seq
      FROM keys k
      LEFT JOIN stock_balances b
        ON b.org_id = k.org_id AND b.node_id = k.node_id AND b.product_id = k.product_id
      LEFT JOIN pending p
        ON p.org_id = k.org_id AND p.node_id = k.node_id AND p.product_id = k.product_id
      ORDER BY k.node_id, k.product_id
      ''',
      variables: [Variable.withString(orgId)],
      readsFrom: {stockBalancesTable, localPendingDeltasTable},
    ).watch().map((rows) => rows.map(_mapEffective).toList());
  }

  Future<EffectiveBalance> getEffectiveBalance(
    String orgId,
    String nodeId,
    String productId,
  ) async {
    final row = await customSelect(
      '''
      SELECT
        COALESCE((
          SELECT on_hand_base FROM stock_balances
          WHERE org_id = ?1 AND node_id = ?2 AND product_id = ?3
        ), 0) AS server_on_hand_base,
        COALESCE((
          SELECT SUM(delta_base) FROM local_pending_deltas
          WHERE org_id = ?1 AND node_id = ?2 AND product_id = ?3
        ), 0) AS pending_delta_base,
        COALESCE((
          SELECT sync_seq FROM stock_balances
          WHERE org_id = ?1 AND node_id = ?2 AND product_id = ?3
        ), 0) AS sync_seq
      ''',
      variables: [
        Variable.withString(orgId),
        Variable.withString(nodeId),
        Variable.withString(productId),
      ],
      readsFrom: {stockBalancesTable, localPendingDeltasTable},
    ).getSingle();

    return EffectiveBalance(
      orgId: orgId,
      nodeId: nodeId,
      productId: productId,
      serverOnHandBase: row.read<int>('server_on_hand_base'),
      pendingDeltaBase: row.read<int>('pending_delta_base'),
      syncSeq: row.read<int>('sync_seq'),
    );
  }

  Stream<List<StockDiscrepancy>> watchOpenDiscrepancies(String orgId) {
    final query = select(stockDiscrepanciesTable)
      ..where((t) => t.orgId.equals(orgId) & t.status.equals('open'))
      ..orderBy([(t) => OrderingTerm.desc(t.syncSeq)]);
    return query.watch().map((rows) => rows.map(_mapDiscrepancy).toList());
  }

  // Gene - Dec, 20, 2026: watch open and resolved discrepancies together for Overview toggle
  Stream<List<StockDiscrepancy>> watchAllDiscrepancies(String orgId) {
    final query = select(stockDiscrepanciesTable)
      ..where((t) => t.orgId.equals(orgId))
      ..orderBy([
        (t) => OrderingTerm.asc(t.status),
        (t) => OrderingTerm.desc(t.syncSeq),
      ]);
    return query.watch().map((rows) => rows.map(_mapDiscrepancy).toList());
  }

  EffectiveBalance _mapEffective(QueryRow row) => EffectiveBalance(
        orgId: row.read<String>('org_id'),
        nodeId: row.read<String>('node_id'),
        productId: row.read<String>('product_id'),
        serverOnHandBase: row.read<int>('server_on_hand_base'),
        pendingDeltaBase: row.read<int>('pending_delta_base'),
        syncSeq: row.read<int>('sync_seq'),
      );

  StockDiscrepancy _mapDiscrepancy(StockDiscrepancyRow row) => StockDiscrepancy(
        id: row.id,
        orgId: row.orgId,
        nodeId: row.nodeId,
        productId: row.productId,
        discrepancyType: DiscrepancyType.fromWire(row.discrepancyType),
        expectedBase: row.expectedBase,
        actualBase: row.actualBase,
        varianceBase: row.varianceBase,
        status: row.status,
        referenceType: row.referenceType,
        referenceId: row.referenceId,
        resolutionNote: row.resolutionNote,
        syncSeq: row.syncSeq,
      );
}
