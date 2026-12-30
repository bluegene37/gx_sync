// Gene - Dec, 30, 2026: Milestone 8 Customer CRM, store credit ledger, loyalty ledger, tier pricing, and promotions models
enum CustomerTier {
  retail('retail', 'Retail'),
  vip('vip', 'VIP'),
  wholesale('wholesale', 'Wholesale');

  const CustomerTier(this.wire, this.label);
  final String wire;
  final String label;

  static CustomerTier fromWire(String value) {
    for (final tier in CustomerTier.values) {
      if (tier.wire == value) return tier;
    }
    return CustomerTier.retail;
  }
}

class Customer {
  const Customer({
    required this.id,
    required this.orgId,
    required this.code,
    required this.name,
    this.email = '',
    this.phone = '',
    this.tier = CustomerTier.retail,
    this.storeCreditMinor = 0,
    this.creditLimitMinor = 0,
    this.loyaltyPoints = 0,
    this.notes = '',
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String code;
  final String name;
  final String email;
  final String phone;
  final CustomerTier tier;
  final int storeCreditMinor;
  final int creditLimitMinor;
  final int loyaltyPoints;
  final String notes;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int syncSeq;

  int get availableCreditMinor => storeCreditMinor + creditLimitMinor;

  Customer copyWith({
    String? code,
    String? name,
    String? email,
    String? phone,
    CustomerTier? tier,
    int? storeCreditMinor,
    int? creditLimitMinor,
    int? loyaltyPoints,
    String? notes,
    bool? isActive,
    DateTime? updatedAt,
    int? syncSeq,
  }) {
    return Customer(
      id: id,
      orgId: orgId,
      code: code ?? this.code,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      tier: tier ?? this.tier,
      storeCreditMinor: storeCreditMinor ?? this.storeCreditMinor,
      creditLimitMinor: creditLimitMinor ?? this.creditLimitMinor,
      loyaltyPoints: loyaltyPoints ?? this.loyaltyPoints,
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncSeq: syncSeq ?? this.syncSeq,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'org_id': orgId,
    'code': code,
    'name': name,
    'email': email,
    'phone': phone,
    'tier_code': tier.wire,
    'store_credit_minor': storeCreditMinor,
    'credit_limit_minor': creditLimitMinor,
    'loyalty_points': loyaltyPoints,
    'notes': notes,
    'is_active': isActive,
    if (createdAt != null) 'created_at': createdAt!.toUtc().toIso8601String(),
    if (updatedAt != null) 'updated_at': updatedAt!.toUtc().toIso8601String(),
    'sync_seq': syncSeq,
  };

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      code: json['code'] as String,
      name: json['name'] as String,
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      tier: CustomerTier.fromWire(json['tier_code'] as String? ?? 'retail'),
      storeCreditMinor: (json['store_credit_minor'] as num?)?.toInt() ?? 0,
      creditLimitMinor: (json['credit_limit_minor'] as num?)?.toInt() ?? 0,
      loyaltyPoints: (json['loyalty_points'] as num?)?.toInt() ?? 0,
      notes: json['notes'] as String? ?? '',
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

enum CreditLedgerEntryType {
  saleRedeem('sale_redeem', 'Sale Redeem'),
  returnRefund('return_refund', 'Return Refund'),
  manualTopup('manual_topup', 'Manual Top-up'),
  manualDeduct('manual_deduct', 'Manual Deduct');

  const CreditLedgerEntryType(this.wire, this.label);
  final String wire;
  final String label;

  static CreditLedgerEntryType fromWire(String value) {
    for (final t in CreditLedgerEntryType.values) {
      if (t.wire == value) return t;
    }
    return CreditLedgerEntryType.manualTopup;
  }
}

class CustomerCreditEntry {
  const CustomerCreditEntry({
    required this.id,
    required this.orgId,
    required this.customerId,
    required this.entryType,
    required this.deltaMinor,
    required this.balanceAfterMinor,
    required this.occurredAt,
    this.referenceSaleId,
    this.note = '',
    this.createdBy,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String customerId;
  final CreditLedgerEntryType entryType;
  final int deltaMinor;
  final int balanceAfterMinor;
  final String? referenceSaleId;
  final String note;
  final String? createdBy;
  final DateTime occurredAt;
  final int syncSeq;

  factory CustomerCreditEntry.fromJson(Map<String, dynamic> json) {
    return CustomerCreditEntry(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      customerId: json['customer_id'] as String,
      entryType: CreditLedgerEntryType.fromWire(
        json['entry_type'] as String? ?? 'manual_topup',
      ),
      deltaMinor: (json['delta_minor'] as num?)?.toInt() ?? 0,
      balanceAfterMinor: (json['balance_after_minor'] as num?)?.toInt() ?? 0,
      referenceSaleId: json['reference_sale_id'] as String?,
      note: json['note'] as String? ?? '',
      createdBy: json['created_by'] as String?,
      occurredAt:
          DateTime.tryParse(json['occurred_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

enum LoyaltyLedgerEntryType {
  saleEarn('sale_earn', 'Earned on Sale'),
  saleRedeem('sale_redeem', 'Redeemed on Sale'),
  returnClawback('return_clawback', 'Return Clawback'),
  adjustment('adjustment', 'Adjustment');

  const LoyaltyLedgerEntryType(this.wire, this.label);
  final String wire;
  final String label;

  static LoyaltyLedgerEntryType fromWire(String value) {
    for (final t in LoyaltyLedgerEntryType.values) {
      if (t.wire == value) return t;
    }
    return LoyaltyLedgerEntryType.adjustment;
  }
}

class CustomerLoyaltyEntry {
  const CustomerLoyaltyEntry({
    required this.id,
    required this.orgId,
    required this.customerId,
    required this.entryType,
    required this.deltaPoints,
    required this.pointsAfter,
    required this.occurredAt,
    this.referenceSaleId,
    this.note = '',
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String customerId;
  final LoyaltyLedgerEntryType entryType;
  final int deltaPoints;
  final int pointsAfter;
  final String? referenceSaleId;
  final String note;
  final DateTime occurredAt;
  final int syncSeq;

  factory CustomerLoyaltyEntry.fromJson(Map<String, dynamic> json) {
    return CustomerLoyaltyEntry(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      customerId: json['customer_id'] as String,
      entryType: LoyaltyLedgerEntryType.fromWire(
        json['entry_type'] as String? ?? 'adjustment',
      ),
      deltaPoints: (json['delta_points'] as num?)?.toInt() ?? 0,
      pointsAfter: (json['points_after'] as num?)?.toInt() ?? 0,
      referenceSaleId: json['reference_sale_id'] as String?,
      note: json['note'] as String? ?? '',
      occurredAt:
          DateTime.tryParse(json['occurred_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class ProductTierPrice {
  const ProductTierPrice({
    required this.orgId,
    required this.productId,
    required this.productUomId,
    required this.tier,
    required this.priceMinor,
    this.syncSeq = 0,
  });

  final String orgId;
  final String productId;
  final String productUomId;
  final CustomerTier tier;
  final int priceMinor;
  final int syncSeq;

  factory ProductTierPrice.fromJson(Map<String, dynamic> json) {
    return ProductTierPrice(
      orgId: json['org_id'] as String,
      productId: json['product_id'] as String,
      productUomId: json['product_uom_id'] as String,
      tier: CustomerTier.fromWire(json['tier_code'] as String? ?? 'retail'),
      priceMinor: (json['price_minor'] as num?)?.toInt() ?? 0,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

enum PromotionType {
  percentBps('percent_bps', 'Percent Off'),
  fixedMinor('fixed_minor', 'Fixed Amount');

  const PromotionType(this.wire, this.label);
  final String wire;
  final String label;

  static PromotionType fromWire(String value) {
    for (final t in PromotionType.values) {
      if (t.wire == value) return t;
    }
    return PromotionType.percentBps;
  }
}

class Promotion {
  const Promotion({
    required this.id,
    required this.orgId,
    required this.code,
    required this.name,
    required this.promoType,
    required this.valueInt,
    this.minSubtotalMinor = 0,
    this.categoryId,
    this.autoApply = false,
    this.startsAt,
    this.endsAt,
    this.isActive = true,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String code;
  final String name;
  final PromotionType promoType;
  final int valueInt;
  final int minSubtotalMinor;
  final String? categoryId;
  final bool autoApply;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final bool isActive;
  final int syncSeq;

  bool isValidAt(DateTime when) {
    if (!isActive) return false;
    final utc = when.toUtc();
    if (startsAt != null && utc.isBefore(startsAt!.toUtc())) return false;
    if (endsAt != null && utc.isAfter(endsAt!.toUtc())) return false;
    return true;
  }

  int computeDiscountMinor({required int eligibleSubtotalMinor}) {
    if (eligibleSubtotalMinor <= 0 || valueInt <= 0) return 0;
    if (promoType == PromotionType.percentBps) {
      final clamped = valueInt.clamp(0, 10000);
      return ((eligibleSubtotalMinor * clamped) + 5000) ~/ 10000;
    }
    return valueInt > eligibleSubtotalMinor ? eligibleSubtotalMinor : valueInt;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'org_id': orgId,
    'code': code,
    'name': name,
    'promo_type': promoType.wire,
    'value_int': valueInt,
    'min_subtotal_minor': minSubtotalMinor,
    if (categoryId != null) 'category_id': categoryId,
    'auto_apply': autoApply,
    if (startsAt != null) 'starts_at': startsAt!.toUtc().toIso8601String(),
    if (endsAt != null) 'ends_at': endsAt!.toUtc().toIso8601String(),
    'is_active': isActive,
    'sync_seq': syncSeq,
  };

  factory Promotion.fromJson(Map<String, dynamic> json) {
    return Promotion(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      code: json['code'] as String,
      name: json['name'] as String,
      promoType: PromotionType.fromWire(
        json['promo_type'] as String? ?? 'percent_bps',
      ),
      valueInt: (json['value_int'] as num?)?.toInt() ?? 0,
      minSubtotalMinor: (json['min_subtotal_minor'] as num?)?.toInt() ?? 0,
      categoryId: json['category_id'] as String?,
      autoApply: json['auto_apply'] as bool? ?? false,
      startsAt: json['starts_at'] != null
          ? DateTime.tryParse(json['starts_at'] as String)
          : null,
      endsAt: json['ends_at'] != null
          ? DateTime.tryParse(json['ends_at'] as String)
          : null,
      isActive: json['is_active'] as bool? ?? true,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}
