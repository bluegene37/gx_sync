// Gene - Dec, 30, 2026: reactive Signals store for Customer CRM, tier pricing, promotions, and credit/loyalty ledgers
import 'dart:async';

import 'package:collection/collection.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/crm_models.dart';
import 'package:signals_flutter/signals_flutter.dart';

class CrmStore {
  CrmStore({required this._db, required this._orgId}) {
    customers = signal<List<Customer>>(const []);
    allCustomers = signal<List<Customer>>(const []);
    tierPrices = signal<List<ProductTierPrice>>(const []);
    promotions = signal<List<Promotion>>(const []);
    allPromotions = signal<List<Promotion>>(const []);

    tierPricesByKey = computed(() {
      final map = <String, ProductTierPrice>{};
      for (final tp in tierPrices.value) {
        map['${tp.productId}|${tp.productUomId}|${tp.tier.wire}'] = tp;
      }
      return map;
    });

    promotionsByCode = computed(() {
      final map = <String, Promotion>{};
      for (final p in promotions.value) {
        map[p.code.trim().toUpperCase()] = p;
      }
      return map;
    });

    _custSub = _db.crmDao.watchCustomers(_orgId).listen((rows) {
      customers.value = rows;
    });
    _allCustSub = _db.crmDao.watchAllCustomers(_orgId).listen((rows) {
      allCustomers.value = rows;
    });
    _tierSub = _db.crmDao.watchTierPrices(_orgId).listen((rows) {
      tierPrices.value = rows;
    });
    _promoSub = _db.crmDao.watchPromotions(_orgId).listen((rows) {
      promotions.value = rows;
    });
    _allPromoSub = _db.crmDao.watchAllPromotions(_orgId).listen((rows) {
      allPromotions.value = rows;
    });
  }

  final AppDatabase _db;
  final String _orgId;

  late final Signal<List<Customer>> customers;
  late final Signal<List<Customer>> allCustomers;
  late final Signal<List<ProductTierPrice>> tierPrices;
  late final Signal<List<Promotion>> promotions;
  late final Signal<List<Promotion>> allPromotions;

  late final Computed<Map<String, ProductTierPrice>> tierPricesByKey;
  late final Computed<Map<String, Promotion>> promotionsByCode;

  StreamSubscription<List<Customer>>? _custSub;
  StreamSubscription<List<Customer>>? _allCustSub;
  StreamSubscription<List<ProductTierPrice>>? _tierSub;
  StreamSubscription<List<Promotion>>? _promoSub;
  StreamSubscription<List<Promotion>>? _allPromoSub;

  Customer? customerById(String id) =>
      allCustomers.value.firstWhereOrNull((c) => c.id == id);

  int? tierPriceMinor({
    required String productId,
    required String? productUomId,
    required CustomerTier tier,
  }) {
    if (productUomId == null) return null;
    return tierPricesByKey
        .value['$productId|$productUomId|${tier.wire}']
        ?.priceMinor;
  }

  Promotion? promotionByCode(String rawCode) =>
      promotionsByCode.value[rawCode.trim().toUpperCase()];

  Stream<List<CustomerCreditEntry>> watchCreditLedger(String customerId) =>
      _db.crmDao.watchCreditLedger(_orgId, customerId);

  Stream<List<CustomerLoyaltyEntry>> watchLoyaltyLedger(String customerId) =>
      _db.crmDao.watchLoyaltyLedger(_orgId, customerId);

  Future<void> refresh() async {
    final allCust = await _db.crmDao.getAllCustomers(_orgId);
    final tiers = await _db.crmDao.getTierPrices(_orgId);
    final allPromos = await _db.crmDao.getAllPromotions(_orgId);
    batch(() {
      allCustomers.value = allCust;
      customers.value = allCust.where((c) => c.isActive).toList();
      tierPrices.value = tiers;
      allPromotions.value = allPromos;
      promotions.value = allPromos.where((p) => p.isActive).toList();
    });
  }

  Future<void> dispose() async {
    await Future.wait<void>([
      if (_custSub != null) _custSub!.cancel(),
      if (_allCustSub != null) _allCustSub!.cancel(),
      if (_tierSub != null) _tierSub!.cancel(),
      if (_promoSub != null) _promoSub!.cancel(),
      if (_allPromoSub != null) _allPromoSub!.cancel(),
    ]);
  }
}
