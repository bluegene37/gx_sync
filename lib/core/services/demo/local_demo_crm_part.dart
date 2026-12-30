// Gene - Dec, 30, 2026: Milestone 8 Local Demo parity for Customer CRM, store credit ledger, loyalty, tiers, and promotions
part of '../local_demo_backend.dart';

extension LocalDemoCrmExt on LocalDemoBackend {
  void _seedMilestone8Crm() {
    final now = DateTime.now().toUtc();

    _customers[LocalDemoBackend.custVipId] = Customer(
      id: LocalDemoBackend.custVipId,
      orgId: LocalDemoBackend.demoOrgId,
      code: 'CUST-VIP1',
      name: 'Sophia Chen (VIP)',
      email: 'sophia@example.com',
      phone: '+1-555-0101',
      tier: CustomerTier.vip,
      storeCreditMinor: 5000,
      creditLimitMinor: 1000,
      loyaltyPoints: 120,
      notes: 'Regular VIP customer',
      isActive: true,
      createdAt: now,
      updatedAt: now,
      syncSeq: _nextSeq(),
    );

    _creditLedger.add(
      CustomerCreditEntry(
        id: _uuid.v7(),
        orgId: LocalDemoBackend.demoOrgId,
        customerId: LocalDemoBackend.custVipId,
        entryType: CreditLedgerEntryType.manualTopup,
        deltaMinor: 5000,
        balanceAfterMinor: 5000,
        note: 'Opening VIP store credit',
        occurredAt: now,
        syncSeq: _nextSeq(),
      ),
    );

    _loyaltyLedger.add(
      CustomerLoyaltyEntry(
        id: _uuid.v7(),
        orgId: LocalDemoBackend.demoOrgId,
        customerId: LocalDemoBackend.custVipId,
        entryType: LoyaltyLedgerEntryType.adjustment,
        deltaPoints: 120,
        pointsAfter: 120,
        note: 'Opening VIP loyalty points',
        occurredAt: now,
        syncSeq: _nextSeq(),
      ),
    );

    _customers[LocalDemoBackend.custWholesaleId] = Customer(
      id: LocalDemoBackend.custWholesaleId,
      orgId: LocalDemoBackend.demoOrgId,
      code: 'CUST-WHL1',
      name: 'Metro Cafe Wholesale',
      email: 'purchasing@metrocafe.example.com',
      phone: '+1-555-0188',
      tier: CustomerTier.wholesale,
      storeCreditMinor: 0,
      creditLimitMinor: 10000,
      loyaltyPoints: 40,
      notes: 'Net credit account',
      isActive: true,
      createdAt: now,
      updatedAt: now,
      syncSeq: _nextSeq(),
    );

    _tierPrices['${LocalDemoBackend.demoOrgId}|${LocalDemoBackend.prodWaterId}|${LocalDemoBackend.uomWaterCase24Id}|wholesale'] =
        ProductTierPrice(
          orgId: LocalDemoBackend.demoOrgId,
          productId: LocalDemoBackend.prodWaterId,
          productUomId: LocalDemoBackend.uomWaterCase24Id,
          tier: CustomerTier.wholesale,
          priceMinor: 2800,
          syncSeq: _nextSeq(),
        );

    _promotions[LocalDemoBackend.promoWelcomeId] = Promotion(
      id: LocalDemoBackend.promoWelcomeId,
      orgId: LocalDemoBackend.demoOrgId,
      code: 'WELCOME10',
      name: 'Welcome 10% Off',
      promoType: PromotionType.percentBps,
      valueInt: 1000,
      minSubtotalMinor: 500,
      autoApply: false,
      isActive: true,
      syncSeq: _nextSeq(),
    );
  }

