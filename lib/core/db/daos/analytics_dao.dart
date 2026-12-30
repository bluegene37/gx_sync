// Gene - Dec, 30, 2026: offline analytics DAO computing valuation, sales, top SKUs, and shrinkage from Drift
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/db/tables/catalog_tables.dart';
import 'package:genexync/core/db/tables/inventory_tables.dart';
import 'package:genexync/core/db/tables/pos_sale_tables.dart';
import 'package:genexync/core/db/tables/stock_node_tables.dart';
import 'package:genexync/core/db/tables/sync_tables.dart';
import 'package:genexync/core/models/analytics_models.dart';
import 'package:genexync/core/models/pos_shift.dart';

part 'analytics_dao.g.dart';

@DriftAccessor(
  tables: [
    StockBalancesTable,
    StockValuationsTable,
    LocalPendingDeltasTable,
    ProductsTable,
    ProductCategoriesTable,
    StockNodesTable,
    LocalPosSalesTable,
    LocalPosSaleLinesTable,
    StockDiscrepanciesTable,
  ],
)
class AnalyticsDao extends DatabaseAccessor<AppDatabase>
    with _$AnalyticsDaoMixin {
  AnalyticsDao(super.db);

  Set<String> _subtreeIds(List<StockNodeRow> nodes, String rootId) {
    final result = <String>{rootId};
    final queue = <String>[rootId];
    while (queue.isNotEmpty) {
      final cur = queue.removeAt(0);
      for (final n in nodes) {
        if (n.parentId == cur && result.add(n.id)) {
          queue.add(n.id);
        }
      }
    }
    return result;
  }

  Set<String>? _resolveFilterNodes(
    List<StockNodeRow> nodes, {
    String? nodeId,
    Set<String>? allowedNodeIds,
  }) {
    if (nodeId == null) return allowedNodeIds;
    final sub = _subtreeIds(nodes, nodeId);
    if (allowedNodeIds == null) return sub;
    return sub.intersection(allowedNodeIds);
  }

  Future<InventoryValuationSummary> getValuationSummary(
    String orgId, {
    String? nodeId,
    Set<String>? allowedNodeIds,
  }) async {
    final nodes = await (select(
      stockNodesTable,
    )..where((t) => t.orgId.equals(orgId))).get();
    final filterNodes = _resolveFilterNodes(
      nodes,
      nodeId: nodeId,
      allowedNodeIds: allowedNodeIds,
    );
    final nodeById = {for (final n in nodes) n.id: n};

    final products = await (select(
      productsTable,
    )..where((t) => t.orgId.equals(orgId))).get();
    final productById = {for (final p in products) p.id: p};

    final categories = await (select(
      productCategoriesTable,
    )..where((t) => t.orgId.equals(orgId))).get();
    final categoryById = {for (final c in categories) c.id: c};

    final balances = await (select(
      stockBalancesTable,
    )..where((t) => t.orgId.equals(orgId))).get();
    final deltas = await (select(
      localPendingDeltasTable,
    )..where((t) => t.orgId.equals(orgId))).get();
    final valuations = await (select(
      stockValuationsTable,
    )..where((t) => t.orgId.equals(orgId))).get();

    final effectiveMap = <String, int>{};
    for (final b in balances) {
      final key = '${b.nodeId}|${b.productId}';
      effectiveMap[key] = (effectiveMap[key] ?? 0) + b.onHandBase;
    }
    for (final d in deltas) {
      final key = '${d.nodeId}|${d.productId}';
      effectiveMap[key] = (effectiveMap[key] ?? 0) + d.deltaBase;
    }

    final valByKey = {
      for (final v in valuations) '${v.nodeId}|${v.productId}': v,
    };

    var totalUnits = 0;
    var totalCost = 0;
    var totalRetail = 0;
    final catAgg = <String, ({String color, int units, int value})>{};
    final nodeAgg =
        <String, ({String name, String code, int units, int value})>{};

    for (final entry in effectiveMap.entries) {
      final sep = entry.key.indexOf('|');
      final nId = entry.key.substring(0, sep);
      final pId = entry.key.substring(sep + 1);
      if (filterNodes != null && !filterNodes.contains(nId)) continue;
      final node = nodeById[nId];
      final prod = productById[pId];
      if (node == null || node.isSystem || prod == null) continue;
      final qty = entry.value > 0 ? entry.value : 0;
      if (qty == 0) continue;

      final val = valByKey[entry.key];
      final unitCost = val?.avgUnitCostMinor ?? prod.costMinor;
      final costVal = qty * unitCost;
      final retailVal = qty * prod.priceMinor;

      totalUnits += qty;
      totalCost += costVal;
      totalRetail += retailVal;

      final cat = prod.categoryId == null
          ? null
          : categoryById[prod.categoryId!];
      final catName = cat?.name ?? 'Uncategorized';
      final catColor = cat?.colorHex ?? '#2563EB';
      final prevCat = catAgg[catName];
      catAgg[catName] = (
        color: catColor,
        units: (prevCat?.units ?? 0) + qty,
        value: (prevCat?.value ?? 0) + costVal,
      );

      final prevNode = nodeAgg[nId];
      nodeAgg[nId] = (
        name: node.name,
        code: node.code,
        units: (prevNode?.units ?? 0) + qty,
        value: (prevNode?.value ?? 0) + costVal,
      );
    }

    final byCategory = [
      for (final e in catAgg.entries)
        ValuationByCategory(
          categoryName: e.key,
          colorHex: e.value.color,
          unitsBase: e.value.units,
          totalValueMinor: e.value.value,
        ),
    ]..sort((a, b) => b.totalValueMinor.compareTo(a.totalValueMinor));

    final byNode = [
      for (final e in nodeAgg.entries)
        ValuationByNode(
          nodeId: e.key,
          nodeName: e.value.name,
          nodeCode: e.value.code,
          unitsBase: e.value.units,
          totalValueMinor: e.value.value,
        ),
    ]..sort((a, b) => b.totalValueMinor.compareTo(a.totalValueMinor));

    return InventoryValuationSummary(
      totalUnitsBase: totalUnits,
      totalCostValueMinor: totalCost,
      totalRetailValueMinor: totalRetail,
      byCategory: byCategory,
      byNode: byNode,
    );
  }

  Future<SalesAnalyticsReport> getSalesAnalytics(
    String orgId, {
    int days = 30,
    String? nodeId,
    Set<String>? allowedNodeIds,
  }) async {
    final safeDays = days.clamp(1, 365);
    final cutoff = DateTime.now().toUtc().subtract(Duration(days: safeDays));
    final nodes = await (select(
      stockNodesTable,
    )..where((t) => t.orgId.equals(orgId))).get();
    final filterNodes = _resolveFilterNodes(
      nodes,
      nodeId: nodeId,
      allowedNodeIds: allowedNodeIds,
    );
    final nodeById = {for (final n in nodes) n.id: n};

    final products = await (select(
      productsTable,
    )..where((t) => t.orgId.equals(orgId))).get();
    final productById = {for (final p in products) p.id: p};

    final allSales =
        await (select(localPosSalesTable)..where(
              (t) =>
                  t.orgId.equals(orgId) &
                  t.status.equals('completed') &
                  t.soldAt.isBiggerOrEqualValue(cutoff),
            ))
            .get();

    final scopedSales = allSales.where((s) {
      if (filterNodes == null) return true;
      return filterNodes.contains(s.locationNodeId) ||
          filterNodes.contains(s.stockNodeId);
    }).toList();

    if (scopedSales.isEmpty) {
      return const SalesAnalyticsReport(
        orderCount: 0,
        revenueMinor: 0,
        cogsMinor: 0,
        grossProfitMinor: 0,
        taxMinor: 0,
        discountMinor: 0,
      );
    }

    final saleIds = scopedSales.map((s) => s.id).toList();
    final lines = await (select(
      localPosSaleLinesTable,
    )..where((t) => t.saleId.isIn(saleIds))).get();
    final linesBySale = <String, List<LocalPosSaleLineRow>>{};
    for (final l in lines) {
      linesBySale.putIfAbsent(l.saleId, () => []).add(l);
    }

    var orderCount = 0;
    var revenue = 0;
    var cogs = 0;
    var tax = 0;
    var discounts = 0;
    final byDay = <String, ({int orders, int rev, int cogs})>{};
    final byNode = <String, ({String name, int orders, int rev})>{};
    final byMethod = <String, int>{};

    for (final s in scopedSales) {
      orderCount++;
      revenue += s.totalMinor;
      tax += s.taxMinor;
      discounts += s.discountMinor;

      var saleCogs = 0;
      for (final l in linesBySale[s.id] ?? const <LocalPosSaleLineRow>[]) {
        final unitCost = l.unitCostMinor > 0
            ? l.unitCostMinor
            : (productById[l.productId]?.costMinor ?? 0);
        saleCogs += l.qtyBase * unitCost;
      }
      cogs += saleCogs;

      final dayKey = s.soldAt.toUtc().toIso8601String().substring(0, 10);
      final prevDay = byDay[dayKey];
      byDay[dayKey] = (
        orders: (prevDay?.orders ?? 0) + 1,
        rev: (prevDay?.rev ?? 0) + s.totalMinor,
        cogs: (prevDay?.cogs ?? 0) + saleCogs,
      );

      final nodeName = nodeById[s.locationNodeId]?.name ?? s.locationNodeId;
      final prevNode = byNode[s.locationNodeId];
      byNode[s.locationNodeId] = (
        name: nodeName,
        orders: (prevNode?.orders ?? 0) + 1,
        rev: (prevNode?.rev ?? 0) + s.totalMinor,
      );

      var decodedPayments = false;
      try {
        final raw = jsonDecode(s.paymentsJson);
        if (raw is List && raw.isNotEmpty) {
          decodedPayments = true;
          for (final p in raw) {
            if (p is Map) {
              final pay = PosSalePayment.fromJson(Map<String, dynamic>.from(p));
              byMethod[pay.method.wire] =
                  (byMethod[pay.method.wire] ?? 0) + pay.amountMinor;
            }
          }
        }
      } catch (_) {}
      if (!decodedPayments) {
        byMethod['cash'] = (byMethod['cash'] ?? 0) + s.totalMinor;
      }
    }

    final dailyList = [
      for (final e in byDay.entries)
        DailySalesPoint(
          day: e.key,
          orderCount: e.value.orders,
          revenueMinor: e.value.rev,
          cogsMinor: e.value.cogs,
        ),
    ]..sort((a, b) => a.day.compareTo(b.day));

    final nodeList = [
      for (final e in byNode.entries)
        SalesByNodeMetric(
          nodeId: e.key,
          nodeName: e.value.name,
          orderCount: e.value.orders,
          revenueMinor: e.value.rev,
        ),
    ]..sort((a, b) => b.revenueMinor.compareTo(a.revenueMinor));

    return SalesAnalyticsReport(
      orderCount: orderCount,
      revenueMinor: revenue,
      cogsMinor: cogs,
      grossProfitMinor: revenue - tax - cogs,
      taxMinor: tax,
      discountMinor: discounts,
      daily: dailyList,
      byNode: nodeList,
      byPaymentMethod: byMethod,
    );
  }

  Future<List<TopProductMetric>> getTopProducts(
    String orgId, {
    int days = 30,
    int limit = 10,
    Set<String>? allowedNodeIds,
  }) async {
    final safeDays = days.clamp(1, 365);
    final safeLimit = limit.clamp(1, 50);
    final cutoff = DateTime.now().toUtc().subtract(Duration(days: safeDays));

    final products = await (select(
      productsTable,
    )..where((t) => t.orgId.equals(orgId))).get();
    final productById = {for (final p in products) p.id: p};

    final sales =
        await (select(localPosSalesTable)..where(
              (t) =>
                  t.orgId.equals(orgId) &
                  t.status.equals('completed') &
                  t.soldAt.isBiggerOrEqualValue(cutoff),
            ))
            .get();

    final scopedIds = [
      for (final s in sales)
        if (allowedNodeIds == null ||
            allowedNodeIds.contains(s.locationNodeId) ||
            allowedNodeIds.contains(s.stockNodeId))
          s.id,
    ];
    if (scopedIds.isEmpty) return const [];

    final lines = await (select(
      localPosSaleLinesTable,
    )..where((t) => t.saleId.isIn(scopedIds))).get();

    final agg = <String, ({int units, int rev, int cogs})>{};
    for (final l in lines) {
      final prod = productById[l.productId];
      final unitCost = l.unitCostMinor > 0
          ? l.unitCostMinor
          : (prod?.costMinor ?? 0);
      final prev = agg[l.productId];
      agg[l.productId] = (
        units: (prev?.units ?? 0) + l.qtyBase,
        rev: (prev?.rev ?? 0) + (l.lineTotalMinor - l.discountMinor),
        cogs: (prev?.cogs ?? 0) + (l.qtyBase * unitCost),
      );
    }

    final rows = [
      for (final e in agg.entries)
        TopProductMetric(
          productId: e.key,
          sku: productById[e.key]?.sku ?? e.key,
          productName: productById[e.key]?.name ?? e.key,
          unitsSoldBase: e.value.units,
          revenueMinor: e.value.rev,
          cogsMinor: e.value.cogs,
        ),
    ]..sort((a, b) => b.revenueMinor.compareTo(a.revenueMinor));

    return rows.take(safeLimit).toList();
  }

  Future<ShrinkageSummary> getShrinkageSummary(
    String orgId, {
    int days = 30,
    Set<String>? allowedNodeIds,
  }) async {
    final products = await (select(
      productsTable,
    )..where((t) => t.orgId.equals(orgId))).get();
    final productById = {for (final p in products) p.id: p};

    final discrepancies =
        await (select(stockDiscrepanciesTable)..where(
              (t) =>
                  t.orgId.equals(orgId) & t.varianceBase.isSmallerThanValue(0),
            ))
            .get();

    var count = 0;
    var units = 0;
    var cost = 0;
    for (final d in discrepancies) {
      if (allowedNodeIds != null && !allowedNodeIds.contains(d.nodeId)) {
        continue;
      }
      count++;
      final lost = d.varianceBase.abs();
      units += lost;
      cost += lost * (productById[d.productId]?.costMinor ?? 0);
    }
    return ShrinkageSummary(
      eventCount: count,
      lostUnitsBase: units,
      lostCostMinor: cost,
    );
  }

  // Gene - Dec, 30, 2026: offline ABC Pareto classification, integer velocity, and stockout horizon
  Future<List<SkuIntelligenceMetric>> computeLocalInventoryIntelligence(
    String orgId, {
    int days = 30,
    String? nodeId,
    Set<String>? allowedNodeIds,
  }) async {
    final safeDays = days.clamp(1, 365);
    final cutoff = DateTime.now().toUtc().subtract(Duration(days: safeDays));
    final nodes = await (select(
      stockNodesTable,
    )..where((t) => t.orgId.equals(orgId))).get();
    final filterNodes = _resolveFilterNodes(
      nodes,
      nodeId: nodeId,
      allowedNodeIds: allowedNodeIds,
    );
    final physicalNodeIds = {
      for (final n in nodes)
        if (!n.isSystem) n.id,
    };

    final products = await (select(
      productsTable,
    )..where((t) => t.orgId.equals(orgId) & t.isActive.equals(true))).get();
    if (products.isEmpty) return const [];
    final productById = {for (final p in products) p.id: p};

    final balances = await (select(
      stockBalancesTable,
    )..where((t) => t.orgId.equals(orgId))).get();
    final deltas = await (select(
      localPendingDeltasTable,
    )..where((t) => t.orgId.equals(orgId))).get();

    final nodeProdQty = <String, int>{};
    for (final b in balances) {
      if (!physicalNodeIds.contains(b.nodeId)) continue;
      if (filterNodes != null && !filterNodes.contains(b.nodeId)) continue;
      final key = '${b.nodeId}|${b.productId}';
      nodeProdQty[key] = (nodeProdQty[key] ?? 0) + b.onHandBase;
    }
    for (final d in deltas) {
      if (!physicalNodeIds.contains(d.nodeId)) continue;
      if (filterNodes != null && !filterNodes.contains(d.nodeId)) continue;
      final key = '${d.nodeId}|${d.productId}';
      nodeProdQty[key] = (nodeProdQty[key] ?? 0) + d.deltaBase;
    }

    final onHandByProd = <String, int>{};
    for (final entry in nodeProdQty.entries) {
      final prodId = entry.key.substring(entry.key.indexOf('|') + 1);
      final qty = entry.value > 0 ? entry.value : 0;
      onHandByProd[prodId] = (onHandByProd[prodId] ?? 0) + qty;
    }

    final sales =
        await (select(localPosSalesTable)..where(
              (t) =>
                  t.orgId.equals(orgId) &
                  t.status.equals('completed') &
                  t.soldAt.isBiggerOrEqualValue(cutoff),
            ))
            .get();
    final scopedSaleIds = [
      for (final s in sales)
        if (filterNodes == null ||
            filterNodes.contains(s.locationNodeId) ||
            filterNodes.contains(s.stockNodeId))
          s.id,
    ];

    final soldAgg = <String, ({int units, int rev, int cogs})>{};
    if (scopedSaleIds.isNotEmpty) {
      final lines = await (select(
        localPosSaleLinesTable,
      )..where((t) => t.saleId.isIn(scopedSaleIds))).get();
      for (final l in lines) {
        final prod = productById[l.productId];
        if (prod == null) continue;
        final unitCost = l.unitCostMinor > 0 ? l.unitCostMinor : prod.costMinor;
        final prev = soldAgg[l.productId];
        soldAgg[l.productId] = (
          units: (prev?.units ?? 0) + l.qtyBase,
          rev: (prev?.rev ?? 0) + (l.lineTotalMinor - l.discountMinor),
          cogs: (prev?.cogs ?? 0) + (l.qtyBase * unitCost),
        );
      }
    }

    final combined =
        [
          for (final p in products)
            () {
              final onHand = onHandByProd[p.id] ?? 0;
              final agg = soldAgg[p.id];
              final sold = agg?.units ?? 0;
              final rev = agg?.rev ?? 0;
              final cogs = agg?.cogs ?? 0;
              final gp = rev - cogs;
              return (
                product: p,
                onHand: onHand,
                sold: sold,
                rev: rev,
                cogs: cogs,
                gp: gp,
                profitContrib: gp > 0 ? gp : 0,
              );
            }(),
        ]..sort((a, b) {
          final cmpProfit = b.profitContrib.compareTo(a.profitContrib);
          if (cmpProfit != 0) return cmpProfit;
          final cmpRev = b.rev.compareTo(a.rev);
          if (cmpRev != 0) return cmpRev;
          return a.product.sku.compareTo(b.product.sku);
        });

    var totalPositiveProfit = 0;
    for (final row in combined) {
      totalPositiveProfit += row.profitContrib;
    }

    final result = <SkuIntelligenceMetric>[];
    var prevCumProfit = 0;
    for (final row in combined) {
      final currCumProfit = prevCumProfit + row.profitContrib;
      final cumBps = totalPositiveProfit <= 0
          ? 0
          : (row.profitContrib <= 0
                ? 10000
                : ((currCumProfit * 10000) + (totalPositiveProfit ~/ 2)) ~/
                      totalPositiveProfit);
      final prevCumBps = totalPositiveProfit <= 0
          ? 10000
          : ((prevCumProfit * 10000) + (totalPositiveProfit ~/ 2)) ~/
                totalPositiveProfit;

      final AbcClass abcClass;
      if (totalPositiveProfit <= 0 || row.profitContrib <= 0) {
        abcClass = AbcClass.c;
      } else if (prevCumBps < 8000) {
        abcClass = AbcClass.a;
      } else if (prevCumBps < 9500) {
        abcClass = AbcClass.b;
      } else {
        abcClass = AbcClass.c;
      }

      final velocityMilli = ((row.sold * 1000) + (safeDays ~/ 2)) ~/ safeDays;
      final int? daysOfSupply = row.sold > 0
          ? (row.onHand * safeDays) ~/ row.sold
          : null;

      result.add(
        SkuIntelligenceMetric(
          productId: row.product.id,
          sku: row.product.sku,
          productName: row.product.name,
          baseUom: row.product.baseUom,
          onHandBase: row.onHand,
          soldBase: row.sold,
          revenueMinor: row.rev,
          cogsMinor: row.cogs,
          grossProfitMinor: row.gp,
          cumulativeProfitBps: cumBps,
          abcClass: abcClass,
          dailyVelocityMilli: velocityMilli,
          daysOfSupply: daysOfSupply,
          isDeadStock: row.onHand > 0 && row.sold == 0,
        ),
      );
      prevCumProfit = currCumProfit;
    }

    return result;
  }
}
