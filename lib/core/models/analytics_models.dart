// Gene - Dec, 25, 2026: Milestone 6 moving weighted-average stock valuation, COGS, and executive analytics models

class StockValuation {
  const StockValuation({
    required this.orgId,
    required this.nodeId,
    required this.productId,
    required this.avgUnitCostMinor,
    required this.totalValueMinor,
    this.syncSeq = 0,
    this.updatedAt,
  });

  final String orgId;
  final String nodeId;
  final String productId;
  final int avgUnitCostMinor;
  final int totalValueMinor;
  final int syncSeq;
  final DateTime? updatedAt;

  factory StockValuation.fromJson(Map<String, dynamic> json) {
    return StockValuation(
      orgId: json['org_id'] as String,
      nodeId: json['node_id'] as String,
      productId: json['product_id'] as String,
      avgUnitCostMinor: (json['avg_unit_cost_minor'] as num?)?.toInt() ?? 0,
      totalValueMinor: (json['total_value_minor'] as num?)?.toInt() ?? 0,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }
}

class ValuationByCategory {
  const ValuationByCategory({
    required this.categoryName,
    required this.colorHex,
    required this.unitsBase,
    required this.totalValueMinor,
  });

  final String categoryName;
  final String colorHex;
  final int unitsBase;
  final int totalValueMinor;

  factory ValuationByCategory.fromJson(Map<String, dynamic> json) {
    return ValuationByCategory(
      categoryName: json['category_name'] as String? ?? 'Uncategorized',
      colorHex: json['color_hex'] as String? ?? '#2563EB',
      unitsBase: (json['units_base'] as num?)?.toInt() ?? 0,
      totalValueMinor: (json['total_value_minor'] as num?)?.toInt() ?? 0,
    );
  }
}

class ValuationByNode {
  const ValuationByNode({
    required this.nodeId,
    required this.nodeName,
    required this.nodeCode,
    required this.unitsBase,
    required this.totalValueMinor,
  });

  final String nodeId;
  final String nodeName;
  final String nodeCode;
  final int unitsBase;
  final int totalValueMinor;

  factory ValuationByNode.fromJson(Map<String, dynamic> json) {
    return ValuationByNode(
      nodeId: json['node_id'] as String,
      nodeName: json['node_name'] as String,
      nodeCode: json['node_code'] as String? ?? '',
      unitsBase: (json['units_base'] as num?)?.toInt() ?? 0,
      totalValueMinor: (json['total_value_minor'] as num?)?.toInt() ?? 0,
    );
  }
}

class InventoryValuationSummary {
  const InventoryValuationSummary({
    required this.totalUnitsBase,
    required this.totalCostValueMinor,
    required this.totalRetailValueMinor,
    this.byCategory = const [],
    this.byNode = const [],
  });

  final int totalUnitsBase;
  final int totalCostValueMinor;
  final int totalRetailValueMinor;
  final List<ValuationByCategory> byCategory;
  final List<ValuationByNode> byNode;

  int get unrealizedMarginMinor =>
      (totalRetailValueMinor - totalCostValueMinor).clamp(0, 1 << 50);

