import 'dart:async';

import 'package:collection/collection.dart';
// Gene - Dec, 25, 2026: import services for digits-only quantity input formatting and keyboard shortcuts
import 'package:flutter/services.dart';
// Gene - Dec, 30, 2026: import Customer CRM models for POS customer selection, tier pricing, promo, and loyalty controls
import 'package:genexync/core/models/crm_models.dart';
import 'package:genexync/core/models/pos_sale.dart';
// Gene - Dec, 25, 2026: import commercial POS shift models and dialogs
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/models/product_catalog.dart';
// Gene - Dec, 30, 2026: import serial/kit models and serial picker for serialized POS sales
import 'package:genexync/core/models/serial_kit_models.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
// Gene - Dec, 30, 2026: import ESC/POS encoder and thermal printer transport for cash drawer kick
import 'package:genexync/core/services/esc_pos_encoder.dart';
import 'package:genexync/core/services/printer/printer_transport.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/features/catalog/widgets/serial_and_bom_dialogs.dart';
import 'package:genexync/ui/features/pos/widgets/held_carts_dialog.dart';
// Gene - Dec, 30, 2026: use PosReturnAndVoidDialog for offline partial returns and receipt voids
import 'package:genexync/ui/features/pos/widgets/pos_return_and_void_dialog.dart';
import 'package:genexync/ui/features/pos/widgets/receipt_preview_dialog.dart';
import 'package:genexync/ui/features/pos/widgets/shift_management_dialog.dart';
import 'package:genexync/ui/features/pos/widgets/tender_checkout_dialog.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
// Gene - Dec, 30, 2026: import PinOverrideDialog and RegisterLockOverlay for floor PIN security
import 'package:genexync/ui/widgets/pin_override_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:uuid/uuid.dart';

class PosTerminalScreen extends StatefulWidget {
  // Gene - Dec, 30, 2026: support parameterized tab, terminalId, and saleId deep-link hydration
  const PosTerminalScreen({
    super.key,
    required this.workspace,
    this.initialTab,
    this.initialTerminalId,
    this.initialSaleId,
  });

  final ActiveWorkspace workspace;
  final String? initialTab;
  final String? initialTerminalId;
  final String? initialSaleId;

  @override
  State<PosTerminalScreen> createState() => _PosTerminalScreenState();
}

class _PosTerminalScreenState extends State<PosTerminalScreen> {
  int _mode = 0; // 0 = Register, 1 = Receipts & Returns
  String? _highlightedSaleId;
  final GlobalKey _highlightedSaleKey = GlobalKey();
  final _barcodeCtrl = TextEditingController();
  // Gene - Dec, 23, 2026: keep barcode field focused for scanner guns and show inline errors
  final _barcodeFocusNode = FocusNode();
  String? _barcodeError;
  final _searchCtrl = TextEditingController();
  // Gene - Dec, 25, 2026: track search focus node and open shift for POS shortcuts and drawer reconciliation
  final _searchFocusNode = FocusNode();
  // Gene - Dec, 30, 2026: track promo code input and loyalty points input in POS cart
  final _promoCtrl = TextEditingController();
  final _loyaltyCtrl = TextEditingController();
  String _searchQuery = '';
  List<PosSale> _cloudSales = const [];
  bool _loadingCloudSales = false;
  // Gene - Dec, 30, 2026: track register lock state and global HID wedge subscription
  bool _isLocked = false;
  StreamSubscription<String>? _scanSub;
  static const _uuid = Uuid();

  @override
  void initState() {
    super.initState();
    _scanSub = widget.workspace.hidScanner.onScan.listen(_onWedgeScan);
    _applyRouteParams(isInit: true);
  }