  Customer _upsertDemoCustomer({
    required String orgId,
    String? id,
    required String code,
    required String name,
    String email = '',
    String phone = '',
    CustomerTier tier = CustomerTier.retail,
    int creditLimitMinor = 0,
    String notes = '',
    bool isActive = true,
  }) {
    final cleanCode = code.trim().toUpperCase();
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw StateError('INVALID_INPUT: customer name is required');
    }
    if (creditLimitMinor < 0) {
      throw StateError('INVALID_INPUT: credit_limit_minor must be >= 0');
    }
    final now = DateTime.now().toUtc();
    if (id != null && _customers.containsKey(id)) {
      final existing = _customers[id]!;
      if (existing.orgId != orgId) {
        throw StateError('FORBIDDEN: customer does not belong to org');
      }
      if (existing.storeCreditMinor < -creditLimitMinor) {
        throw StateError(
          'INVALID_INPUT: balance below new credit limit -$creditLimitMinor',
        );
      }
      final updated = existing.copyWith(
        code: cleanCode.isEmpty ? existing.code : cleanCode,
        name: cleanName,
        email: email.trim(),
        phone: phone.trim(),
        tier: tier,
        creditLimitMinor: creditLimitMinor,
        notes: notes.trim(),
        isActive: isActive,
        updatedAt: now,
        syncSeq: _nextSeq(),
      );
      _customers[id] = updated;
      return updated;
    }

    if (cleanCode.isEmpty) {
      throw StateError('INVALID_INPUT: customer code is required');
    }
    if (_customers.values.any(
      (c) => c.orgId == orgId && c.code.toUpperCase() == cleanCode,
    )) {
      throw StateError('Customer code $cleanCode already exists.');
    }

