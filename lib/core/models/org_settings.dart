// Gene - Dec, 30, 2026: expose maxCashierDiscountBps synced from org_settings
// Gene - Dec, 30, 2026: add loyalty earn rate and point redemption value to OrgSettings
// Gene - Dec, 25, 2026: synced organization settings model (currency, tax basis points, receipt copy, reorder defaults)
class OrgSettings {
  // const OrgSettings({
  //   required this.orgId,
  //   this.currencyCode = 'USD',
  //   this.currencySymbol = r'$',
  //   this.defaultTaxRateBps = 0,
  //   this.taxInclusive = false,
  //   this.receiptHeader = '',
  //   this.receiptFooter = 'Thank you for your business.',
  //   this.lowStockDefaultThreshold = 10,
  //   this.skuPrefix = 'SKU',
  //   this.loyaltyEarnPtsPerMajor = 1,
  //   this.loyaltyPointValueMinor = 1,
  //   this.syncSeq = 0,
  //   this.updatedAt,
  // });
  const OrgSettings({
    required this.orgId,
    this.currencyCode = 'USD',
    this.currencySymbol = r'$',
    this.defaultTaxRateBps = 0,
    this.taxInclusive = false,
    this.receiptHeader = '',
    this.receiptFooter = 'Thank you for your business.',
    this.lowStockDefaultThreshold = 10,
    this.skuPrefix = 'SKU',
    this.loyaltyEarnPtsPerMajor = 1,
    this.loyaltyPointValueMinor = 1,
    this.maxCashierDiscountBps = 1000,
    this.syncSeq = 0,
    this.updatedAt,
  });

  final String orgId;
  final String currencyCode;
  final String currencySymbol;

  /// Basis points: 10000 = 100.00%, 1200 = 12.00%, 825 = 8.25%.
  final int defaultTaxRateBps;
  final bool taxInclusive;
  final String receiptHeader;
  final String receiptFooter;
  final int lowStockDefaultThreshold;
  final String skuPrefix;
  final int loyaltyEarnPtsPerMajor;
  final int loyaltyPointValueMinor;
  final int maxCashierDiscountBps;
  final int syncSeq;
  final DateTime? updatedAt;

  OrgSettings copyWith({
    String? currencyCode,
    String? currencySymbol,
    int? defaultTaxRateBps,
    bool? taxInclusive,
    String? receiptHeader,
    String? receiptFooter,
    int? lowStockDefaultThreshold,
    String? skuPrefix,
    int? loyaltyEarnPtsPerMajor,
    int? loyaltyPointValueMinor,
    int? maxCashierDiscountBps,
    int? syncSeq,
    DateTime? updatedAt,
  }) {
    return OrgSettings(
      orgId: orgId,
      currencyCode: currencyCode ?? this.currencyCode,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      defaultTaxRateBps: defaultTaxRateBps ?? this.defaultTaxRateBps,
      taxInclusive: taxInclusive ?? this.taxInclusive,
      receiptHeader: receiptHeader ?? this.receiptHeader,
      receiptFooter: receiptFooter ?? this.receiptFooter,
      lowStockDefaultThreshold:
          lowStockDefaultThreshold ?? this.lowStockDefaultThreshold,
      skuPrefix: skuPrefix ?? this.skuPrefix,
      loyaltyEarnPtsPerMajor:
          loyaltyEarnPtsPerMajor ?? this.loyaltyEarnPtsPerMajor,
      loyaltyPointValueMinor:
          loyaltyPointValueMinor ?? this.loyaltyPointValueMinor,
      maxCashierDiscountBps:
          maxCashierDiscountBps ?? this.maxCashierDiscountBps,
      syncSeq: syncSeq ?? this.syncSeq,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'org_id': orgId,
    'currency_code': currencyCode,
    'currency_symbol': currencySymbol,
    'default_tax_rate_bps': defaultTaxRateBps,
    'tax_inclusive': taxInclusive,
    'receipt_header': receiptHeader,
    'receipt_footer': receiptFooter,
    'low_stock_default_threshold': lowStockDefaultThreshold,
    'sku_prefix': skuPrefix,
    'loyalty_earn_pts_per_major': loyaltyEarnPtsPerMajor,
    'loyalty_point_value_minor': loyaltyPointValueMinor,
    'max_cashier_discount_bps': maxCashierDiscountBps,
    'sync_seq': syncSeq,
    if (updatedAt != null) 'updated_at': updatedAt!.toUtc().toIso8601String(),
  };

  factory OrgSettings.fromJson(Map<String, dynamic> json) {
    return OrgSettings(
      orgId: json['org_id'] as String,
      currencyCode: json['currency_code'] as String? ?? 'USD',
      currencySymbol: json['currency_symbol'] as String? ?? r'$',
      defaultTaxRateBps: (json['default_tax_rate_bps'] as num?)?.toInt() ?? 0,
      taxInclusive: json['tax_inclusive'] as bool? ?? false,
      receiptHeader: json['receipt_header'] as String? ?? '',
      receiptFooter:
          json['receipt_footer'] as String? ?? 'Thank you for your business.',
      lowStockDefaultThreshold:
          (json['low_stock_default_threshold'] as num?)?.toInt() ?? 10,
      skuPrefix: json['sku_prefix'] as String? ?? 'SKU',
      loyaltyEarnPtsPerMajor:
          (json['loyalty_earn_pts_per_major'] as num?)?.toInt() ?? 1,
      loyaltyPointValueMinor:
          (json['loyalty_point_value_minor'] as num?)?.toInt() ?? 1,
      maxCashierDiscountBps:
          (json['max_cashier_discount_bps'] as num?)?.toInt() ?? 1000,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }
}
