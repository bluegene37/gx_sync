// Gene - Dec, 25, 2026: Milestone 5 reactive warehouse operations store (par levels, stocktakes, suppliers, POs, lots/FEFO)
import 'dart:async';

import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/warehouse_ops.dart';
import 'package:genexync/core/state/catalog_store.dart';
import 'package:genexync/core/state/inventory_store.dart';
import 'package:genexync/core/state/node_tree_store.dart';
import 'package:signals_flutter/signals_flutter.dart';

class WarehouseOpsStore {
  WarehouseOpsStore({
    required this._db,
    required this._orgId,
    required this._nodeTreeStore,
    required this._catalogStore,
    required this._inventoryStore,
  }) {
    reorderPolicies = signal<List<NodeReorderPolicy>>(const []);
    stocktakeSessions = signal<List<StocktakeSession>>(const []);
    stocktakeLines = signal<List<StocktakeLine>>(const []);
    suppliers = signal<List<Supplier>>(const []);
    purchaseOrders = signal<List<PurchaseOrder>>(const []);
    purchaseOrderLines = signal<List<PurchaseOrderLine>>(const []);
    inventoryLots = signal<List<InventoryLot>>(const []);
    lotBalances = signal<List<LotBalance>>(const []);

    poLinesByPoId = computed(() {
      final map = <String, List<PurchaseOrderLine>>{};
      for (final l in purchaseOrderLines.value) {
        map.putIfAbsent(l.poId, () => <PurchaseOrderLine>[]).add(l);
      }
      return map;
    });

    stocktakeLinesBySessionId = computed(() {
      final map = <String, List<StocktakeLine>>{};
      for (final l in stocktakeLines.value) {
        map.putIfAbsent(l.sessionId, () => <StocktakeLine>[]).add(l);
      }
      return map;
    });

    activeSuppliers = computed(
      () => suppliers.value.where((s) => s.isActive).toList(),
    );

    openPurchaseOrdersCount = computed(
      () => purchaseOrders.value.where((po) => po.canReceive).length,
    );

    lowStockAlerts = computed(() {
      final nodesById = {
        for (final n in _nodeTreeStore.physicalNodes.value) n.id: n,
      };
      final productsById = {
        for (final p in _catalogStore.products.value)
          if (p.isActive) p.id: p,
      };
      final balByKey = <String, int>{
        for (final b in _inventoryStore.allBalances.value)
          '${b.nodeId}|${b.productId}': b.effectiveOnHandBase,
      };

      final alerts = <LowStockAlert>[];
      final checkedKeys = <String>{};

      // 1. Check explicit per-node policies first
      for (final pol in reorderPolicies.value) {
        if (pol.minStockBase <= 0) continue;
        final node = nodesById[pol.nodeId];
        final prod = productsById[pol.productId];
        if (node == null || !node.isActive || prod == null) continue;
        final key = '${pol.nodeId}|${pol.productId}';
        checkedKeys.add(key);
        final onHand = balByKey[key] ?? 0;
        if (onHand <= pol.minStockBase) {
          final deficit = (pol.minStockBase - onHand).clamp(0, 1 << 50);
          final suggested = pol.reorderQtyBase > 0
              ? pol.reorderQtyBase
              : (deficit > 0 ? deficit : pol.minStockBase);
          alerts.add(
            LowStockAlert(
              nodeId: node.id,
              nodeName: node.name,
              productId: prod.id,
              productName: prod.name,
              sku: prod.sku,
              baseUom: prod.baseUom,
              onHandBase: onHand,
              minStockBase: pol.minStockBase,
              suggestedReorderBase: suggested,
            ),
          );
        }
      }

      // 2. Fallback to product-level default reorderPointBase for active balances
      for (final bal in _inventoryStore.allBalances.value) {
        final key = '${bal.nodeId}|${bal.productId}';
        if (checkedKeys.contains(key)) continue;
        final node = nodesById[bal.nodeId];
        final prod = productsById[bal.productId];
        if (node == null ||
            !node.isActive ||
            prod == null ||
            prod.reorderPointBase <= 0) {
          continue;
        }
        final onHand = bal.effectiveOnHandBase;
        if (onHand <= prod.reorderPointBase) {
          final suggested = prod.reorderQtyBase > 0
              ? prod.reorderQtyBase
              : prod.reorderPointBase;
          alerts.add(
            LowStockAlert(
              nodeId: node.id,
              nodeName: node.name,
              productId: prod.id,
              productName: prod.name,
              sku: prod.sku,
              baseUom: prod.baseUom,
              onHandBase: onHand,
              minStockBase: prod.reorderPointBase,
              suggestedReorderBase: suggested,
            ),
          );
        }
      }

      alerts.sort((a, b) {
        final aRatio = a.minStockBase == 0
            ? 1.0
            : a.onHandBase / a.minStockBase;
        final bRatio = b.minStockBase == 0
            ? 1.0
            : b.onHandBase / b.minStockBase;
        return aRatio.compareTo(bRatio);
      });
      return alerts;
    });

    expiryWatchlist = computed(() {
      final now = DateTime.now().toUtc();
      final nodesById = {
        for (final n in _nodeTreeStore.physicalNodes.value) n.id: n,
      };
      final productsById = {
        for (final p in _catalogStore.products.value) p.id: p,
      };
      final lotsById = {for (final l in inventoryLots.value) l.id: l};

      final items = <ExpiryWatchItem>[];
      for (final bal in lotBalances.value) {
        if (bal.onHandBase <= 0) continue;
        final lot = lotsById[bal.lotId];
        if (lot == null || lot.isQuarantined || lot.expiresAt == null) continue;
        final days = lot.expiresAt!.toUtc().difference(now).inDays;
        if (days > 30) continue;
        final node = nodesById[bal.nodeId];
        final prod = productsById[bal.productId];
        if (node == null || prod == null) continue;
        items.add(
          ExpiryWatchItem(
            lot: lot,
            balance: bal,
            nodeName: node.name,
            productName: prod.name,
            sku: prod.sku,
            baseUom: prod.baseUom,
            daysUntilExpiry: days,
          ),
        );
      }
      items.sort((a, b) => a.daysUntilExpiry.compareTo(b.daysUntilExpiry));
      return items;
    });

    final dao = _db.warehouseOpsDao;
    _subs.addAll([
      dao.watchReorderPolicies(_orgId).listen((v) => reorderPolicies.value = v),
      dao
          .watchStocktakeSessions(_orgId)
          .listen((v) => stocktakeSessions.value = v),
      dao.watchStocktakeLines(_orgId).listen((v) => stocktakeLines.value = v),
      dao.watchSuppliers(_orgId).listen((v) => suppliers.value = v),
      dao.watchPurchaseOrders(_orgId).listen((v) => purchaseOrders.value = v),
      dao
          .watchPurchaseOrderLines(_orgId)
          .listen((v) => purchaseOrderLines.value = v),
      dao.watchInventoryLots(_orgId).listen((v) => inventoryLots.value = v),
      dao.watchLotBalances(_orgId).listen((v) => lotBalances.value = v),
    ]);
  }