    final created = Customer(
      id: id ?? _uuid.v7(),
      orgId: orgId,
      code: cleanCode,
      name: cleanName,
      email: email.trim(),
      phone: phone.trim(),
      tier: tier,
      creditLimitMinor: creditLimitMinor,
      notes: notes.trim(),
      isActive: isActive,
      createdAt: now,
      updatedAt: now,
      syncSeq: _nextSeq(),
    );
    _customers[created.id] = created;
    return created;
  }

  Customer _adjustDemoCustomerStoreCredit({
    required String orgId,
    required String customerId,
    required int deltaMinor,
    String note = '',
  }) {
    if (deltaMinor == 0) {
      throw StateError('INVALID_INPUT: delta_minor must be non-zero');
    }
    final existing = _customers[customerId];
    if (existing == null || existing.orgId != orgId) {
      throw StateError('CUSTOMER_NOT_FOUND: customer $customerId not found');
    }
    final next = existing.storeCreditMinor + deltaMinor;
    if (next < -existing.creditLimitMinor) {
      throw StateError(
        'INSUFFICIENT_STORE_CREDIT: resulting balance $next is below limit -${existing.creditLimitMinor}',
      );
    }
    final now = DateTime.now().toUtc();
    final updated = existing.copyWith(
      storeCreditMinor: next,
      updatedAt: now,
      syncSeq: _nextSeq(),
    );
    _customers[customerId] = updated;
    _creditLedger.add(
      CustomerCreditEntry(
        id: _uuid.v7(),
        orgId: orgId,
        customerId: customerId,
        entryType: deltaMinor > 0
            ? CreditLedgerEntryType.manualTopup
            : CreditLedgerEntryType.manualDeduct,
        deltaMinor: deltaMinor,
        balanceAfterMinor: next,
        note: note.trim(),
        occurredAt: now,
        syncSeq: _nextSeq(),
      ),
    );
    return updated;
  }

  Customer _adjustDemoCustomerLoyalty({
    required String orgId,
    required String customerId,
    required int deltaPoints,
    String note = '',
  }) {
    if (deltaPoints == 0) {
      throw StateError('INVALID_INPUT: delta_points must be non-zero');
    }
    final existing = _customers[customerId];
    if (existing == null || existing.orgId != orgId) {
      throw StateError('CUSTOMER_NOT_FOUND: customer $customerId not found');
    }
    final next = existing.loyaltyPoints + deltaPoints;
    if (next < 0) {
      throw StateError(
        'INSUFFICIENT_LOYALTY_POINTS: resulting points ($next) cannot be negative',
      );
    }
    final now = DateTime.now().toUtc();
    final updated = existing.copyWith(
      loyaltyPoints: next,
      updatedAt: now,
      syncSeq: _nextSeq(),
    );
    _customers[customerId] = updated;
    _loyaltyLedger.add(
      CustomerLoyaltyEntry(
        id: _uuid.v7(),
        orgId: orgId,
        customerId: customerId,
        entryType: LoyaltyLedgerEntryType.adjustment,
        deltaPoints: deltaPoints,
        pointsAfter: next,
        note: note.trim(),
        occurredAt: now,
        syncSeq: _nextSeq(),
      ),
    );
    return updated;
  }

  ProductTierPrice _upsertDemoProductTierPrice({
    required String orgId,
    required String productId,
    required String productUomId,
    required CustomerTier tier,
    required int priceMinor,
  }) {
    if (priceMinor < 0) {
      throw StateError('INVALID_INPUT: price_minor must be >= 0');
    }
    final tp = ProductTierPrice(
      orgId: orgId,
      productId: productId,
      productUomId: productUomId,
      tier: tier,
      priceMinor: priceMinor,
      syncSeq: _nextSeq(),
    );
    _tierPrices['$orgId|$productId|$productUomId|${tier.wire}'] = tp;
    return tp;
  }

  void _deleteDemoProductTierPrice({
    required String orgId,
    required String productId,
    required String productUomId,
    required CustomerTier tier,
  }) {
    final removed = _tierPrices.remove(
      '$orgId|$productId|$productUomId|${tier.wire}',
    );
    if (removed != null) {
      _tombstones.add(
        SyncTombstone(
          tableName: 'product_tier_prices',
          recordId: '$productId:$productUomId:${tier.wire}',
          syncSeq: _nextSeq(),
        ),
      );
    }
  }

  Promotion _upsertDemoPromotion({
    required String orgId,
    String? id,
    required String code,
    required String name,
    PromotionType promoType = PromotionType.percentBps,
    required int valueInt,
    int minSubtotalMinor = 0,
    String? categoryId,
    bool autoApply = false,
    DateTime? startsAt,
    DateTime? endsAt,
    bool isActive = true,
  }) {
    final cleanCode = code.trim().toUpperCase();
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw StateError('INVALID_INPUT: promotion name is required');
    }
    if (valueInt <= 0) {
      throw StateError('INVALID_INPUT: value_int must be > 0');
    }
    if (promoType == PromotionType.percentBps && valueInt > 10000) {
      throw StateError('INVALID_INPUT: percent_bps must be <= 10000');
    }
    if (minSubtotalMinor < 0) {
      throw StateError('INVALID_INPUT: min_subtotal_minor must be >= 0');
    }
    if (startsAt != null && endsAt != null && endsAt.isBefore(startsAt)) {
      throw StateError('INVALID_INPUT: ends_at must be >= starts_at');
    }

    if (id != null && _promotions.containsKey(id)) {
      final existing = _promotions[id]!;
      final updated = Promotion(
        id: id,
        orgId: orgId,
        code: cleanCode.isEmpty ? existing.code : cleanCode,
        name: cleanName,
        promoType: promoType,
        valueInt: valueInt,
        minSubtotalMinor: minSubtotalMinor,
        categoryId: categoryId,
        autoApply: autoApply,
        startsAt: startsAt,
        endsAt: endsAt,
        isActive: isActive,
        syncSeq: _nextSeq(),
      );
      _promotions[id] = updated;
      return updated;
    }

    if (cleanCode.isEmpty) {
      throw StateError('INVALID_INPUT: promotion code is required');
    }
    if (_promotions.values.any(
      (p) => p.orgId == orgId && p.code.toUpperCase() == cleanCode,
    )) {
      throw StateError('Promotion code $cleanCode already exists.');
    }
    final created = Promotion(
      id: id ?? _uuid.v7(),
      orgId: orgId,
      code: cleanCode,
      name: cleanName,
      promoType: promoType,
      valueInt: valueInt,
      minSubtotalMinor: minSubtotalMinor,
      categoryId: categoryId,
      autoApply: autoApply,
      startsAt: startsAt,
      endsAt: endsAt,
      isActive: isActive,
      syncSeq: _nextSeq(),
    );
    _promotions[created.id] = created;
    return created;
  }

  void _applyPosSaleCrm({
    required String orgId,
    required String saleId,
    required String receiptNo,
    required String? customerId,
    required String? promoCode,
    required int subtotalMinor,
    required int totalMinor,
    required List<PosSalePayment> payments,
    required int loyaltyRedeemed,
    required int loyaltyEarned,
    required DateTime occurredAt,
  }) {
    if (promoCode != null) {
      final promo = _promotions.values
          .where(
            (p) =>
                p.orgId == orgId &&
                p.code.toUpperCase() == promoCode.toUpperCase() &&
                p.isValidAt(occurredAt),
          )
          .firstOrNull;
      if (promo == null) {
        throw StateError(
          'PROMO_NOT_FOUND: active promotion $promoCode not found',
        );
      }
      if (subtotalMinor < promo.minSubtotalMinor) {
        throw StateError(
          'PROMO_MIN_SUBTOTAL: subtotal $subtotalMinor is below ${promo.minSubtotalMinor}',
        );
      }
    }

    final storeCreditUsed = payments
        .where((p) => p.method == PosPaymentMethod.storeCredit)
        .fold<int>(0, (s, p) => s + p.amountMinor);

    if (customerId == null) {
      if (storeCreditUsed > 0) {
        throw StateError(
          'STORE_CREDIT_REQUIRES_CUSTOMER: store_credit payment requires customer_id',
        );
      }
      if (loyaltyRedeemed > 0) {
        throw StateError(
          'LOYALTY_REQUIRES_CUSTOMER: cannot redeem loyalty points without customer_id',
        );
      }
      return;
    }

    final cust = _customers[customerId];
    if (cust == null || cust.orgId != orgId) {
      throw StateError('CUSTOMER_NOT_FOUND: customer $customerId not found');
    }
    if (!cust.isActive) {
      throw StateError('CUSTOMER_INACTIVE: customer $customerId is inactive');
    }
    if (loyaltyRedeemed > cust.loyaltyPoints) {
      throw StateError(
        'INSUFFICIENT_LOYALTY_POINTS: requested $loyaltyRedeemed, available ${cust.loyaltyPoints}',
      );
    }
    if (storeCreditUsed > cust.availableCreditMinor) {
      throw StateError(
        'INSUFFICIENT_STORE_CREDIT: available ${cust.availableCreditMinor} is less than $storeCreditUsed',
      );
    }

    var nextCredit = cust.storeCreditMinor;
    if (storeCreditUsed > 0) {
      nextCredit -= storeCreditUsed;
      _creditLedger.add(
        CustomerCreditEntry(
          id: _uuid.v7(),
          orgId: orgId,
          customerId: customerId,
          entryType: CreditLedgerEntryType.saleRedeem,
          deltaMinor: -storeCreditUsed,
          balanceAfterMinor: nextCredit,
          referenceSaleId: saleId,
          note: 'POS sale $receiptNo',
          occurredAt: occurredAt,
          syncSeq: _nextSeq(),
        ),
      );
    }

    var nextPoints = cust.loyaltyPoints;
    if (loyaltyRedeemed > 0) {
      nextPoints -= loyaltyRedeemed;
      _loyaltyLedger.add(
        CustomerLoyaltyEntry(
          id: _uuid.v7(),
          orgId: orgId,
          customerId: customerId,
          entryType: LoyaltyLedgerEntryType.saleRedeem,
          deltaPoints: -loyaltyRedeemed,
          pointsAfter: nextPoints,
          referenceSaleId: saleId,
          note: 'POS sale $receiptNo',
          occurredAt: occurredAt,
          syncSeq: _nextSeq(),
        ),
      );
    }
    if (loyaltyEarned > 0) {
      nextPoints += loyaltyEarned;
      _loyaltyLedger.add(
        CustomerLoyaltyEntry(
          id: _uuid.v7(),
          orgId: orgId,
          customerId: customerId,
          entryType: LoyaltyLedgerEntryType.saleEarn,
          deltaPoints: loyaltyEarned,
          pointsAfter: nextPoints,
          referenceSaleId: saleId,
          note: 'POS sale $receiptNo',
          occurredAt: occurredAt,
          syncSeq: _nextSeq(),
        ),
      );
    }

    if (nextCredit != cust.storeCreditMinor ||
        nextPoints != cust.loyaltyPoints) {
      _customers[customerId] = cust.copyWith(
        storeCreditMinor: nextCredit,
        loyaltyPoints: nextPoints,
        updatedAt: occurredAt,
        syncSeq: _nextSeq(),
      );
    }
  }
}
