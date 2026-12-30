import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:genexync/core/db/app_database.dart';
// Gene - Dec, 30, 2026: wire CrmStore for customer selection, tier pricing, promotions, and loyalty redemption
import 'package:genexync/core/models/crm_models.dart';
import 'package:genexync/core/models/pos_sale.dart';
// Gene - Dec, 25, 2026: import PosShift, OrgSettingsStore, and TaxMath for commercial POS cart
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/state/catalog_store.dart';
import 'package:genexync/core/state/crm_store.dart';
import 'package:genexync/core/state/node_tree_store.dart';
import 'package:genexync/core/state/org_settings_store.dart';
import 'package:genexync/core/utils/tax_math.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:uuid/uuid.dart';

class PosCartLine {
  // Gene - Dec, 30, 2026: support manualPriceOverrideMinor alongside tierPriceMinor
  // Gene - Dec, 30, 2026: support automatic tierPriceMinor override and serialNos selection
  const PosCartLine({
    required this.product,
    required this.inputQty,
    this.uom,
    this.discountMinor = 0,
    this.tierPriceMinor,
    this.manualPriceOverrideMinor,
    this.serialNos = const [],
  });

  final Product product;
  final ProductUom? uom;
  final int inputQty;
  final int discountMinor;
  final int? tierPriceMinor;
  final int? manualPriceOverrideMinor;
  final List<String> serialNos;

  bool get hasManualPriceOverride => manualPriceOverrideMinor != null;
  int get multiplierToBase => uom?.multiplierToBase ?? 1;
  int get unitPriceMinor =>
      manualPriceOverrideMinor ??
      tierPriceMinor ??
      uom?.sellPriceMinor ??
      (product.priceMinor * multiplierToBase);
  int get qtyBase => inputQty * multiplierToBase;
  int get lineTotalMinor => unitPriceMinor * inputQty;

  PosCartLine copyWith({
    ProductUom? uom,
    bool clearUom = false,
    int? inputQty,
    int? discountMinor,
    int? tierPriceMinor,
    bool clearTierPrice = false,
    int? manualPriceOverrideMinor,
    bool clearManualPrice = false,
    List<String>? serialNos,
  }) {
    return PosCartLine(
      product: product,
      uom: clearUom ? null : (uom ?? this.uom),
      inputQty: inputQty ?? this.inputQty,
      discountMinor: discountMinor ?? this.discountMinor,
      tierPriceMinor: clearTierPrice
          ? null
          : (tierPriceMinor ?? this.tierPriceMinor),
      manualPriceOverrideMinor: clearManualPrice
          ? null
          : (manualPriceOverrideMinor ?? this.manualPriceOverrideMinor),
      serialNos: serialNos ?? this.serialNos,
    );
  }
}

