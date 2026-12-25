import 'dart:async';

import 'package:collection/collection.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/state/catalog_store.dart';
import 'package:genexync/core/state/node_tree_store.dart';
import 'package:signals_flutter/signals_flutter.dart';

class PosCartLine {
  const PosCartLine({required this.product, required this.inputQty, this.uom});

  final Product product;
  final ProductUom? uom;
  final int inputQty;

  int get multiplierToBase => uom?.multiplierToBase ?? 1;
  int get qtyBase => inputQty * multiplierToBase;
  int get unitPriceMinor =>
      uom?.sellPriceMinor ?? (product.priceMinor * multiplierToBase);
  int get lineTotalMinor => unitPriceMinor * inputQty;

  PosCartLine copyWith({
    ProductUom? uom,
    bool clearUom = false,
    int? inputQty,
  }) {
    return PosCartLine(
      product: product,
      uom: clearUom ? null : (uom ?? this.uom),
      inputQty: inputQty ?? this.inputQty,
    );
  }
}

/// Reactive cart, bound terminal, and local receipts store for the Phase 3 Hybrid POS UI.
class PosCartStore {
  // Gene - Dec, 23, 2026: scope terminal selection for branch-locked roles
  PosCartStore({
    required this._db,
    required this._orgId,
    required this._nodeTreeStore,
    required this._catalogStore,
    required this._inventoryRepository,
    this.scopedNodeId,
    this.orgRole,
  }) {
    boundTerminalId = signal<String?>(null);
    cartLines = signal<List<PosCartLine>>(const []);
    recentSales = signal<List<PosSale>>(const []);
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
      // Gene - Dec, 25, 2026: fail closed when a scoped role has no assigned branch
      if (orgWide) return terminals;
      if (scope == null) {
        return orgRole == null ? terminals : const [];
      }
      // if (scope == null || orgWide) return terminals;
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
    // boundTerminal = computed(() {
    //   final terminals = _nodeTreeStore.terminals.value;
    //   if (terminals.isEmpty) return null;
    //   final id = boundTerminalId.value;
    //   if (id != null) {
    //     final match = terminals.firstWhereOrNull((t) => t.id == id);
    //     if (match != null) return match;
    //   }
    //   return terminals.first;
    // });

    activeStockNode = computed(() {
      final term = boundTerminal.value;
      if (term == null) return null;
      return _nodeTreeStore.physicalNodes.value.firstWhereOrNull(
        (n) => n.id == term.stockNodeId,
      );
    });

    subtotalMinor = computed(
      () => cartLines.value.fold<int>(0, (sum, l) => sum + l.lineTotalMinor),
    );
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
  }

  final AppDatabase _db;
  final String _orgId;
  final NodeTreeStore _nodeTreeStore;
  final CatalogStore _catalogStore;
  final InventoryRepository _inventoryRepository;
  final String? scopedNodeId;
  final String? orgRole;

  late final Signal<String?> boundTerminalId;
  late final Signal<List<PosCartLine>> cartLines;
  late final Signal<List<PosSale>> recentSales;
  late final Signal<bool> isSubmitting;
  late final Signal<PosSale?> lastSale;

  late final Computed<List<PosTerminal>> accessibleTerminals;
  late final Computed<PosTerminal?> boundTerminal;
  late final Computed<StockNode?> activeStockNode;
  late final Computed<int> subtotalMinor;
  late final Computed<int> totalItems;
  late final Computed<int> totalBaseUnits;

  StreamSubscription<String?>? _boundSub;
  StreamSubscription<List<PosSale>>? _salesSub;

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

  void setLineUom(int index, ProductUom? uom) {
    final current = List<PosCartLine>.of(cartLines.value);
    if (index < 0 || index >= current.length) return;
    // Gene - Dec, 23, 2026: merge duplicate cart lines when switching to a UOM already in cart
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
  // void setLineUom(int index, ProductUom? uom) {
  //   final current = List<PosCartLine>.of(cartLines.value);
  //   if (index < 0 || index >= current.length) return;
  //   current[index] = current[index].copyWith(uom: uom, clearUom: uom == null);
  //   cartLines.value = current;
  // }

  void removeLine(int index) {
    final current = List<PosCartLine>.of(cartLines.value);
    if (index < 0 || index >= current.length) return;
    current.removeAt(index);
    cartLines.value = current;
  }

  void clearCart() {
    cartLines.value = const [];
  }

  Future<PosSale> checkout({
    required String deviceId,
    String? receiptNo,
  }) async {
    // Gene - Dec, 23, 2026: guard against double-tap checkout calls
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
      final sale = await _inventoryRepository.recordPosSale(
        orgId: _orgId,
        terminal: terminal,
        deviceId: deviceId,
        receiptNo: receiptNo,
        lines: [
          for (final l in cartLines.value)
            PosSaleLineInput(
              productId: l.product.id,
              productUomId: l.uom?.id,
              inputQty: l.inputQty,
              unitPriceMinorOverride: l.unitPriceMinor,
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
    // Gene - Dec, 25, 2026: guard against double-submit return calls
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
  }
}