  factory InventoryValuationSummary.fromJson(Map<String, dynamic> json) {
    final cats = (json['by_category'] as List<dynamic>? ?? const [])
        .map(
          (e) =>
              ValuationByCategory.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
    final nodes = (json['by_node'] as List<dynamic>? ?? const [])
        .map(
          (e) => ValuationByNode.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
    return InventoryValuationSummary(
      totalUnitsBase: (json['total_units_base'] as num?)?.toInt() ?? 0,
      totalCostValueMinor:
          (json['total_cost_value_minor'] as num?)?.toInt() ?? 0,
      totalRetailValueMinor:
          (json['total_retail_value_minor'] as num?)?.toInt() ?? 0,
      byCategory: cats,
      byNode: nodes,
    );
  }
}

class DailySalesPoint {
  const DailySalesPoint({
    required this.day,
    required this.orderCount,
    required this.revenueMinor,
    required this.cogsMinor,
  });

  final String day;
  final int orderCount;
  final int revenueMinor;
  final int cogsMinor;

  int get grossProfitMinor => revenueMinor - cogsMinor;

  factory DailySalesPoint.fromJson(Map<String, dynamic> json) {
    return DailySalesPoint(
      day: json['day'] as String,
      orderCount: (json['order_count'] as num?)?.toInt() ?? 0,
      revenueMinor: (json['revenue_minor'] as num?)?.toInt() ?? 0,
      cogsMinor: (json['cogs_minor'] as num?)?.toInt() ?? 0,
    );
  }
}

class SalesByNodeMetric {
  const SalesByNodeMetric({
    required this.nodeId,
    required this.nodeName,
    required this.orderCount,
    required this.revenueMinor,
  });

  final String nodeId;
  final String nodeName;
  final int orderCount;
  final int revenueMinor;

  factory SalesByNodeMetric.fromJson(Map<String, dynamic> json) {
    return SalesByNodeMetric(
      nodeId: json['node_id'] as String,
      nodeName: json['node_name'] as String,
      orderCount: (json['order_count'] as num?)?.toInt() ?? 0,
      revenueMinor: (json['revenue_minor'] as num?)?.toInt() ?? 0,
    );
  }
}

class SalesAnalyticsReport {
  const SalesAnalyticsReport({
    required this.orderCount,
    required this.revenueMinor,
    required this.cogsMinor,
    required this.grossProfitMinor,
    required this.taxMinor,
    required this.discountMinor,
    this.daily = const [],
    this.byNode = const [],
    this.byPaymentMethod = const {},
  });

  final int orderCount;
  final int revenueMinor;
  final int cogsMinor;
  final int grossProfitMinor;
  final int taxMinor;
  final int discountMinor;
  final List<DailySalesPoint> daily;
  final List<SalesByNodeMetric> byNode;
  final Map<String, int> byPaymentMethod;

  int get netRevenueMinor => (revenueMinor - taxMinor).clamp(0, 1 << 50);

  /// Gross margin in integer basis points (e.g. 4250 = 42.50%).
  int get grossMarginBps {
    final net = netRevenueMinor;
    if (net <= 0) return 0;
    return ((grossProfitMinor * 10000) + (net ~/ 2)) ~/ net;
  }

  factory SalesAnalyticsReport.fromJson(Map<String, dynamic> json) {
    final daily = (json['daily'] as List<dynamic>? ?? const [])
        .map(
          (e) => DailySalesPoint.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
    final byNode = (json['by_node'] as List<dynamic>? ?? const [])
        .map(
          (e) =>
              SalesByNodeMetric.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
    final rawMethods = json['by_payment_method'] as Map? ?? const {};
    final byMethod = <String, int>{
      for (final e in rawMethods.entries)
        e.key.toString(): (e.value as num?)?.toInt() ?? 0,
    };
    return SalesAnalyticsReport(
      orderCount: (json['order_count'] as num?)?.toInt() ?? 0,
      revenueMinor: (json['revenue_minor'] as num?)?.toInt() ?? 0,
      cogsMinor: (json['cogs_minor'] as num?)?.toInt() ?? 0,
      grossProfitMinor: (json['gross_profit_minor'] as num?)?.toInt() ?? 0,
      taxMinor: (json['tax_minor'] as num?)?.toInt() ?? 0,
      discountMinor: (json['discount_minor'] as num?)?.toInt() ?? 0,
      daily: daily,
      byNode: byNode,
      byPaymentMethod: byMethod,
    );
  }
}

class TopProductMetric {
  const TopProductMetric({
    required this.productId,
    required this.sku,
    required this.productName,
    required this.unitsSoldBase,
    required this.revenueMinor,
    required this.cogsMinor,
  });

  final String productId;
  final String sku;
  final String productName;
  final int unitsSoldBase;
  final int revenueMinor;
  final int cogsMinor;

  int get grossProfitMinor => revenueMinor - cogsMinor;

  int get marginBps {
    if (revenueMinor <= 0) return 0;
    return ((grossProfitMinor * 10000) + (revenueMinor ~/ 2)) ~/ revenueMinor;
  }

  factory TopProductMetric.fromJson(Map<String, dynamic> json) {
    return TopProductMetric(
      productId: json['product_id'] as String,
      sku: json['sku'] as String? ?? '',
      productName: json['product_name'] as String? ?? '',
      unitsSoldBase: (json['units_sold_base'] as num?)?.toInt() ?? 0,
      revenueMinor: (json['revenue_minor'] as num?)?.toInt() ?? 0,
      cogsMinor: (json['cogs_minor'] as num?)?.toInt() ?? 0,
    );
  }
}

class ShrinkageSummary {
  const ShrinkageSummary({
    required this.eventCount,
    required this.lostUnitsBase,
    required this.lostCostMinor,
  });

  final int eventCount;
  final int lostUnitsBase;
  final int lostCostMinor;

  factory ShrinkageSummary.fromJson(Map<String, dynamic> json) {
    return ShrinkageSummary(
      eventCount: (json['event_count'] as num?)?.toInt() ?? 0,
      lostUnitsBase: (json['lost_units_base'] as num?)?.toInt() ?? 0,
      lostCostMinor: (json['lost_cost_minor'] as num?)?.toInt() ?? 0,
    );
  }
}

// Gene - Dec, 30, 2026: Milestone 11 ABC Pareto classification, integer velocity, and stockout forecast models
enum AbcClass {
  a('A', 'Class A (Top 80%)'),
  b('B', 'Class B (Next 15%)'),
  c('C', 'Class C (Tail 5%)');

  const AbcClass(this.wire, this.label);
  final String wire;
  final String label;

  static AbcClass fromWire(String? wire) {
    return AbcClass.values.firstWhere(
      (e) => e.wire == wire,
      orElse: () => AbcClass.c,
    );
  }
}

class SkuIntelligenceMetric {
  const SkuIntelligenceMetric({
    required this.productId,
    required this.sku,
    required this.productName,
    required this.baseUom,
    required this.onHandBase,
    required this.soldBase,
    required this.revenueMinor,
    required this.cogsMinor,
    required this.grossProfitMinor,
    required this.cumulativeProfitBps,
    required this.abcClass,
    required this.dailyVelocityMilli,
    required this.daysOfSupply,
    required this.isDeadStock,
  });

  final String productId;
  final String sku;
  final String productName;
  final String baseUom;
  final int onHandBase;
  final int soldBase;
  final int revenueMinor;
  final int cogsMinor;
  final int grossProfitMinor;
  final int cumulativeProfitBps;
  final AbcClass abcClass;
  final int dailyVelocityMilli;
  final int? daysOfSupply;
  final bool isDeadStock;

  factory SkuIntelligenceMetric.fromJson(Map<String, dynamic> json) {
    return SkuIntelligenceMetric(
      productId: json['product_id'] as String,
      sku: json['sku'] as String? ?? '',
      productName: json['product_name'] as String? ?? '',
      baseUom: json['base_uom'] as String? ?? 'pcs',
      onHandBase: (json['on_hand_base'] as num?)?.toInt() ?? 0,
      soldBase: (json['sold_base'] as num?)?.toInt() ?? 0,
      revenueMinor: (json['revenue_minor'] as num?)?.toInt() ?? 0,
      cogsMinor: (json['cogs_minor'] as num?)?.toInt() ?? 0,
      grossProfitMinor: (json['gross_profit_minor'] as num?)?.toInt() ?? 0,
      cumulativeProfitBps:
          (json['cumulative_profit_bps'] as num?)?.toInt() ?? 0,
      abcClass: AbcClass.fromWire(json['abc_class'] as String?),
      dailyVelocityMilli: (json['daily_velocity_milli'] as num?)?.toInt() ?? 0,
      daysOfSupply: (json['days_of_supply'] as num?)?.toInt(),
      isDeadStock: json['is_dead_stock'] as bool? ?? false,
    );
  }
}