/// Reactive cart, bound terminal, held carts, tax/discount totals, and local receipts store.
class PosCartStore {
  // Gene - Dec, 30, 2026: wire CrmStore for customer tier pricing, promotions, and loyalty redemption
  // Gene - Dec, 25, 2026: wire OrgSettingsStore for synced tax rules, discounts, and offline held carts
  PosCartStore({
    required this._db,
    required this._orgId,
    required this._nodeTreeStore,
    required this._catalogStore,
    required this._inventoryRepository,
    this.orgSettingsStore,
    this.crmStore,
    this.scopedNodeId,
    this.orgRole,
  }) {
    boundTerminalId = signal<String?>(null);
    cartLines = signal<List<PosCartLine>>(const []);
    cartDiscountBps = signal<int>(0);
    cartDiscountFixedMinor = signal<int>(0);
    customerName = signal<String>('');
    selectedCustomer = signal<Customer?>(null);
    manualPromoCode = signal<String?>(null);
    redeemedLoyaltyPoints = signal<int>(0);
    saleNotes = signal<String>('');
    overrideAuthorizerUserId = signal<String?>(null);
    recentSales = signal<List<PosSale>>(const []);
    heldCarts = signal<List<HeldCartSummary>>(const []);
    // Gene - Dec, 30, 2026: track active open shift reactively from Drift across restarts and terminal switches
    activeShift = signal<PosShift?>(null);
    isSubmitting = signal<bool>(false);
    lastSale = signal<PosSale?>(null);

    accessibleTerminals = computed(() {
      final terminals = _nodeTreeStore.terminals.value;
      final scope = scopedNodeId;
      final orgWide = const {
        'owner',
        'admin',
        'warehouse_manager',
      }.contains(orgRole);
      if (orgWide) return terminals;
      if (scope == null) {
        return orgRole == null ? terminals : const [];
      }
      final subtree = _nodeTreeStore.subtreeIdsOf(scope);
      return terminals
          .where(
            (t) =>
                subtree.contains(t.locationNodeId) ||
                subtree.contains(t.stockNodeId),
          )
          .toList();
    });

    boundTerminal = computed(() {
      final terminals = accessibleTerminals.value;
      if (terminals.isEmpty) return null;
      final id = boundTerminalId.value;
      if (id != null) {
        final match = terminals.firstWhereOrNull((t) => t.id == id);
        if (match != null) return match;
      }
      return terminals.first;
    });

    activeStockNode = computed(() {
      final term = boundTerminal.value;
      if (term == null) return null;
      return _nodeTreeStore.physicalNodes.value.firstWhereOrNull(
        (n) => n.id == term.stockNodeId,
      );
    });

    appliedPromotion = computed(() {
      final crm = crmStore;
      if (crm == null) return null;
      final lines = cartLines.value;
      final rawSub = lines.fold<int>(0, (s, l) => s + l.lineTotalMinor);
      final now = DateTime.now().toUtc();
      final manualCode = manualPromoCode.value;
      if (manualCode != null && manualCode.trim().isNotEmpty) {
        final match = crm.promotionByCode(manualCode);
        if (match == null ||
            !match.isValidAt(now) ||
            rawSub < match.minSubtotalMinor) {
          return null;
        }
        return match;
      }
      Promotion? best;
      var bestDiscount = 0;
      for (final p in crm.promotions.value) {
        if (!p.autoApply || !p.isValidAt(now)) continue;
        if (rawSub < p.minSubtotalMinor) continue;
        final eligible = _eligibleSubtotalForPromo(lines, p);
        final disc = p.computeDiscountMinor(eligibleSubtotalMinor: eligible);
        if (disc > bestDiscount) {
          bestDiscount = disc;
          best = p;
        }
      }
      return best;
    });

    promoDiscountMinor = computed(() {
      final p = appliedPromotion.value;
      if (p == null) return 0;
      final eligible = _eligibleSubtotalForPromo(cartLines.value, p);
      return p.computeDiscountMinor(eligibleSubtotalMinor: eligible);
    });

    loyaltyDiscountMinor = computed(() {
      final pts = redeemedLoyaltyPoints.value;
      if (pts <= 0 || selectedCustomer.value == null) return 0;
      final pointValue =
          orgSettingsStore?.settings.value.loyaltyPointValueMinor ?? 1;
      return pts * pointValue;
    });

    orderTotals = computed(() {
      final orgCfg = orgSettingsStore?.settings.value;
      final defaultBps = orgCfg?.defaultTaxRateBps ?? 0;
      final inclusive = orgCfg?.taxInclusive ?? false;
      return TaxMath.computeOrderTotals(
        lines: [
          for (final l in cartLines.value)
            TaxableLineInput(
              lineGrossMinor: l.lineTotalMinor,
              discountMinor: l.discountMinor,
              taxRateBps: l.product.taxRateBps,
            ),
        ],
        defaultTaxRateBps: defaultBps,
        taxInclusive: inclusive,
        cartDiscountBps: cartDiscountBps.value,
        cartDiscountFixedMinor:
            cartDiscountFixedMinor.value +
            promoDiscountMinor.value +
            loyaltyDiscountMinor.value,
      );
    });

    subtotalMinor = computed(() => orderTotals.value.subtotalMinor);
    discountMinor = computed(() => orderTotals.value.totalDiscountMinor);
    taxMinor = computed(() => orderTotals.value.taxMinor);
    grandTotalMinor = computed(() => orderTotals.value.grandTotalMinor);
    totalItems = computed(
      () => cartLines.value.fold<int>(0, (sum, l) => sum + l.inputQty),
    );
    totalBaseUnits = computed(
      () => cartLines.value.fold<int>(0, (sum, l) => sum + l.qtyBase),
    );

    _boundSub = _db.settingsDao.watchBoundPosTerminalId().listen((id) {
      boundTerminalId.value = id;
    });
    _salesSub = _db.transferDao.watchLocalPosSalesWithLines(_orgId).listen((s) {
      recentSales.value = s;
    });
    _heldSub = _db.transferDao.watchHeldCarts(_orgId).listen((carts) {
      heldCarts.value = carts;
    });
    _shiftTermEffect = effect(() {
      final termId = boundTerminal.value?.id;
      if (termId == _watchedShiftTerminalId) return;
      _watchedShiftTerminalId = termId;
      unawaited(_shiftSub?.cancel());
      _shiftSub = null;
      if (termId == null) {
        activeShift.value = null;
        return;
      }
      _shiftSub = _db.transferDao.watchOpenShift(_orgId, termId).listen((
        shift,
      ) {
        activeShift.value = shift;
      });
    });

    if (crmStore != null) {
      _crmSyncEffect = effect(() {
        final cust = selectedCustomer.value;
        final tierPrices = crmStore!.tierPricesByKey.value;
        final allCusts = crmStore!.allCustomers.value;
        if (cust != null) {
          final latest = allCusts.firstWhereOrNull((c) => c.id == cust.id);
          if (latest != null && latest != cust) {
            selectedCustomer.value = latest;
          }
        }
        // Keep cart line tier prices aligned when tier prices or customer change.
        if (tierPrices.isNotEmpty || cust != null) {
          _repriceLinesForCustomer(selectedCustomer.value);
        }
      });
    }
  }

