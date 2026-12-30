// Gene - Dec, 25, 2026: Milestone 6 Local Demo moving weighted-average valuation, historical sales seeding, and executive analytics
part of '../local_demo_backend.dart';

extension LocalDemoAnalytics on LocalDemoBackend {
  void _seedMilestone6Analytics() {
    final now = DateTime.now().toUtc();

    // Seed moving weighted-average valuations from initial physical balances
    for (final bal in _balances.values) {
      final node = _nodes[bal.nodeId];
      final prod = _products[bal.productId];
      if (node == null || node.isSystem || prod == null) continue;
      final qty = bal.onHandBase > 0 ? bal.onHandBase : 0;
      _valuations[_balKey(
        bal.orgId,
        bal.nodeId,
        bal.productId,
      )] = StockValuation(
        orgId: bal.orgId,
        nodeId: bal.nodeId,
        productId: bal.productId,
        avgUnitCostMinor: prod.costMinor,
        totalValueMinor: qty * prod.costMinor,
        updatedAt: now,
        syncSeq: _nextSeq(),
      );
    }

    // Seed 7 days of historical completed POS sales for realistic executive trend & margin charts
    final dailySeed = [
      (
        daysAgo: 6,
        qtyWater: 24,
        qtyCoffee: 8,
        qtyChips: 16,
        method: PosPaymentMethod.cash,
        termId: LocalDemoBackend.pos1Id,
        locId: LocalDemoBackend.branch1Id,
      ),
      (
        daysAgo: 5,
        qtyWater: 36,
        qtyCoffee: 10,
        qtyChips: 20,
        method: PosPaymentMethod.card,
        termId: LocalDemoBackend.pos1Id,
        locId: LocalDemoBackend.branch1Id,
      ),
      (
        daysAgo: 4,
        qtyWater: 18,
        qtyCoffee: 12,
        qtyChips: 14,
        method: PosPaymentMethod.ewallet,
        termId: LocalDemoBackend.pos3Id,
        locId: LocalDemoBackend.outlet2Id,
      ),
      (
        daysAgo: 3,
        qtyWater: 42,
        qtyCoffee: 14,
        qtyChips: 24,
        method: PosPaymentMethod.card,
        termId: LocalDemoBackend.pos1Id,
        locId: LocalDemoBackend.branch1Id,
      ),
      (
        daysAgo: 2,
        qtyWater: 30,
        qtyCoffee: 11,
        qtyChips: 18,
        method: PosPaymentMethod.cash,
        termId: LocalDemoBackend.pos3Id,
        locId: LocalDemoBackend.outlet2Id,
      ),
      (
        daysAgo: 1,
        qtyWater: 48,
        qtyCoffee: 16,
        qtyChips: 28,
        method: PosPaymentMethod.card,
        termId: LocalDemoBackend.pos1Id,
        locId: LocalDemoBackend.branch1Id,
      ),
      (
        daysAgo: 0,
        qtyWater: 28,
        qtyCoffee: 9,
        qtyChips: 15,
        method: PosPaymentMethod.ewallet,
        termId: LocalDemoBackend.pos1Id,
        locId: LocalDemoBackend.branch1Id,
      ),
    ];

    final pWater = _products[LocalDemoBackend.prodWaterId]!;
    final pCoffee = _products[LocalDemoBackend.prodCoffeeId]!;
    final pChips = _products[LocalDemoBackend.prodChipsId]!;

    for (var i = 0; i < dailySeed.length; i++) {
      final d = dailySeed[i];
      final saleId = '00000000-0000-4000-8000-00000000097$i';
      final soldAt = now.subtract(Duration(days: d.daysAgo, hours: 3));
      final lines = [
        PosSaleLine(
          productId: pWater.id,
          inputQty: d.qtyWater,
          qtyBase: d.qtyWater,
          unitPriceMinor: pWater.priceMinor,
          lineTotalMinor: d.qtyWater * pWater.priceMinor,
          unitCostMinor: pWater.costMinor,
        ),
        PosSaleLine(
          productId: pCoffee.id,
          inputQty: d.qtyCoffee,
          qtyBase: d.qtyCoffee,
          unitPriceMinor: pCoffee.priceMinor,
          lineTotalMinor: d.qtyCoffee * pCoffee.priceMinor,
          unitCostMinor: pCoffee.costMinor,
        ),
        PosSaleLine(
          productId: pChips.id,
          inputQty: d.qtyChips,
          qtyBase: d.qtyChips,
          unitPriceMinor: pChips.priceMinor,
          lineTotalMinor: d.qtyChips * pChips.priceMinor,
          unitCostMinor: pChips.costMinor,
        ),
      ];
      final subtotal = lines.fold<int>(0, (s, l) => s + l.lineTotalMinor);
      final tax = ((subtotal * 800) + 5000) ~/ 10000;
      final total = subtotal + tax;
      _seededAnalyticsSales.add(
        PosSale(
          id: saleId,
          orgId: LocalDemoBackend.demoOrgId,
          posTerminalId: d.termId,
          locationNodeId: d.locId,
          stockNodeId: d.locId,
          receiptNo: 'RCP-DEMO-0${i + 1}',
          totalMinor: total,
          subtotalMinor: subtotal,
          taxMinor: tax,
          taxInclusive: false,
          tenderedMinor: total,
          status: PosSaleStatus.completed,
          idempotencyKey: 'seed-sale-$i',
          soldAt: soldAt,
          lines: lines,
          payments: [PosSalePayment(method: d.method, amountMinor: total)],
        ),
      );
    }
  }

