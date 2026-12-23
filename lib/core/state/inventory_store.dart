import 'dart:async';

// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/inventory_balance.dart';
import 'package:genexync/core/state/node_tree_store.dart';
import 'package:signals_flutter/signals_flutter.dart';

// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/models/inventory_balance.dart';
// import 'package:gx_sync/core/state/node_tree_store.dart';

class InventoryStore {
  InventoryStore({
    required AppDatabase db,
    required String orgId,
    required NodeTreeStore nodeTreeStore,
  }) {
    allBalances = signal<List<EffectiveBalance>>(const []);
    openDiscrepancies = signal<List<StockDiscrepancy>>(const []);
    // Gene - Dec, 20, 2026: track resolved discrepancies and child pending deltas in rollups
    allDiscrepancies = signal<List<StockDiscrepancy>>(const []);

    balancesForActiveNode = computed(() {
      final nodeId = nodeTreeStore.activeStockNodeId.value;
      if (nodeId == null) return const <EffectiveBalance>[];
      return allBalances.value.where((b) => b.nodeId == nodeId).toList();
    });

    // Rolls up effective on-hand stock across the selected warehouse/branch and all descendants.
    subtreeTotalsByProduct = computed(() {
      final rootId = nodeTreeStore.activeStockNodeId.value;
      if (rootId == null) return const <String, int>{};
      final subtreeIds = nodeTreeStore.subtreeIdsOf(rootId);
      final totals = <String, int>{};
      for (final bal in allBalances.value) {
        if (subtreeIds.contains(bal.nodeId)) {
          totals[bal.productId] =
              (totals[bal.productId] ?? 0) + bal.effectiveOnHandBase;
        }
      }
      return totals;
    });

    subtreePendingDeltasByProduct = computed(() {
      final rootId = nodeTreeStore.activeStockNodeId.value;
      if (rootId == null) return const <String, int>{};
      final subtreeIds = nodeTreeStore.subtreeIdsOf(rootId);
      final totals = <String, int>{};
      for (final bal in allBalances.value) {
        if (subtreeIds.contains(bal.nodeId) && bal.pendingDeltaBase != 0) {
          totals[bal.productId] =
              (totals[bal.productId] ?? 0) + bal.pendingDeltaBase;
        }
      }
      return totals;
    });

    openDiscrepancyCount = computed(() => openDiscrepancies.value.length);

    _balancesSub = db.inventoryDao.watchAllEffectiveBalances(orgId).listen((
      list,
    ) {
      allBalances.value = list;
    });
    _discrepanciesSub = db.inventoryDao.watchOpenDiscrepancies(orgId).listen((
      list,
    ) {
      openDiscrepancies.value = list;
    });
    _allDiscrepanciesSub = db.inventoryDao.watchAllDiscrepancies(orgId).listen((
      list,
    ) {
      allDiscrepancies.value = list;
    });
  }

  late final Signal<List<EffectiveBalance>> allBalances;
  late final Signal<List<StockDiscrepancy>> openDiscrepancies;
  late final Signal<List<StockDiscrepancy>> allDiscrepancies;

  late final Computed<List<EffectiveBalance>> balancesForActiveNode;
  late final Computed<Map<String, int>> subtreeTotalsByProduct;
  late final Computed<Map<String, int>> subtreePendingDeltasByProduct;
  late final Computed<int> openDiscrepancyCount;

  StreamSubscription<List<EffectiveBalance>>? _balancesSub;
  StreamSubscription<List<StockDiscrepancy>>? _discrepanciesSub;
  StreamSubscription<List<StockDiscrepancy>>? _allDiscrepanciesSub;

  Future<void> dispose() async {
    await _balancesSub?.cancel();
    await _discrepanciesSub?.cancel();
    await _allDiscrepanciesSub?.cancel();
  }
}