  final AppDatabase _db;
  final String _orgId;
  final NodeTreeStore _nodeTreeStore;
  final CatalogStore _catalogStore;
  final InventoryRepository _inventoryRepository;
  final OrgSettingsStore? orgSettingsStore;
  final CrmStore? crmStore;
  final String? scopedNodeId;
  final String? orgRole;
  static const _uuid = Uuid();

  late final Signal<String?> boundTerminalId;
  late final Signal<List<PosCartLine>> cartLines;
  late final Signal<int> cartDiscountBps;
  late final Signal<int> cartDiscountFixedMinor;
  late final Signal<String> customerName;
  late final Signal<Customer?> selectedCustomer;
  late final Signal<String?> manualPromoCode;
  late final Signal<int> redeemedLoyaltyPoints;
  late final Signal<String> saleNotes;
  late final Signal<String?> overrideAuthorizerUserId;
  late final Signal<List<PosSale>> recentSales;
  late final Signal<List<HeldCartSummary>> heldCarts;
  late final Signal<PosShift?> activeShift;
  late final Signal<bool> isSubmitting;
  late final Signal<PosSale?> lastSale;

  late final Computed<List<PosTerminal>> accessibleTerminals;
  late final Computed<PosTerminal?> boundTerminal;
  late final Computed<StockNode?> activeStockNode;
  late final Computed<Promotion?> appliedPromotion;
  late final Computed<int> promoDiscountMinor;
  late final Computed<int> loyaltyDiscountMinor;
  late final Computed<PosOrderTotals> orderTotals;
  late final Computed<int> subtotalMinor;
  late final Computed<int> discountMinor;
  late final Computed<int> taxMinor;
  late final Computed<int> grandTotalMinor;
  late final Computed<int> totalItems;
  late final Computed<int> totalBaseUnits;

  StreamSubscription<String?>? _boundSub;
  StreamSubscription<List<PosSale>>? _salesSub;
  StreamSubscription<List<HeldCartSummary>>? _heldSub;
  StreamSubscription<PosShift?>? _shiftSub;
  EffectCleanup? _shiftTermEffect;
  EffectCleanup? _crmSyncEffect;
  String? _watchedShiftTerminalId;