  InventoryValuationSummary _computeDemoValuationSummary({
    required String orgId,
    String? nodeId,
  }) {
    final allowed = nodeId == null ? null : _subtreeNodeIds(orgId, nodeId);
    var totalUnits = 0;
    var totalCost = 0;
    var totalRetail = 0;

    final catAgg = <String, ({String color, int units, int value})>{};
    final nodeAgg =
        <String, ({String name, String code, int units, int value})>{};

    for (final bal in _balances.values) {
      if (bal.orgId != orgId) continue;
      if (allowed != null && !allowed.contains(bal.nodeId)) continue;
      final node = _nodes[bal.nodeId];
      final prod = _products[bal.productId];
      if (node == null || node.isSystem || prod == null) continue;
      final qty = bal.onHandBase > 0 ? bal.onHandBase : 0;
      if (qty == 0) continue;

      final val = _valuations[_balKey(orgId, bal.nodeId, bal.productId)];
      final unitCost = val?.avgUnitCostMinor ?? prod.costMinor;
      final costVal = qty * unitCost;
      final retailVal = qty * prod.priceMinor;

      totalUnits += qty;
      totalCost += costVal;
      totalRetail += retailVal;

      final cat = prod.categoryId == null
          ? null
          : _categories[prod.categoryId!];
      final catName = cat?.name ?? 'Uncategorized';
      final catColor = cat?.colorHex ?? '#2563EB';
      final prevCat = catAgg[catName];
      catAgg[catName] = (
        color: catColor,
        units: (prevCat?.units ?? 0) + qty,
        value: (prevCat?.value ?? 0) + costVal,
      );

      final prevNode = nodeAgg[node.id];
      nodeAgg[node.id] = (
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

  SalesAnalyticsReport _computeDemoSalesAnalytics({
    required String orgId,
    int days = 30,
    String? nodeId,
  }) {
    final cutoff = DateTime.now().toUtc().subtract(Duration(days: days));
    final allowed = nodeId == null ? null : _subtreeNodeIds(orgId, nodeId);

    var orderCount = 0;
    var revenue = 0;
    var cogs = 0;
    var tax = 0;
    var discounts = 0;

    final byDay = <String, ({int orders, int rev, int cogs})>{};
    final byNode = <String, ({String name, int orders, int rev})>{};
    final byMethod = <String, int>{};

    final allSales = <PosSale>[..._seededAnalyticsSales, ..._sales.values];
    for (final s in allSales) {
      if (s.orgId != orgId || s.status != PosSaleStatus.completed) continue;
      if (s.soldAt.toUtc().isBefore(cutoff)) continue;
      if (allowed != null &&
          !allowed.contains(s.locationNodeId) &&
          !allowed.contains(s.stockNodeId)) {
        continue;
      }

      orderCount++;
      revenue += s.totalMinor;
      tax += s.taxMinor;
      discounts += s.discountMinor;

      var saleCogs = 0;
      for (final l in s.lines) {
        final unitCost = l.unitCostMinor > 0
            ? l.unitCostMinor
            : (_products[l.productId]?.costMinor ?? 0);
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

      final nodeName = _nodes[s.locationNodeId]?.name ?? s.locationNodeId;
      final prevNode = byNode[s.locationNodeId];
      byNode[s.locationNodeId] = (
        name: nodeName,
        orders: (prevNode?.orders ?? 0) + 1,
        rev: (prevNode?.rev ?? 0) + s.totalMinor,
      );

      if (s.payments.isNotEmpty) {
        for (final p in s.payments) {
          byMethod[p.method.wire] =
              (byMethod[p.method.wire] ?? 0) + p.amountMinor;
        }
      } else {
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

  List<TopProductMetric> _computeDemoTopProducts({
    required String orgId,
    int days = 30,
    int limit = 10,
  }) {
    final cutoff = DateTime.now().toUtc().subtract(Duration(days: days));
    final agg = <String, ({int units, int rev, int cogs})>{};

    final allSales = <PosSale>[..._seededAnalyticsSales, ..._sales.values];
    for (final s in allSales) {
      if (s.orgId != orgId || s.status != PosSaleStatus.completed) continue;
      if (s.soldAt.toUtc().isBefore(cutoff)) continue;
      for (final l in s.lines) {
        final unitCost = l.unitCostMinor > 0
            ? l.unitCostMinor
            : (_products[l.productId]?.costMinor ?? 0);
        final prev = agg[l.productId];
        agg[l.productId] = (
          units: (prev?.units ?? 0) + l.qtyBase,
          rev: (prev?.rev ?? 0) + (l.lineTotalMinor - l.discountMinor),
          cogs: (prev?.cogs ?? 0) + (l.qtyBase * unitCost),
        );
      }
    }

    final rows = [
      for (final e in agg.entries)
        TopProductMetric(
          productId: e.key,
          sku: _products[e.key]?.sku ?? e.key,
          productName: _products[e.key]?.name ?? e.key,
          unitsSoldBase: e.value.units,
          revenueMinor: e.value.rev,
          cogsMinor: e.value.cogs,
        ),
    ]..sort((a, b) => b.revenueMinor.compareTo(a.revenueMinor));

    return rows.take(limit).toList();
  }

  ShrinkageSummary _computeDemoShrinkage({
    required String orgId,
    int days = 30,
  }) {
    var count = 0;
    var units = 0;
    var cost = 0;
    for (final d in _discrepancies.values) {
      if (d.orgId != orgId || d.varianceBase >= 0) continue;
      count++;
      final lost = d.varianceBase.abs();
      units += lost;
      cost += lost * (_products[d.productId]?.costMinor ?? 0);
    }
    return ShrinkageSummary(
      eventCount: count,
      lostUnitsBase: units,
      lostCostMinor: cost,
    );
  }

  // Gene - Dec, 30, 2026: demo ABC Pareto, integer velocity, days-of-supply, and dead-stock calculation
  List<SkuIntelligenceMetric> _computeDemoInventoryIntelligence({
    required String orgId,
    int days = 30,
    String? nodeId,
  }) {
    final safeDays = days.clamp(1, 365);
    final cutoff = DateTime.now().toUtc().subtract(Duration(days: safeDays));
    final allowed = nodeId == null ? null : _subtreeNodeIds(orgId, nodeId);

    final activeProducts = _products.values
        .where((p) => p.orgId == orgId && p.isActive)
        .toList();
    if (activeProducts.isEmpty) return const [];

    final onHandByProd = <String, int>{};
    for (final bal in _balances.values) {
      if (bal.orgId != orgId) continue;
      if (allowed != null && !allowed.contains(bal.nodeId)) continue;
      final node = _nodes[bal.nodeId];
      if (node == null || node.isSystem) continue;
      final qty = bal.onHandBase > 0 ? bal.onHandBase : 0;
      onHandByProd[bal.productId] = (onHandByProd[bal.productId] ?? 0) + qty;
    }

    final soldAgg = <String, ({int units, int rev, int cogs})>{};
    final allSales = <PosSale>[..._seededAnalyticsSales, ..._sales.values];
    for (final s in allSales) {
      if (s.orgId != orgId || s.status != PosSaleStatus.completed) continue;
      if (s.soldAt.toUtc().isBefore(cutoff)) continue;
      if (allowed != null &&
          !allowed.contains(s.locationNodeId) &&
          !allowed.contains(s.stockNodeId)) {
        continue;
      }
      for (final l in s.lines) {
        final unitCost = l.unitCostMinor > 0
            ? l.unitCostMinor
            : (_products[l.productId]?.costMinor ?? 0);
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
          for (final p in activeProducts)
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