  @override
  void didUpdateWidget(covariant PosTerminalScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab ||
        oldWidget.initialTerminalId != widget.initialTerminalId ||
        oldWidget.initialSaleId != widget.initialSaleId) {
      _applyRouteParams(isInit: false);
    }
  }

  void _applyRouteParams({required bool isInit}) {
    final tab = widget.initialTab?.trim().toLowerCase();
    final termId = widget.initialTerminalId?.trim();
    final saleId = widget.initialSaleId?.trim();

    if (termId != null && termId.isNotEmpty) {
      widget.workspace.posCartStore.selectTerminal(termId);
    }

    var nextMode = _mode;
    if (tab == 'receipts') {
      nextMode = 1;
    } else if (tab == 'register') {
      nextMode = 0;
    } else if (saleId != null && saleId.isNotEmpty) {
      nextMode = 1;
    }

    if (isInit) {
      _mode = nextMode;
      _highlightedSaleId = (saleId != null && saleId.isNotEmpty)
          ? saleId
          : null;
    } else {
      setState(() {
        _mode = nextMode;
        _highlightedSaleId = (saleId != null && saleId.isNotEmpty)
            ? saleId
            : null;
      });
    }

    if (nextMode == 1) {
      final activeTerm = (termId != null && termId.isNotEmpty)
          ? termId
          : widget.workspace.posCartStore.boundTerminal.value?.id;
      if (activeTerm != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _loadCloudSales(activeTerm);
        });
      }
    }
    if (_highlightedSaleId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _highlightedSaleKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 220),
          );
        }
      });
    }
  }

  bool get _isScreenActive {
    if (!mounted || _isLocked) return false;
    var offstage = false;
    context.visitAncestorElements((el) {
      if (el.widget is Offstage && (el.widget as Offstage).offstage) {
        offstage = true;
        return false;
      }
      return true;
    });
    return !offstage && (ModalRoute.of(context)?.isCurrent ?? true);
  }

  Future<void> _onWedgeScan(String code) async {
    if (!_isScreenActive) return;
    if (_mode != 0) setState(() => _mode = 0);
    final found = await widget.workspace.posCartStore.scanBarcode(code);
    if (!mounted) return;
    if (_barcodeFocusNode.hasFocus || _barcodeCtrl.text.trim() == code) {
      _barcodeCtrl.clear();
    }
    if (found == null) {
      setState(() => _barcodeError = 'No item found for barcode "$code".');
      _showSnack('No item found for barcode "$code".');
      return;
    }
    setState(() => _barcodeError = null);
    _showSnack(
      'Added ${found.product.name} (${found.uom.uomCode} x${found.uom.multiplierToBase}).',
    );
  }

  Future<void> _lockRegister(PosTerminal terminal) async {
    final ws = widget.workspace;
    final pins = await ws.db.serialKitDao.getOrgMemberPins(ws.org.id);
    if (!mounted) return;
    final currentUser = ws.resolvedCurrentUserId;
    final hasAnyAllowedPin = pins.any(
      (p) =>
          p.userId == currentUser ||
          AuthorizerApproval.managerRoles.contains(p.role),
    );
    if (!hasAnyAllowedPin) {
      _showSnack('Set a floor PIN in Settings before locking the register.');
      return;
    }
    await ws.db.serialKitDao.insertLocalAuditLog(
      AuditLogEntry(
        id: _uuid.v7(),
        orgId: ws.org.id,
        actorUserId: currentUser,
        action: 'register_locked',
        entityType: 'pos_terminal',
        entityId: terminal.code,
        summary: 'Locked ${terminal.code} register',
        occurredAt: DateTime.now().toUtc(),
      ),
    );
    if (!mounted) return;
    setState(() => _isLocked = true);
  }

  Future<void> _editCartLinePrice(int index) async {
    final ws = widget.workspace;
    final lines = ws.posCartStore.cartLines.value;
    if (index < 0 || index >= lines.length) return;
    final line = lines[index];
    final sym = ws.settingsStore.currencySymbol.value;
    final enteredMinor = await showDialog<int?>(
      context: context,
      builder: (_) => _ManualPriceDialog(
        productName: line.product.name,
        currencySymbol: sym,
        initialMinor: line.unitPriceMinor,
        hasOverride: line.hasManualPriceOverride,
      ),
    );
    if (enteredMinor == null || !mounted) return;
    if (enteredMinor == -1) {
      ws.posCartStore.setLineManualPrice(index, null);
      return;
    }

    String? authorizerId;
    if (ws.org.role == 'cashier') {
      final approval = await PinOverrideDialog.requestManagerOverride(
        context: context,
        workspace: ws,
        entityType: 'pos_cart',
        entityId: line.product.id,
        reason:
            'Override ${line.product.name} price to ${GxFormatters.formatMinor(enteredMinor, symbol: sym)}',
      );
      if (approval == null || !mounted) return;
      authorizerId = approval.userId;
    }
    ws.posCartStore.setLineManualPrice(
      index,
      enteredMinor,
      authorizerUserId: authorizerId,
    );
  }

  // Gene - Dec, 30, 2026: activeShift is now watched by PosCartStore for clean disposal across restarts
  @override
  void dispose() {
    _scanSub?.cancel();
    _barcodeCtrl.dispose();
    _barcodeFocusNode.dispose();
    _searchCtrl.dispose();
    _searchFocusNode.dispose();
    _promoCtrl.dispose();
    _loyaltyCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openCustomerPicker() async {
    final ws = widget.workspace;
    final sym = ws.settingsStore.currencySymbol.value;
    var query = '';
    final picked = await showDialog<Customer?>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final all = ws.crmStore.customers.value;
          final q = query.trim().toLowerCase();
          final filtered = q.isEmpty
              ? all
              : all
                    .where(
                      (c) =>
                          c.name.toLowerCase().contains(q) ||
                          c.code.toLowerCase().contains(q) ||
                          c.phone.toLowerCase().contains(q),
                    )
                    .toList();
          return AlertDialog(
            title: const Text('Select Customer'),
            content: SizedBox(
              width: 440,
              height: 400,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Search name, code, or phone',
                      prefixIcon: Icon(Icons.search, size: 18),
                    ),
                    onChanged: (v) => setDialogState(() => query = v),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.person_off_outlined),
                          title: const Text('Walk-in Customer (None)'),
                          onTap: () => Navigator.of(context).pop(null),
                        ),
                        for (final c in filtered)
                          ListTile(
                            title: Text('${c.name} (${c.tier.label})'),
                            subtitle: Text(
                              '${c.code} · Credit ${GxFormatters.formatMinor(c.availableCreditMinor, symbol: sym)} · ${c.loyaltyPoints} pts',
                            ),
                            onTap: () => Navigator.of(context).pop(c),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.of(context)
                        .pop(ws.posCartStore.selectedCustomer.value),
                child: const Text('Cancel'),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted) return;
    ws.posCartStore.selectCustomer(picked);
  }

  Future<void> _handleBarcodeScan() async {
    final code = _barcodeCtrl.text.trim();
    if (code.isEmpty) {
      setState(() => _barcodeError = 'Enter or scan a barcode.');
      _barcodeFocusNode.requestFocus();
      return;
    }
    final found = await widget.workspace.posCartStore.scanBarcode(code);
    if (!mounted) return;
    if (found == null) {
      setState(() => _barcodeError = 'No item found for barcode "$code".');
      _barcodeFocusNode.requestFocus();
      return;
    }
    setState(() => _barcodeError = null);
    _barcodeCtrl.clear();
    _barcodeFocusNode.requestFocus();
    _showSnack(
      'Added ${found.product.name} (${found.uom.uomCode} x${found.uom.multiplierToBase}).',
    );
  }

  // Gene - Dec, 30, 2026: prompt for missing serials on any serialized cart line before checkout
  Future<bool> _ensureCartSerialsReady(PosTerminal terminal) async {
    final ws = widget.workspace;
    final lines = ws.posCartStore.cartLines.value;
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (!line.product.trackSerials || line.serialNos.length == line.qtyBase) {
        continue;
      }
      final avail = await ws.db.serialKitDao.getSerialsForProductAtNode(
        ws.org.id,
        line.product.id,
        terminal.stockNodeId,
      );
      if (!mounted) return false;
      final picked = await SerialPickerDialog.show(
        context: context,
        product: line.product,
        requiredCount: line.qtyBase,
        entryMode: false,
        initialSelected: line.serialNos,
        availableSerials: avail,
        titlePrefix: 'POS Checkout Serials',
      );
      if (picked == null || picked.length != line.qtyBase) {
        _showSnack(
          'Select ${line.qtyBase} serial number(s) for ${line.product.name}.',
        );
        return false;
      }
      ws.posCartStore.setLineSerials(i, picked);
    }
    return true;
  }

  Future<void> _completeSale(
    PosTerminal terminal, {
    List<PosSalePayment> payments = const [],
    String? customerName,
    String? notes,
    String? authorizerUserId,
  }) async {
    final ws = widget.workspace;
    if (!await _ensureCartSerialsReady(terminal)) return;
    if (!mounted) return;

    var resolvedAuthorizer =
        authorizerUserId ?? ws.posCartStore.overrideAuthorizerUserId.value;
    if (ws.org.role == 'cashier' && resolvedAuthorizer == null) {
      final cart = ws.posCartStore;
      final totals = cart.orderTotals.value;
      final maxBps = ws.orgSettingsStore.settings.value.maxCashierDiscountBps;
      final manualDisc =
          (totals.totalDiscountMinor -
                  cart.promoDiscountMinor.value -
                  cart.loyaltyDiscountMinor.value)
              .clamp(0, totals.subtotalMinor);
      final allowedMinor = ((totals.subtotalMinor * maxBps) + 5000) ~/ 10000;
      final exceedsCap =
          cart.cartDiscountBps.value > maxBps ||
          (manualDisc > 0 && manualDisc > allowedMinor);
      final needsPriceOverride = cart.hasManualPriceOverride;
      if (exceedsCap || needsPriceOverride) {
        final approval = await PinOverrideDialog.requestManagerOverride(
          context: context,
          workspace: ws,
          entityType: 'pos_sale',
          reason: exceedsCap
              ? 'Discount exceeds cashier limit (${(maxBps / 100).toStringAsFixed(2)}%).'
              : 'Manual unit price override requires manager approval.',
        );
        if (approval == null || !mounted) return;
        resolvedAuthorizer = approval.userId;
      }
    }

    try {
      // Gene - Dec, 25, 2026: pass active shift, split payments, customer name, and note into checkout
      final activeShift = ws.posCartStore.activeShift.value;
      final sale = await ws.posCartStore.checkout(
        deviceId: ws.deviceId,
        shiftId: activeShift?.isOpen == true ? activeShift!.id : null,
        payments: payments,
        customerNameOverride: customerName,
        notesOverride: notes,
        authorizerUserId: resolvedAuthorizer,
      );
      // final sale = await ws.posCartStore.checkout(deviceId: ws.deviceId);
      if (!mounted) return;
      final printer = ws.settingsStore.printerProfile.value;
      final hasCash =
          sale.payments.isEmpty ||
          sale.payments.any((p) => p.method == PosPaymentMethod.cash);
      if (printer.mode != PrinterTransportMode.spooler &&
          printer.kickDrawerOnCash &&
          hasCash) {
        unawaited(
          ThermalPrinterTransport.sendBytes(
            profile: printer,
            bytes: EscPosEncoder.cashDrawerKickBytes(),
          ).catchError((_) {}),
        );
      }
      final offline = ws.settingsStore.offlineModeEnabled.value;
      await _showReceiptDialog(sale, terminal, queuedOffline: offline);
    } on OfflineModeDisabledException catch (e) {
      _showSnack(e.message);
    } on RemoteWriteRejectedException catch (e) {
      _showSnack('Sale rejected: ${GxFormatters.friendlyError(e)}');
    } catch (e) {
      _showSnack('Checkout failed: ${GxFormatters.friendlyError(e)}');
    }
  }

  // Gene - Dec, 25, 2026: split tender and discount dialog flow (F4)
  Future<void> _openTenderDialog(PosTerminal terminal) async {
    final ws = widget.workspace;
    if (ws.posCartStore.cartLines.value.isEmpty ||
        ws.posCartStore.isSubmitting.value) {
      return;
    }
    if (!await _ensureCartSerialsReady(terminal) || !mounted) return;
    final result = await TenderCheckoutDialog.show(context, ws);
    if (result == null || !mounted) return;
    await _completeSale(
      terminal,
      payments: result.payments,
      customerName: result.customerName,
      notes: result.notes,
      authorizerUserId: result.authorizerUserId,
    );
  }

  // Gene - Dec, 25, 2026: quick-park current cart via F8 or cart header button
  Future<void> _quickHoldCart() async {
    final ws = widget.workspace;
    if (ws.posCartStore.cartLines.value.isEmpty) {
      _showSnack('Add items to the cart before holding.');
      return;
    }
    try {
      final held = await ws.posCartStore.holdCurrentCart();
      _showSnack('Parked "${held.label}". Press F9 or Held to recall.');
    } catch (e) {
      _showSnack('Hold cart failed: ${GxFormatters.friendlyError(e)}');
    }
  }

  // Gene - Dec, 25, 2026: open shift cash drawer modal and remember active open shift
  Future<void> _openShiftDialog(
    PosTerminal terminal,
    List<PosSale> terminalSales,
  ) async {
    final openShift = await ShiftManagementDialog.show(
      context: context,
      workspace: widget.workspace,
      terminal: terminal,
      terminalSales: terminalSales,
    );
    if (!mounted) return;
    widget.workspace.posCartStore.activeShift.value = openShift;
  }

  Future<void> _showReceiptDialog(
    PosSale sale,
    PosTerminal terminal, {
    required bool queuedOffline,
  }) async {
    // Gene - Dec, 25, 2026: show commercial receipt dialog with tax/tender breakdown, thermal 80mm preview, and PDF print
    await showCommercialReceiptDialog(
      context: context,
      workspace: widget.workspace,
      sale: sale,
      terminal: terminal,
      queuedOffline: queuedOffline,
    );
    // final ws = widget.workspace;
    // final currency = ws.settingsStore.currencySymbol.value;
    // final productById = {
    //   for (final p in ws.catalogStore.products.value) p.id: p,
    // };
    // await showDialog<void>(...);
  }

  Future<void> _openQuickReplenishDialog(
    PosTerminal terminal,
    List<Product> products,
    Map<String, List<ProductUom>> uomsByProduct,
  ) async {
    if (products.isEmpty) return;
    var prodId = products.first.id;
    String? uomId;
    var qtyText = '10';
    String? qtyError;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final uoms = uomsByProduct[prodId] ?? const <ProductUom>[];
          final activeUom =
              uoms.firstWhereOrNull((u) => u.id == uomId) ?? uoms.firstOrNull;
          uomId = activeUom?.id;
          return AlertDialog(
            title: Text('Replenish ${terminal.code}'),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: prodId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Product'),
                    items: [
                      for (final p in products)
                        DropdownMenuItem(
                          value: p.id,
                          child: Text(
                            '${p.name} (${p.sku})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setDialogState(() {
                          prodId = v;
                          uomId = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  if (uoms.isNotEmpty) ...[
                    DropdownButtonFormField<String>(
                      key: ValueKey('rep-uom-$prodId'),
                      initialValue: activeUom?.id,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Unit / Pack',
                      ),
                      items: [
                        for (final u in uoms)
                          DropdownMenuItem(
                            value: u.id,
                            child: Text(
                              '${u.name} (x${u.multiplierToBase})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) => setDialogState(() => uomId = v),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    initialValue: qtyText,
                    keyboardType: TextInputType.number,
                    // Gene - Dec, 25, 2026: restrict replenish qty to positive digits within safe bounds
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (v) {
                      qtyText = v;
                      if (qtyError != null) {
                        setDialogState(() => qtyError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Quantity',
                      errorText: qtyError,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final qty = int.tryParse(qtyText.trim()) ?? 0;
                  if (qty <= 0 || qty > InventoryRepository.maxInputQty) {
                    setDialogState(
                      () => qtyError =
                          'Enter a whole number between 1 and ${InventoryRepository.maxInputQty}.',
                    );
                    return;
                  }
                  Navigator.of(context).pop(true);
                },
                child: const Text('Move Stock'),
              ),
            ],
          );
        },
      ),
    );
    if (confirmed != true) return;
    final qty = int.tryParse(qtyText.trim()) ?? 0;
    if (qty <= 0) {
      _showSnack('Enter a positive quantity.');
      return;
    }
    try {
      await widget.workspace.inventoryRepository.directTransfer(
        orgId: widget.workspace.org.id,
        fromNodeId: terminal.locationNodeId,
        toNodeId: terminal.stockNodeId,
        deviceId: widget.workspace.deviceId,
        lines: [
          MovementLineInput(productId: prodId, uomId: uomId, inputQty: qty),
        ],
      );
      _showSnack('Moved stock to ${terminal.code}.');
    } catch (e) {
      _showSnack('Replenish failed: ${GxFormatters.friendlyError(e)}');
    }
  }

  Future<void> _loadCloudSales(String? terminalId) async {
    // Gene - Dec, 30, 2026: skip remote sales RPC while offline so local Drift receipts show cleanly
    final offlineMode = widget.workspace.settingsStore.offlineModeEnabled.value;
    final online =
        await (widget.workspace.connectivity?.isOnline() ?? Future.value(true));
    if (offlineMode || !online) return;
    setState(() => _loadingCloudSales = true);
    try {
      final sales = await widget.workspace.adminService.listPosSales(
        orgId: widget.workspace.org.id,
        terminalId: terminalId,
        limit: 50,
      );
      if (!mounted) return;
      setState(() => _cloudSales = sales);
    } catch (e) {
      _showSnack('Failed to load sales: ${GxFormatters.friendlyError(e)}');
    } finally {
      if (mounted) setState(() => _loadingCloudSales = false);
    }
  }

  Future<void> _openReturnDialog(
    PosSale sale,
    PosTerminal terminal,
    Map<String, Product> productById,
  ) async {
    // Gene - Dec, 30, 2026: open unified Return & Void dialog with refund method and cumulative returnedBase support
    final activeShiftId =
        widget.workspace.posCartStore.activeShift.value?.isOpen == true
        ? widget.workspace.posCartStore.activeShift.value!.id
        : null;
    final changed = await PosReturnAndVoidDialog.show(
      context: context,
      workspace: widget.workspace,
      sale: sale,
      terminal: terminal,
      productById: productById,
      activeShiftId: activeShiftId,
    );
    if (changed == true && mounted) {
      _showSnack('Updated receipt ${sale.receiptNo}.');
      if (_mode == 1) await _loadCloudSales(terminal.id);
    }
    // final qtyText = <int, String>{
    //   for (var i = 0; i < sale.lines.length; i++)
    //     i: '${sale.lines[i].inputQty}',
    // };
    // ...
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColors = GenexyncStatusColors.of(context);
    final ws = widget.workspace;

    return SignalBuilder(
      builder: (context) {
        // Gene - Dec, 23, 2026: show only terminals allowed for the signed-in role/scope
        final terminals = ws.posCartStore.accessibleTerminals.value;
        final nodes = ws.nodeTreeStore.physicalNodes.value;
        final nodeById = {for (final n in nodes) n.id: n};
        final terminal = ws.posCartStore.boundTerminal.value;
        final products = ws.catalogStore.products.value;
        final productById = {for (final p in products) p.id: p};
        final uomsByProduct = ws.catalogStore.uomsByProductId.value;
        final allBalances = ws.inventoryStore.allBalances.value;
        final cartLines = ws.posCartStore.cartLines.value;
        // Gene - Dec, 25, 2026: read held carts and tax/discount totals for commercial POS UI
        final heldCarts = ws.posCartStore.heldCarts.value;
        final orderTotals = ws.posCartStore.orderTotals.value;
        // Gene - Dec, 30, 2026: read selected customer, applied promo, and redeemed loyalty points
        final selectedCustomer = ws.posCartStore.selectedCustomer.value;
        final appliedPromo = ws.posCartStore.appliedPromotion.value;
        final promoDisc = ws.posCartStore.promoDiscountMinor.value;
        final loyaltyPts = ws.posCartStore.redeemedLoyaltyPoints.value;
        final currency = ws.settingsStore.currencySymbol.value;

        final stockByProduct = <String, int>{};
        if (terminal != null) {
          for (final b in allBalances) {
            if (b.nodeId == terminal.stockNodeId) {
              stockByProduct[b.productId] = b.effectiveOnHandBase;
            }
          }
        }

        final q = _searchQuery.trim().toLowerCase();
        final visibleProducts = q.isEmpty
            ? products
            : products
                  .where(
                    (p) =>
                        p.name.toLowerCase().contains(q) ||
                        p.sku.toLowerCase().contains(q),
                  )
                  .toList();

        if (terminal == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: NeumorphicSurface(
                padding: const EdgeInsets.all(20),
                child: const Text(
                  'No POS terminals configured yet. Add one in Catalog & Setup.',
                ),
              ),
            ),
          );
        }

        final stockNodeName =
            nodeById[terminal.stockNodeId]?.name ?? terminal.stockNodeId;

        // Gene - Dec, 25, 2026: merge local and cloud terminal sales early so both Shift and Receipts tabs share them
        final localForTerminal = ws.posCartStore.recentSales.value.where(
          (s) => s.posTerminalId == terminal.id,
        );
        final mergedSales =
            <String, PosSale>{
              for (final s in localForTerminal) s.id: s,
              for (final s in _cloudSales) s.id: s,
            }.values.toList()..sort((a, b) {
              final cmp = b.soldAt.compareTo(a.soldAt);
              return cmp != 0 ? cmp : b.id.compareTo(a.id);
            });

        final headerCard = NeumorphicSurface(
          padding: const EdgeInsets.all(14),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: DropdownButtonFormField<String>(
                      initialValue: terminal.id,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Active POS Terminal',
                      ),
                      items: [
                        for (final t in terminals)
                          DropdownMenuItem(
                            value: t.id,
                            child: Text(
                              '${t.code} · ${t.name}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) ws.posCartStore.selectTerminal(v);
                      },
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GenexyncStatusBadge(
                        label: terminal.usesSharedPool
                            ? 'Shared Pool'
                            : 'Dedicated Stock',
                        color: terminal.usesSharedPool
                            ? scheme.primary
                            : statusColors.warning,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Deducts: $stockNodeName',
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // Gene - Dec, 25, 2026: shift cash drawer & held carts controls in POS header
                  OutlinedButton.icon(
                    key: const ValueKey('pos-shift-button'),
                    onPressed: () => _openShiftDialog(terminal, mergedSales),
                    icon: Icon(
                      ws.posCartStore.activeShift.value?.isOpen == true
                          ? Icons.lock_open_rounded
                          : Icons.point_of_sale_outlined,
                      size: 16,
                    ),
                    label: Text(
                      ws.posCartStore.activeShift.value?.isOpen == true
                          ? 'Shift Open'
                          : 'Shift',
                    ),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('pos-held-button'),
                    onPressed: () => showHeldCartsDialog(context, ws),
                    icon: const Icon(Icons.pause_circle_outline, size: 16),
                    label: Text(
                      heldCarts.isEmpty ? 'Held' : 'Held (${heldCarts.length})',
                    ),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('pos-lock-register-btn'),
                    onPressed: () => _lockRegister(terminal),
                    icon: const Icon(Icons.lock_outline_rounded, size: 16),
                    label: const Text('Lock Register'),
                  ),
                  if (!terminal.usesSharedPool && ws.canManageInventory)
                    OutlinedButton.icon(
                      onPressed: () => _openQuickReplenishDialog(
                        terminal,
                        products,
                        uomsByProduct,
                      ),
                      icon: const Icon(Icons.move_down_rounded, size: 16),
                      label: const Text('Replenish'),
                    ),
                  // Gene - Dec, 23, 2026: hide selected checkmark so Register/Receipts fit 375px at 1.5x text scale
                  SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 0, label: Text('Register')),
                      ButtonSegment(value: 1, label: Text('Receipts')),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (sel) {
                      final next = sel.first;
                      setState(() => _mode = next);
                      if (next == 1) _loadCloudSales(terminal.id);
                    },
                  ),
                ],
              ),
            ],
          ),
        );

        final catalogPane = NeumorphicSurface(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('pos-barcode-field'),
                      controller: _barcodeCtrl,
                      focusNode: _barcodeFocusNode,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        labelText: 'Scan or Enter Barcode',
                        hintText: 'e.g. 480000100024',
                        errorText: _barcodeError,
                        prefixIcon: const Icon(
                          Icons.qr_code_scanner_outlined,
                          size: 18,
                        ),
                      ),
                      onChanged: (_) {
                        if (_barcodeError != null) {
                          setState(() => _barcodeError = null);
                        }
                      },
                      onSubmitted: (_) => _handleBarcodeScan(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    key: const ValueKey('pos-scan-button'),
                    onPressed: _handleBarcodeScan,
                    child: const Text('Scan'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchCtrl,
                focusNode: _searchFocusNode,
                decoration: const InputDecoration(
                  labelText: 'Search SKU or Product (F3)',
                  prefixIcon: Icon(Icons.search, size: 18),
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              ),
              const SizedBox(height: 12),
              for (final prod in visibleProducts)
                Builder(
                  builder: (context) {
                    final uoms = uomsByProduct[prod.id] ?? const <ProductUom>[];
                    final avail = stockByProduct[prod.id] ?? 0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: NeumorphicSurface(
                        recessed: true,
                        borderRadius: AppTheme.controlRadius,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      prod.name,
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    Text(
                                      '${prod.sku} · ${GxFormatters.formatMinor(prod.priceMinor, symbol: currency)}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    if (prod.trackSerials)
                                      GenexyncStatusBadge(
                                        label: 'Serials',
                                        color: scheme.primary,
                                      ),
                                    if (prod.kitMode != KitMode.none)
                                      GenexyncStatusBadge(
                                        label: prod.kitMode.label,
                                        color: statusColors.warning,
                                      ),
                                    GenexyncStatusBadge(
                                      label: '$avail ${prod.baseUom}',
                                      color: avail <= 0
                                          ? statusColors.critical
                                          : statusColors.synced,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                if (uoms.isEmpty)
                                  FilledButton.tonal(
                                    onPressed: () =>
                                        ws.posCartStore.addProduct(prod),
                                    child: Semantics(
                                      label:
                                          'Add ${prod.name} ${prod.baseUom} to cart',
                                      excludeSemantics: true,
                                      child: Text('+ ${prod.baseUom}'),
                                    ),
                                  )
                                else
                                  for (final u in uoms)
                                    OutlinedButton(
                                      onPressed: () => ws.posCartStore
                                          .addProduct(prod, uom: u),
                                      child: Semantics(
                                        label:
                                            'Add ${prod.name} ${u.name} (${GxFormatters.formatMinor(u.sellPriceMinor ?? prod.priceMinor * u.multiplierToBase, symbol: currency)}) to cart',
                                        excludeSemantics: true,
                                        child: Text(
                                          '+ ${u.uomCode} (${GxFormatters.formatMinor(u.sellPriceMinor ?? prod.priceMinor * u.multiplierToBase, symbol: currency)})',
                                        ),
                                      ),
                                    ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        );

        final cartPane = NeumorphicSurface(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Cart (${ws.posCartStore.totalItems.value})',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ),
                  if (cartLines.isNotEmpty) ...[
                    // Gene - Dec, 25, 2026: quick hold action in cart header
                    TextButton(
                      key: const ValueKey('pos-hold-cart'),
                      onPressed: _quickHoldCart,
                      child: const Text('Hold'),
                    ),
                    TextButton(
                      onPressed: ws.posCartStore.clearCart,
                      child: const Text('Clear'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              // Gene - Dec, 30, 2026: customer selector pill showing tier, store credit, and loyalty points
              InkWell(
                key: const ValueKey('pos-customer-selector'),
                borderRadius: BorderRadius.circular(AppTheme.controlRadius),
                onTap: _openCustomerPicker,
                child: NeumorphicSurface(
                  recessed: true,
                  borderRadius: AppTheme.controlRadius,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.person_outline, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: selectedCustomer == null
                            ? Text(
                                'Walk-in Customer · Tap to select',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        selectedCustomer.name,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      GenexyncStatusBadge(
                                        label: selectedCustomer.tier.label,
                                        color:
                                            selectedCustomer.tier ==
                                                CustomerTier.vip
                                            ? statusColors.warning
                                            : scheme.primary,
                                      ),
                                    ],
                                  ),
                                  Text(
                                    'Credit: ${GxFormatters.formatMinor(selectedCustomer.availableCreditMinor, symbol: currency)} · ${selectedCustomer.loyaltyPoints} pts',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                      if (selectedCustomer != null)
                        IconButton(
                          tooltip: 'Clear customer',
                          icon: const Icon(Icons.close_rounded, size: 16),
                          onPressed: () {
                            ws.posCartStore.selectCustomer(null);
                            _loyaltyCtrl.clear();
                          },
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (cartLines.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Scan a barcode or tap a product pack to start a sale.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                for (var i = 0; i < cartLines.length; i++)
                  Builder(
                    builder: (context) {
                      final line = cartLines[i];
                      final avail = stockByProduct[line.product.id] ?? 0;
                      final oversell = line.qtyBase > avail;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: NeumorphicSurface(
                          recessed: true,
                          borderRadius: AppTheme.controlRadius,
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      line.product.name,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                  Text(
                                    GxFormatters.formatMinor(
                                      line.lineTotalMinor,
                                      symbol: currency,
                                    ),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip:
                                        'Remove ${line.product.name} from cart',
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                    onPressed: () =>
                                        ws.posCartStore.removeLine(i),
                                  ),
                                ],
                              ),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  Text(
                                    '${line.uom?.name ?? line.product.baseUom} · ${line.qtyBase} base${line.hasManualPriceOverride ? ' · Override' : ''}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: line.hasManualPriceOverride
                                          ? statusColors.warning
                                          : scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        key: ValueKey('pos-edit-price-$i'),
                                        tooltip:
                                            'Override unit price for ${line.product.name}',
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 18,
                                        ),
                                        onPressed: () => _editCartLinePrice(i),
                                      ),
                                      IconButton(
                                        tooltip:
                                            'Decrease quantity of ${line.product.name}',
                                        icon: const Icon(
                                          Icons.remove_circle_outline,
                                          size: 20,
                                        ),
                                        onPressed: () => ws.posCartStore
                                            .setLineQty(i, line.inputQty - 1),
                                      ),
                                      Text(
                                        '${line.inputQty}',
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                      ),
                                      const SizedBox(width: 4),
                                      IconButton(
                                        tooltip:
                                            'Increase quantity of ${line.product.name}',
                                        icon: const Icon(
                                          Icons.add_circle_outline,
                                          size: 20,
                                        ),
                                        onPressed: () => ws.posCartStore
                                            .setLineQty(i, line.inputQty + 1),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              if (line.product.trackSerials) ...[
                                const SizedBox(height: 6),
                                OutlinedButton.icon(
                                  key: ValueKey(
                                    'pos-line-serials-${line.product.id}',
                                  ),
                                  onPressed: () async {
                                    final avail = await ws.db.serialKitDao
                                        .getSerialsForProductAtNode(
                                          ws.org.id,
                                          line.product.id,
                                          terminal.stockNodeId,
                                        );
                                    if (!context.mounted) return;
                                    final picked =
                                        await SerialPickerDialog.show(
                                          context: context,
                                          product: line.product,
                                          requiredCount: line.qtyBase,
                                          entryMode: false,
                                          initialSelected: line.serialNos,
                                          availableSerials: avail,
                                          titlePrefix: 'POS Serials',
                                        );
                                    if (picked != null) {
                                      ws.posCartStore.setLineSerials(i, picked);
                                    }
                                  },
                                  icon: Icon(
                                    Icons.qr_code_2,
                                    size: 16,
                                    color: line.serialNos.length == line.qtyBase
                                        ? statusColors.synced
                                        : statusColors.warning,
                                  ),
                                  label: Text(
                                    'Serials (${line.serialNos.length}/${line.qtyBase})',
                                  ),
                                ),
                              ],
                              if (oversell) ...[
                                const SizedBox(height: 4),
                                Semantics(
                                  container: true,
                                  liveRegion: true,
                                  child: GenexyncStatusBadge(
                                    label:
                                        'Oversell warning (avail: $avail) - logs discrepancy',
                                    color: statusColors.warning,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              const Divider(height: 20),
              // Gene - Dec, 30, 2026: promo code and loyalty point redemption controls inside cart
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('pos-promo-input'),
                      controller: _promoCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Promo Code',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    key: const ValueKey('pos-promo-apply'),
                    onPressed: () {
                      try {
                        ws.posCartStore.applyPromoCode(_promoCtrl.text);
                      } catch (e) {
                        _showSnack(GxFormatters.friendlyError(e));
                      }
                    },
                    child: const Text('Apply'),
                  ),
                ],
              ),
              if (appliedPromo != null) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    GenexyncStatusBadge(
                      label:
                          'Promo ${appliedPromo.code} (-${GxFormatters.formatMinor(promoDisc, symbol: currency)})',
                      color: statusColors.synced,
                    ),
                    TextButton(
                      onPressed: () {
                        ws.posCartStore.clearPromo();
                        _promoCtrl.clear();
                      },
                      child: const Text('Remove'),
                    ),
                  ],
                ),
              ],
              if (selectedCustomer != null &&
                  selectedCustomer.loyaltyPoints > 0) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('pos-loyalty-redeem-input'),
                        controller: _loyaltyCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText:
                              'Redeem Points (max ${selectedCustomer.loyaltyPoints})',
                          isDense: true,
                        ),
                        onChanged: (v) {
                          final pts = int.tryParse(v.trim()) ?? 0;
                          ws.posCartStore.setRedeemedLoyaltyPoints(pts);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () {
                        final maxPts = selectedCustomer.loyaltyPoints;
                        final nextPts = loyaltyPts > 0 ? 0 : maxPts;
                        ws.posCartStore.setRedeemedLoyaltyPoints(nextPts);
                        _loyaltyCtrl.text = nextPts > 0 ? '$nextPts' : '';
                      },
                      child: Text(loyaltyPts > 0 ? 'Clear Pts' : 'Redeem All'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              // Gene - Dec, 25, 2026: show subtotal, discount, tax, and live grand total
              if (orderTotals.subtotalMinor > 0) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Subtotal',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      GxFormatters.formatMinor(
                        orderTotals.subtotalMinor,
                        symbol: currency,
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                if (orderTotals.totalDiscountMinor > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Discount',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: statusColors.warning,
                          ),
                        ),
                        Text(
                          '-${GxFormatters.formatMinor(orderTotals.totalDiscountMinor, symbol: currency)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: statusColors.warning,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                if (orderTotals.taxMinor > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          orderTotals.taxInclusive ? 'Tax (incl.)' : 'Tax',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          GxFormatters.formatMinor(
                            orderTotals.taxMinor,
                            symbol: currency,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
              ],
              Semantics(
                container: true,
                liveRegion: true,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text('Total', style: theme.textTheme.titleMedium),
                    Text(
                      GxFormatters.formatMinor(
                        orderTotals.grandTotalMinor,
                        symbol: currency,
                      ),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const ValueKey('pos-complete-sale'),
                onPressed:
                    (cartLines.isEmpty || ws.posCartStore.isSubmitting.value)
                    ? null
                    : () => _completeSale(terminal),
                icon: const Icon(Icons.point_of_sale_rounded),
                label: Text(
                  ws.posCartStore.isSubmitting.value
                      ? 'Posting...'
                      : 'Complete Sale',
                ),
              ),
              const SizedBox(height: 8),
              // Gene - Dec, 25, 2026: split tender, discount, customer note checkout button (F4)
              FilledButton.tonalIcon(
                key: const ValueKey('pos-tender-pay'),
                onPressed:
                    (cartLines.isEmpty || ws.posCartStore.isSubmitting.value)
                    ? null
                    : () => _openTenderDialog(terminal),
                icon: const Icon(Icons.payments_outlined, size: 18),
                label: const Text('Tender / Split Pay (F4)'),
              ),
            ],
          ),
        );

        // Gene - Dec, 25, 2026: mergedSales is now computed above headerCard for Shift and Receipts reuse
        // final localForTerminal = ws.posCartStore.recentSales.value.where(
        //   (s) => s.posTerminalId == terminal.id,
        // );
        // final mergedSales = <String, PosSale>{
        //   for (final s in localForTerminal) s.id: s,
        //   for (final s in _cloudSales) s.id: s,
        // }.values.toList()..sort((a, b) => b.soldAt.compareTo(a.soldAt));

        final receiptsPane = NeumorphicSurface(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Recent Receipts & Returns',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _loadingCloudSales
                        ? null
                        : () => _loadCloudSales(terminal.id),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: Text(_loadingCloudSales ? 'Loading...' : 'Refresh'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (mergedSales.isEmpty)
                Text(
                  'No sales recorded yet.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                )
              else
                for (final sale in mergedSales)
                  Builder(
                    builder: (context) {
                      final isHighlighted = _highlightedSaleId == sale.id;
                      return Padding(
                        key: isHighlighted ? _highlightedSaleKey : null,
                        padding: const EdgeInsets.only(bottom: 10),
                        child: NeumorphicSurface(
                          key: ValueKey('pos-sale-${sale.id}'),
                          recessed: true,
                          borderRadius: AppTheme.controlRadius,
                          borderColor: isHighlighted ? scheme.primary : null,
                          padding: const EdgeInsets.all(12),
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sale.receiptNo,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                  Text(
                                    '${sale.lines.length} line(s) · ${GxFormatters.formatMinor(sale.totalMinor, symbol: currency)} · ${sale.soldAt.toLocal().toIso8601String().substring(0, 19).replaceFirst('T', ' ')}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              // Gene - Dec, 25, 2026: wrap status badge and Return button for narrow screens and large text
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  GenexyncStatusBadge(
                                    label: sale.status.wire,
                                    // Gene - Dec, 30, 2026: distinguish voided receipts with critical color and allow returns on partially_refunded
                                    color: switch (sale.status) {
                                      PosSaleStatus.completed =>
                                        statusColors.synced,
                                      PosSaleStatus.voided =>
                                        statusColors.critical,
                                      PosSaleStatus.partiallyRefunded ||
                                      PosSaleStatus.refunded =>
                                        statusColors.warning,
                                    },
                                  ),
                                  // Gene - Dec, 25, 2026: allow reprinting or inspecting any past receipt
                                  OutlinedButton.icon(
                                    onPressed: () => _showReceiptDialog(
                                      sale,
                                      terminals.firstWhereOrNull(
                                            (t) => t.id == sale.posTerminalId,
                                          ) ??
                                          terminal,
                                      queuedOffline: false,
                                    ),
                                    icon: const Icon(
                                      Icons.receipt_long_outlined,
                                      size: 16,
                                    ),
                                    label: const Text('Receipt'),
                                  ),
                                  if (sale.status == PosSaleStatus.completed ||
                                      sale.status ==
                                          PosSaleStatus.partiallyRefunded)
                                    OutlinedButton(
                                      onPressed: () => _openReturnDialog(
                                        sale,
                                        terminals.firstWhereOrNull(
                                              (t) => t.id == sale.posTerminalId,
                                            ) ??
                                            terminal,
                                        productById,
                                      ),
                                      child: Semantics(
                                        label:
                                            'Return items for ${sale.receiptNo}',
                                        excludeSemantics: true,
                                        child: const Text('Return'),
                                      ),
                                    ),
                                ],
                              ),
                              // Row(
                              //   mainAxisSize: MainAxisSize.min,
                              //   children: [
                              //     GenexyncStatusBadge(
                              //       label: sale.status.wire,
                              //       color: sale.status == PosSaleStatus.completed
                              //           ? statusColors.synced
                              //           : statusColors.warning,
                              //     ),
                              //     if (sale.status == PosSaleStatus.completed) ...[
                              //       const SizedBox(width: 8),
                              //       OutlinedButton(
                              //         onPressed: () => _openReturnDialog(
                              //           sale,
                              //           terminals.firstWhereOrNull(
                              //                 (t) => t.id == sale.posTerminalId,
                              //               ) ??
                              //               terminal,
                              //           productById,
                              //         ),
                              //         child: const Text('Return'),
                              //       ),
                              //     ],
                              //   ],
                              // ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
            ],
          ),
        );

        // Gene - Dec, 25, 2026: bind desktop cashier hotkeys (F2 barcode, F3 search, F4 tender, F8 hold, F9 recall, Esc clear)
        return Stack(
          children: [
            CallbackShortcuts(
              bindings: <ShortcutActivator, VoidCallback>{
                const SingleActivator(LogicalKeyboardKey.f2): () {
                  if (_isLocked) return;
                  if (_mode != 0) setState(() => _mode = 0);
                  _barcodeFocusNode.requestFocus();
                },
                const SingleActivator(LogicalKeyboardKey.f3): () {
                  if (_isLocked) return;
                  if (_mode != 0) setState(() => _mode = 0);
                  _searchFocusNode.requestFocus();
                },
                const SingleActivator(LogicalKeyboardKey.f4): () {
                  if (!_isLocked && _mode == 0) _openTenderDialog(terminal);
                },
                const SingleActivator(LogicalKeyboardKey.f8): () {
                  if (!_isLocked && _mode == 0) _quickHoldCart();
                },
                const SingleActivator(LogicalKeyboardKey.f9): () {
                  if (!_isLocked) showHeldCartsDialog(context, ws);
                },
                const SingleActivator(LogicalKeyboardKey.escape): () {
                  if (!_isLocked &&
                      _mode == 0 &&
                      ws.posCartStore.cartLines.value.isNotEmpty) {
                    ws.posCartStore.clearCart();
                    _showSnack('Cart cleared.');
                  }
                },
              },
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 860;
                  // Gene - Dec, 25, 2026: keep POS terminal/mode header visible on wide screens while panes scroll
                  if (isWide) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          headerCard,
                          const SizedBox(height: 16),
                          Expanded(
                            child: SingleChildScrollView(
                              // Gene - Dec, 25, 2026: reset scroll position when switching between Register and Receipts
                              key: ValueKey('pos-scroll-$_mode'),
                              padding: const EdgeInsets.only(bottom: 20),
                              child: _mode == 1
                                  ? receiptsPane
                                  : Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // Gene - Dec, 23, 2026: group catalog and cart panes for keyboard navigation
                                        Expanded(
                                          flex: 3,
                                          child: FocusTraversalGroup(
                                            child: catalogPane,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          flex: 2,
                                          child: FocusTraversalGroup(
                                            child: cartPane,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        headerCard,
                        const SizedBox(height: 16),
                        if (_mode == 1)
                          receiptsPane
                        else ...[
                          catalogPane,
                          const SizedBox(height: 16),
                          cartPane,
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
            if (_isLocked)
              RegisterLockOverlay(
                workspace: ws,
                terminalCode: terminal.code,
                onUnlocked: () {
                  if (mounted) setState(() => _isLocked = false);
                },
              ),
          ],
        );
        // return LayoutBuilder(
        //   builder: (context, constraints) {
        //     final isWide = constraints.maxWidth >= 860;
        //     return SingleChildScrollView(
        //       padding: const EdgeInsets.all(20),
        //       child: Column(
        //         crossAxisAlignment: CrossAxisAlignment.stretch,
        //         children: [
        //           headerCard,
        //           const SizedBox(height: 16),
        //           if (_mode == 1)
        //             receiptsPane
        //           else if (isWide)
        //             Row(...)
        //           else ...[
        //             catalogPane,
        //             const SizedBox(height: 16),
        //             cartPane,
        //           ],
        //         ],
        //       ),
        //     );
        //   },
        // );
      },
    );
  }
}

// Gene - Dec, 30, 2026: stateful price dialog so TextEditingController disposes with its own route
class _ManualPriceDialog extends StatefulWidget {
  const _ManualPriceDialog({
    required this.productName,
    required this.currencySymbol,
    required this.initialMinor,
    required this.hasOverride,
  });

  final String productName;
  final String currencySymbol;
  final int initialMinor;
  final bool hasOverride;

  @override
  State<_ManualPriceDialog> createState() => _ManualPriceDialogState();
}

class _ManualPriceDialogState extends State<_ManualPriceDialog> {
  late final TextEditingController _ctrl;
  String? _err;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: (widget.initialMinor / 100).toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Override Unit Price · ${widget.productName}'),
      content: TextFormField(
        key: const ValueKey('pos-manual-price-input'),
        controller: _ctrl,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: 'Unit Sell Price (${widget.currencySymbol})',
          errorText: _err,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        ),
        if (widget.hasOverride)
          TextButton(
            onPressed: () => Navigator.of(context).pop(-1),
            child: const Text('Reset Catalog'),
          ),
        FilledButton(
          onPressed: () {
            final minor = GxFormatters.parseMinor(_ctrl.text);
            if (minor == null || minor < 0) {
              setState(() => _err = 'Enter a valid price >= 0.');
              return;
            }
            Navigator.of(context).pop(minor);
          },
          child: const Text('Apply Price'),
        ),
      ],
    );
  }
}