  int _eligibleSubtotalForPromo(List<PosCartLine> lines, Promotion promo) {
    if (promo.categoryId == null) {
      return lines.fold<int>(0, (s, l) => s + l.lineTotalMinor);
    }
    return lines
        .where((l) => l.product.categoryId == promo.categoryId)
        .fold<int>(0, (s, l) => s + l.lineTotalMinor);
  }

  int? _resolveTierPriceMinor(
    Product product,
    ProductUom? uom,
    Customer? customer,
  ) {
    if (customer == null || crmStore == null) return null;
    final uomId =
        uom?.id ??
        _catalogStore.uomsByProductId.value[product.id]
            ?.firstWhereOrNull((u) => u.multiplierToBase == 1)
            ?.id;
    return crmStore!.tierPriceMinor(
      productId: product.id,
      productUomId: uomId,
      tier: customer.tier,
    );
  }

  void _repriceLinesForCustomer(Customer? customer) {
    final current = cartLines.value;
    if (current.isEmpty) return;
    var changed = false;
    final next = <PosCartLine>[];
    for (final line in current) {
      final tp = _resolveTierPriceMinor(line.product, line.uom, customer);
      if (tp != line.tierPriceMinor) {
        changed = true;
        next.add(line.copyWith(tierPriceMinor: tp, clearTierPrice: tp == null));
      } else {
        next.add(line);
      }
    }
    if (changed) {
      cartLines.value = next;
    }
  }

  void selectCustomer(Customer? customer) {
    batch(() {
      selectedCustomer.value = customer;
      customerName.value = customer?.name ?? '';
      if (customer == null) {
        redeemedLoyaltyPoints.value = 0;
      } else if (redeemedLoyaltyPoints.value > customer.loyaltyPoints) {
        redeemedLoyaltyPoints.value = customer.loyaltyPoints;
      }
    });
    _repriceLinesForCustomer(customer);
  }

  void applyPromoCode(String rawCode) {
    final clean = rawCode.trim().toUpperCase();
    if (clean.isEmpty) {
      clearPromo();
      return;
    }
    final promo = crmStore?.promotionByCode(clean);
    if (promo == null || !promo.isValidAt(DateTime.now().toUtc())) {
      throw StateError('Promotion "$clean" is not active or does not exist.');
    }
    final rawSub = cartLines.value.fold<int>(0, (s, l) => s + l.lineTotalMinor);
    if (rawSub < promo.minSubtotalMinor) {
      throw StateError(
        'Promotion "$clean" requires a minimum subtotal of ${promo.minSubtotalMinor} minor units.',
      );
    }
    manualPromoCode.value = clean;
  }

  void clearPromo() {
    manualPromoCode.value = null;
  }

  void setRedeemedLoyaltyPoints(int points) {
    final cust = selectedCustomer.value;
    if (cust == null || points <= 0) {
      redeemedLoyaltyPoints.value = 0;
      return;
    }
    redeemedLoyaltyPoints.value = points.clamp(0, cust.loyaltyPoints);
  }

  // Gene - Dec, 30, 2026: update boundTerminalId immediately before persisting to Drift so deep-link and dropdown switches apply synchronously
  Future<void> selectTerminal(String terminalId) async {
    boundTerminalId.value = terminalId;
    await _db.settingsDao.setBoundPosTerminalId(terminalId);
  }
  // Future<void> selectTerminal(String terminalId) async {
  //   await _db.settingsDao.setBoundPosTerminalId(terminalId);
  //   boundTerminalId.value = terminalId;
  // }

  Future<ResolvedBarcodeItem?> scanBarcode(String rawBarcode) async {
    final code = rawBarcode.trim();
    if (code.isEmpty) return null;
    final resolved = await _catalogStore.resolveBarcode(code);
    if (resolved == null) return null;
    addProduct(resolved.product, uom: resolved.uom);
    return resolved;
  }