  final AppDatabase _db;
  final String _orgId;
  final NodeTreeStore _nodeTreeStore;
  final CatalogStore _catalogStore;
  final InventoryStore _inventoryStore;
  final List<StreamSubscription<Object?>> _subs = [];

  late final Signal<List<NodeReorderPolicy>> reorderPolicies;
  late final Signal<List<StocktakeSession>> stocktakeSessions;
  late final Signal<List<StocktakeLine>> stocktakeLines;
  late final Signal<List<Supplier>> suppliers;
  late final Signal<List<PurchaseOrder>> purchaseOrders;
  late final Signal<List<PurchaseOrderLine>> purchaseOrderLines;
  late final Signal<List<InventoryLot>> inventoryLots;
  late final Signal<List<LotBalance>> lotBalances;

  late final Computed<Map<String, List<PurchaseOrderLine>>> poLinesByPoId;
  late final Computed<Map<String, List<StocktakeLine>>>
  stocktakeLinesBySessionId;
  late final Computed<List<Supplier>> activeSuppliers;
  late final Computed<int> openPurchaseOrdersCount;
  late final Computed<List<LowStockAlert>> lowStockAlerts;
  late final Computed<List<ExpiryWatchItem>> expiryWatchlist;

  Future<void> dispose() async {
    await Future.wait([for (final s in _subs) s.cancel()]);
  }
}
