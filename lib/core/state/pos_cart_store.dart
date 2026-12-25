import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/pos_sale.dart';
// Gene - Dec, 25, 2026: import PosShift, OrgSettingsStore, and TaxMath for commercial POS cart
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/state/catalog_store.dart';
import 'package:genexync/core/state/node_tree_store.dart';
import 'package:genexync/core/state/org_settings_store.dart';
import 'package:genexync/core/utils/tax_math.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:uuid/uuid.dart';

class PosCartLine {
  const PosCartLine({
    required this.product,
    required this.inputQty,
    this.uom,
    this.discountMinor = 0,
  });

  final Product product;
  final ProductUom? uom;
  final int inputQty;
  final int discountMinor;

  int get multiplierToBase => uom?.multiplierToBase ?? 1;
  int get qtyBase => inputQty * multiplierToBase;
  int get unitPriceMinor =>
      uom?.sellPriceMinor ?? (product.priceMinor * multiplierToBase);
  int get lineTotalMinor => unitPriceMinor * inputQty;

  PosCartLine copyWith({
    ProductUom? uom,
    bool clearUom = false,
    int? inputQty,
    int? discountMinor,
  }) {
    return PosCartLine(
      product: product,
      uom: clearUom ? null : (uom ?? this.uom),
      inputQty: inputQty ?? this.inputQty,
      discountMinor: discountMinor ?? this.discountMinor,
    );
  }
}

/// Reactive cart, bound terminal, held carts, tax/discount totals, and local receipts store.
class PosCartStore {
  // Gene - Dec, 25, 2026: wire OrgSettingsStore for synced tax rules, discounts, and offline held carts
  PosCartStore({
    required this._db,
    required this._orgId,
    required this._nodeTreeStore,
    required this._catalogStore,
    required this._inventoryRepository,
    this.orgSettingsStore,
    this.scopedNodeId,
    this.orgRole,
  }) {
    boundTerminalId = signal<String?>(null);
    cartLines = signal<List<PosCartLine>>(const []);
    cartDiscountBps = signal<int>(0);
    cartDiscountFixedMinor = signal<int>(0);
    customerName = signal<String>('');
    saleNotes = signal<String>('');
    recentSales = signal<List<PosSale>>(const []);
    heldCarts = signal<List<HeldCartSummary>>(const []);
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
        cartDiscountFixedMinor: cartDiscountFixedMinor.value,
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
  }

  final AppDatabase _db;
  final String _orgId;
  final NodeTreeStore _nodeTreeStore;
  final CatalogStore _catalogStore;
  final InventoryRepository _inventoryRepository;
  final OrgSettingsStore? orgSettingsStore;
  final String? scopedNodeId;
  final String? orgRole;
  static const _uuid = Uuid();

  late final Signal<String?> boundTerminalId;
  late final Signal<List<PosCartLine>> cartLines;
  late final Signal<int> cartDiscountBps;
  late final Signal<int> cartDiscountFixedMinor;
  late final Signal<String> customerName;
  late final Signal<String> saleNotes;
  late final Signal<List<PosSale>> recentSales;
  late final Signal<List<HeldCartSummary>> heldCarts;
  late final Signal<bool> isSubmitting;
  late final Signal<PosSale?> lastSale;

  late final Computed<List<PosTerminal>> accessibleTerminals;
  late final Computed<PosTerminal?> boundTerminal;
  late final Computed<StockNode?> activeStockNode;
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

  Future<void> selectTerminal(String terminalId) async {
    await _db.settingsDao.setBoundPosTerminalId(terminalId);
    boundTerminalId.value = terminalId;
  }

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
    final current = List<PosCartLine>.of(cartLines.value);
    final idx = current.indexWhere(
      (l) => l.product.id == product.id && l.uom?.id == chosenUom?.id,
    );
    if (idx >= 0) {
      current[idx] = current[idx].copyWith(inputQty: current[idx].inputQty + 1);
    } else {
      current.add(PosCartLine(product: product, uom: chosenUom, inputQty: 1));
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

  void setLineDiscountMinor(int index, int discountMinor) {
    final current = List<PosCartLine>.of(cartLines.value);
    if (index < 0 || index >= current.length) return;
    final clamped = discountMinor.clamp(0, current[index].lineTotalMinor);
    current[index] = current[index].copyWith(discountMinor: clamped);
    cartLines.value = current;
  }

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
    final updated = current[index].copyWith(uom: uom, clearUom: uom == null);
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
      saleNotes.value = '';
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

    isSubmitting.value = true;
    try {
      final totals = orderTotals.value;
      final lines = cartLines.value;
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
        customerName: customerNameOverride ?? customerName.value,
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

  Future<String> submitReturn({
    required String deviceId,
    required PosTerminal terminal,
    required List<PosReturnLineInput> lines,
    String? originalSaleId,
    bool markRefunded = false,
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
        lines: lines,
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> dispose() async {
    await _boundSub?.cancel();
    await _salesSub?.cancel();
    await _heldSub?.cancel();
  }
}