  void addProduct(Product product, {ProductUom? uom}) {
    final chosenUom =
        uom ??
        _catalogStore.uomsByProductId.value[product.id]?.firstWhereOrNull(
          (u) => u.isDefaultSell,
        ) ??
        _catalogStore.uomsByProductId.value[product.id]?.firstOrNull;
    final tierPrice = _resolveTierPriceMinor(
      product,
      chosenUom,
      selectedCustomer.value,
    );
    final current = List<PosCartLine>.of(cartLines.value);
    final idx = current.indexWhere(
      (l) => l.product.id == product.id && l.uom?.id == chosenUom?.id,
    );
    if (idx >= 0) {
      current[idx] = current[idx].copyWith(
        inputQty: current[idx].inputQty + 1,
        tierPriceMinor: tierPrice,
        clearTierPrice: tierPrice == null,
      );
    } else {
      current.add(
        PosCartLine(
          product: product,
          uom: chosenUom,
          inputQty: 1,
          tierPriceMinor: tierPrice,
        ),
      );
    }
    cartLines.value = current;
  }

  void setLineQty(int index, int qty) {
    final current = List<PosCartLine>.of(cartLines.value);
    if (index < 0 || index >= current.length) return;
    if (qty <= 0) {
      current.removeAt(index);
    } else {
      current[index] = current[index].copyWith(inputQty: qty);
    }
    cartLines.value = current;
  }

  void setLineSerials(int index, List<String> serialNos) {
    final current = List<PosCartLine>.of(cartLines.value);
    if (index < 0 || index >= current.length) return;
    current[index] = current[index].copyWith(serialNos: serialNos);
    cartLines.value = current;
  }

  void setLineDiscountMinor(int index, int discountMinor) {
    final current = List<PosCartLine>.of(cartLines.value);
    if (index < 0 || index >= current.length) return;
    final clamped = discountMinor.clamp(0, current[index].lineTotalMinor);
    current[index] = current[index].copyWith(discountMinor: clamped);
    cartLines.value = current;
  }

  // Gene - Dec, 30, 2026: support manual unit sell price overrides on cart lines
  void setLineManualPrice(
    int index,
    int? priceMinor, {
    String? authorizerUserId,
  }) {
    final current = List<PosCartLine>.of(cartLines.value);
    if (index < 0 || index >= current.length) return;
    current[index] = current[index].copyWith(
      manualPriceOverrideMinor: priceMinor,
      clearManualPrice: priceMinor == null,
    );
    cartLines.value = current;
    if (authorizerUserId != null) {
      overrideAuthorizerUserId.value = authorizerUserId;
    }
  }

  bool get hasManualPriceOverride =>
      cartLines.value.any((l) => l.hasManualPriceOverride);

  void setCartDiscount({int? bps, int? fixedMinor}) {
    batch(() {
      if (bps != null) cartDiscountBps.value = bps.clamp(0, 10000);
      if (fixedMinor != null) {
        cartDiscountFixedMinor.value = fixedMinor < 0 ? 0 : fixedMinor;
      }
    });
  }

  void setLineUom(int index, ProductUom? uom) {
    final current = List<PosCartLine>.of(cartLines.value);
    if (index < 0 || index >= current.length) return;
    final tierPrice = _resolveTierPriceMinor(
      current[index].product,
      uom,
      selectedCustomer.value,
    );
    final updated = current[index].copyWith(
      uom: uom,
      clearUom: uom == null,
      tierPriceMinor: tierPrice,
      clearTierPrice: tierPrice == null,
    );
    final dupIndex = current.indexWhere(
      (l) => l.product.id == updated.product.id && l.uom?.id == updated.uom?.id,
    );
    if (dupIndex >= 0 && dupIndex != index) {
      current[dupIndex] = current[dupIndex].copyWith(
        inputQty: current[dupIndex].inputQty + updated.inputQty,
      );
      current.removeAt(index);
    } else {
      current[index] = updated;
    }
    cartLines.value = current;
  }

  void removeLine(int index) {
    final current = List<PosCartLine>.of(cartLines.value);
    if (index < 0 || index >= current.length) return;
    current.removeAt(index);
    cartLines.value = current;
  }

  void clearCart() {
    batch(() {
      cartLines.value = const [];
      cartDiscountBps.value = 0;
      cartDiscountFixedMinor.value = 0;
      customerName.value = '';
      selectedCustomer.value = null;
      manualPromoCode.value = null;
      redeemedLoyaltyPoints.value = 0;
      saleNotes.value = '';
      overrideAuthorizerUserId.value = null;
    });
  }

  /// Parks the current cart into Drift so the cashier can serve another customer offline.
  Future<HeldCartSummary> holdCurrentCart({String? label}) async {
    final terminal = boundTerminal.value;
    if (terminal == null) {
      throw StateError('No active POS terminal configured.');
    }
    if (cartLines.value.isEmpty) {
      throw StateError('Cart is empty.');
    }
    final totals = orderTotals.value;
    final payload = jsonEncode({
      'discount_bps': cartDiscountBps.value,
      'discount_fixed_minor': cartDiscountFixedMinor.value,
      'customer_name': customerName.value,
      'notes': saleNotes.value,
      'lines': [
        for (final l in cartLines.value)
          {
            'product_id': l.product.id,
            'uom_id': l.uom?.id,
            'input_qty': l.inputQty,
            'discount_minor': l.discountMinor,
          },
      ],
    });
    final cleanLabel = (label?.trim().isNotEmpty ?? false)
        ? label!.trim()
        : (customerName.value.trim().isNotEmpty
              ? customerName.value.trim()
              : 'Held Cart (${totalItems.value} items)');
    final summary = HeldCartSummary(
      id: _uuid.v7(),
      orgId: _orgId,
      posTerminalId: terminal.id,
      label: cleanLabel,
      itemCount: totalItems.value,
      totalMinor: totals.grandTotalMinor,
      payloadJson: payload,
      savedAt: DateTime.now().toUtc(),
    );
    await _db.transferDao.saveHeldCart(summary);
    clearCart();
    return summary;
  }

  Future<void> recallHeldCart(HeldCartSummary held) async {
    final decoded = jsonDecode(held.payloadJson);
    if (decoded is! Map) return;
    final productById = {for (final p in _catalogStore.products.value) p.id: p};
    final uomsById = {for (final u in _catalogStore.allUoms.value) u.id: u};
    final restored = <PosCartLine>[];
    final rawLines = decoded['lines'] as List<dynamic>? ?? const [];
    for (final raw in rawLines) {
      if (raw is! Map) continue;
      final prod = productById[raw['product_id']];
      if (prod == null) continue;
      final uomId = raw['uom_id'] as String?;
      restored.add(
        PosCartLine(
          product: prod,
          uom: uomId == null ? null : uomsById[uomId],
          inputQty: (raw['input_qty'] as num?)?.toInt() ?? 1,
          discountMinor: (raw['discount_minor'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    batch(() {
      cartLines.value = restored;
      cartDiscountBps.value = (decoded['discount_bps'] as num?)?.toInt() ?? 0;
      cartDiscountFixedMinor.value =
          (decoded['discount_fixed_minor'] as num?)?.toInt() ?? 0;
      customerName.value = decoded['customer_name'] as String? ?? '';
      saleNotes.value = decoded['notes'] as String? ?? '';
    });
    await _db.transferDao.deleteHeldCart(held.id);
  }

  Future<void> deleteHeldCart(String id) => _db.transferDao.deleteHeldCart(id);

  Future<PosSale> checkout({
    required String deviceId,
    String? receiptNo,
    String? shiftId,
    List<PosSalePayment> payments = const [],
    String? customerNameOverride,
    String? notesOverride,
    String? authorizerUserId,
  }) async {
    if (isSubmitting.value) {
      throw StateError('Checkout is already in progress.');
    }
    final terminal = boundTerminal.value;
    if (terminal == null) {
      throw StateError('No active POS terminal configured.');
    }
    if (cartLines.value.isEmpty) {
      throw StateError('Add at least one item to complete the sale.');
    }

    final cust = selectedCustomer.value;
    final storeCreditUsed = payments
        .where((p) => p.method == PosPaymentMethod.storeCredit)
        .fold<int>(0, (s, p) => s + p.amountMinor);
    if (storeCreditUsed > 0) {
      if (cust == null) {
        throw StateError(
          'STORE_CREDIT_REQUIRES_CUSTOMER: select a customer to pay with Store Credit.',
        );
      }
      if (storeCreditUsed > cust.availableCreditMinor) {
        throw StateError(
          'INSUFFICIENT_STORE_CREDIT: available balance ${cust.availableCreditMinor} is less than $storeCreditUsed.',
        );
      }
    }

    isSubmitting.value = true;
    try {
      final totals = orderTotals.value;
      final lines = cartLines.value;
      final promo = appliedPromotion.value;
      final loyaltyPts = cust != null ? redeemedLoyaltyPoints.value : 0;
      final sale = await _inventoryRepository.recordPosSale(
        orgId: _orgId,
        terminal: terminal,
        deviceId: deviceId,
        receiptNo: receiptNo,
        shiftId: shiftId,
        discountMinor: totals.totalDiscountMinor,
        taxMinor: totals.taxMinor,
        taxInclusive: totals.taxInclusive,
        payments: payments,
        customerId: cust?.id,
        customerName: customerNameOverride ?? customerName.value,
        promoCode: promo?.code,
        loyaltyPointsRedeemed: loyaltyPts,
        authorizerUserId: authorizerUserId ?? overrideAuthorizerUserId.value,
        notes: notesOverride ?? saleNotes.value,
        lines: [
          for (var i = 0; i < lines.length; i++)
            PosSaleLineInput(
              productId: lines[i].product.id,
              productUomId: lines[i].uom?.id,
              inputQty: lines[i].inputQty,
              unitPriceMinorOverride: lines[i].unitPriceMinor,
              discountMinor: lines[i].discountMinor,
              taxMinor: i < totals.lineTaxesMinor.length
                  ? totals.lineTaxesMinor[i]
                  : 0,
              serialNos: lines[i].serialNos,
            ),
        ],
      );
      lastSale.value = sale;
      clearCart();
      return sale;
    } finally {
      isSubmitting.value = false;
    }
  }

  // Gene - Dec, 30, 2026: forward refundMethod/shiftId on returns and add voidSale
  Future<String> submitReturn({
    required String deviceId,
    required PosTerminal terminal,
    required List<PosReturnLineInput> lines,
    String? originalSaleId,
    bool markRefunded = false,
    String refundMethod = 'original',
    String? shiftId,
    String? customerId,
  }) async {
    if (isSubmitting.value) {
      throw StateError('Return is already in progress.');
    }
    isSubmitting.value = true;
    try {
      return await _inventoryRepository.recordPosReturn(
        orgId: _orgId,
        terminal: terminal,
        deviceId: deviceId,
        originalSaleId: originalSaleId,
        markRefunded: markRefunded,
        refundMethod: refundMethod,
        shiftId: shiftId,
        customerId: customerId,
        lines: lines,
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  // Gene - Dec, 30, 2026: forward optional authorizerUserId when manager approves receipt void
  Future<String> voidSale({
    required String deviceId,
    required PosSale sale,
    String reason = '',
    String? authorizerUserId,
  }) async {
    if (isSubmitting.value) {
      throw StateError('Void is already in progress.');
    }
    isSubmitting.value = true;
    try {
      return await _inventoryRepository.voidPosSale(
        orgId: _orgId,
        sale: sale,
        deviceId: deviceId,
        reason: reason,
        authorizerUserId: authorizerUserId,
      );
    } finally {
      isSubmitting.value = false;
    }
  }
  // Future<String> submitReturn({
  //   required String deviceId,
  //   required PosTerminal terminal,
  //   required List<PosReturnLineInput> lines,
  //   String? originalSaleId,
  //   bool markRefunded = false,
  // }) async {
  //   if (isSubmitting.value) {
  //     throw StateError('Return is already in progress.');
  //   }
  //   isSubmitting.value = true;
  //   try {
  //     return await _inventoryRepository.recordPosReturn(
  //       orgId: _orgId,
  //       terminal: terminal,
  //       deviceId: deviceId,
  //       originalSaleId: originalSaleId,
  //       markRefunded: markRefunded,
  //       lines: lines,
  //     );
  //   } finally {
  //     isSubmitting.value = false;
  //   }
  // }

  Future<void> dispose() async {
    _shiftTermEffect?.call();
    _crmSyncEffect?.call();
    await _boundSub?.cancel();
    await _salesSub?.cancel();
    await _heldSub?.cancel();
    await _shiftSub?.cancel();
  }
}
