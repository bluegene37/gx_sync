import 'dart:async';

import 'package:collection/collection.dart';
// Gene - Dec, 25, 2026: import services for digits-only quantity input formatting
import 'package:flutter/services.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
// Gene - Dec, 30, 2026: import serial picker dialog for serialized inbound receiving
import 'package:genexync/ui/features/catalog/widgets/serial_and_bom_dialogs.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/repositories/inventory_repository.dart';
// import 'package:gx_sync/core/state/workspace_session_store.dart';
// import 'package:gx_sync/ui/theme/app_theme.dart';
// import 'package:gx_sync/ui/widgets/formatters.dart';
// import 'package:gx_sync/ui/widgets/neumorphic_surface.dart';

class ReceiveAdjustScreen extends StatefulWidget {
  // Gene - Dec, 30, 2026: support parameterized tab (receive/adjust/lots) and productId deep-link hydration
  const ReceiveAdjustScreen({
    super.key,
    required this.workspace,
    this.initialTab,
    this.initialProductId,
  });

  final ActiveWorkspace workspace;
  final String? initialTab;
  final String? initialProductId;

  @override
  State<ReceiveAdjustScreen> createState() => _ReceiveAdjustScreenState();
}

class _ReceiveAdjustScreenState extends State<ReceiveAdjustScreen> {
  int _tab =
      0; // 0 = Inbound Receive, 1 = Stocktake / Adjustment, 2 = Lots & Expiry

  String? _targetNodeId;
  String? _selectedProductId;
  String? _selectedUomId;
  // Gene - Dec, 20, 2026: support staged multi-line inbound receiving and adjustment reason selector
  String _adjustmentReason = 'adjustment';
  final List<_StagedReceiveLine> _stagedLines = [];
  List<String> _currentSerials = [];

  final _barcodeCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _countedCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  // Gene - Dec, 23, 2026: track inline field errors for receive and stocktake forms
  String? _qtyError;
  String? _countedError;
  bool _submitting = false;
  // Gene - Dec, 30, 2026: subscribe to global HID wedge scanner for instant SKU/UOM selection
  StreamSubscription<String>? _scanSub;

  @override
  void initState() {
    super.initState();
    _scanSub = widget.workspace.hidScanner.onScan.listen(_onWedgeScan);
    _applyRouteParams(isInit: true);
  }

  @override
  void didUpdateWidget(covariant ReceiveAdjustScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab ||
        oldWidget.initialProductId != widget.initialProductId) {
      _applyRouteParams(isInit: false);
    }
  }

  void _applyRouteParams({required bool isInit}) {
    final tab = widget.initialTab?.trim().toLowerCase();
    final prodId = widget.initialProductId?.trim();
    var nextTab = _tab;
    if (tab == 'receive') {
      nextTab = 0;
    } else if (tab == 'adjust') {
      nextTab = 1;
    } else if (tab == 'lots') {
      nextTab = 2;
    }
    if (isInit) {
      _tab = nextTab;
      if (prodId != null && prodId.isNotEmpty) {
        _selectedProductId = prodId;
        _selectedUomId = null;
      }
    } else {
      setState(() {
        _tab = nextTab;
        if (prodId != null && prodId.isNotEmpty) {
          _selectedProductId = prodId;
          _selectedUomId = null;
          _currentSerials = [];
        }
      });
    }
  }

  bool get _isScreenActive {
    if (!mounted) return false;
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
    final found = await widget.workspace.catalogStore.resolveBarcode(code);
    if (!mounted) return;
    if (_barcodeCtrl.text.trim() == code) {
      _barcodeCtrl.clear();
    }
    if (found == null) {
      _showSnack('No SKU/UOM found for barcode "$code".');
      return;
    }
    setState(() {
      _selectedProductId = found.product.id;
      _selectedUomId = found.uom.id;
      _currentSerials = [];
    });
    _showSnack(
      'Matched ${found.product.name} (${found.uom.uomCode} x${found.uom.multiplierToBase})',
    );
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    _barcodeCtrl.dispose();
    _qtyCtrl.dispose();
    _countedCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookupBarcode() async {
    final code = _barcodeCtrl.text.trim();
    if (code.isEmpty) return;
    final found = await widget.workspace.catalogStore.resolveBarcode(code);
    if (!mounted) return;
    if (found == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No SKU/UOM found for barcode "$code".')),
      );
      return;
    }
    setState(() {
      _selectedProductId = found.product.id;
      _selectedUomId = found.uom.id;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Matched ${found.product.name} (${found.uom.uomCode} x${found.uom.multiplierToBase})',
        ),
      ),
    );
  }

  void _stageLine(Product product, ProductUom? uom) {
    final inputQty = int.tryParse(_qtyCtrl.text.trim());
    // Gene - Dec, 25, 2026: reject out-of-range receive quantities before staging
    if (inputQty == null ||
        inputQty <= 0 ||
        inputQty > InventoryRepository.maxInputQty) {
      setState(
        () => _qtyError =
            'Enter a whole number between 1 and ${InventoryRepository.maxInputQty}.',
      );
      return;
    }
    // if (inputQty == null || inputQty <= 0) {
    //   setState(() => _qtyError = 'Enter a whole number greater than 0.');
    //   return;
    // }
    final baseUnits = inputQty * (uom?.multiplierToBase ?? 1);
    if (product.trackSerials && _currentSerials.length != baseUnits) {
      setState(
        () => _qtyError =
            'Capture $baseUnits serial number(s) before staging ${product.sku}.',
      );
      return;
    }
    setState(() {
      _qtyError = null;
      _stagedLines.add(
        _StagedReceiveLine(
          product: product,
          uom: uom,
          inputQty: inputQty,
          serialNos: List<String>.of(_currentSerials),
        ),
      );
      _currentSerials = [];
      _qtyCtrl.text = '1';
    });
  }

  Future<void> _submitReceive(
    String nodeId,
    Product? selectedProduct,
    ProductUom? uom,
  ) async {
    final linesToSend = <MovementLineInput>[];
    var addedBase = 0;

    if (_stagedLines.isNotEmpty) {
      for (final line in _stagedLines) {
        linesToSend.add(
          MovementLineInput(
            productId: line.product.id,
            uomId: line.uom?.id,
            inputQty: line.inputQty,
            serialNos: line.serialNos,
          ),
        );
        addedBase += line.baseUnits;
      }
    } else {
      if (selectedProduct == null) {
        _showSnack('Select a product to receive.');
        return;
      }
      final inputQty = int.tryParse(_qtyCtrl.text.trim());
      if (inputQty == null ||
          inputQty <= 0 ||
          inputQty > InventoryRepository.maxInputQty) {
        setState(
          () => _qtyError =
              'Enter a whole number between 1 and ${InventoryRepository.maxInputQty}.',
        );
        return;
      }
      addedBase = inputQty * (uom?.multiplierToBase ?? 1);
      if (selectedProduct.trackSerials && _currentSerials.length != addedBase) {
        setState(
          () => _qtyError =
              'Capture $addedBase serial number(s) for ${selectedProduct.sku}.',
        );
        return;
      }
      linesToSend.add(
        MovementLineInput(
          productId: selectedProduct.id,
          uomId: uom?.id,
          inputQty: inputQty,
          serialNos: List<String>.of(_currentSerials),
        ),
      );
    }

    setState(() {
      _qtyError = null;
      _submitting = true;
    });
    try {
      await widget.workspace.inventoryRepository.receiveStock(
        orgId: widget.workspace.org.id,
        targetNodeId: nodeId,
        deviceId: widget.workspace.deviceId,
        lines: linesToSend,
      );
      final countLabel = linesToSend.length > 1
          ? ' (${linesToSend.length} lines)'
          : '';
      _showSnack('Received +$addedBase base units$countLabel cleanly.');
      setState(() {
        _stagedLines.clear();
        _currentSerials = [];
      });
      _qtyCtrl.text = '1';
    } on OfflineModeDisabledException catch (e) {
      _showSnack(e.message);
    } on RemoteWriteRejectedException catch (e) {
      _showSnack('Rejected by server: ${GxFormatters.friendlyError(e)}');
    } catch (e) {
      _showSnack('Receive failed: ${GxFormatters.friendlyError(e)}');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
  // Future<void> _submitReceive(
  //   String nodeId,
  //   String productId,
  //   ProductUom? uom,
  // ) async { ... }

  Future<void> _submitAdjustment(
    String nodeId,
    String productId,
    int currentEffective,
  ) async {
    final counted = int.tryParse(_countedCtrl.text.trim());
    if (counted == null ||
        counted < 0 ||
        counted > InventoryRepository.maxBaseQty) {
      setState(
        () => _countedError =
            'Enter a whole number between 0 and ${InventoryRepository.maxBaseQty}.',
      );
      return;
    }
    // if (counted == null || counted < 0) {
    //   setState(() => _countedError = 'Enter a whole number 0 or greater.');
    //   return;
    // }
    final delta = counted - currentEffective;
    if (delta == 0) {
      setState(() => _countedError = 'Matches current balance (0 variance).');
      return;
    }

    setState(() {
      _countedError = null;
      _submitting = true;
    });
    try {
      await widget.workspace.inventoryRepository.adjustStock(
        orgId: widget.workspace.org.id,
        targetNodeId: nodeId,
        productId: productId,
        deltaBase: delta,
        reason: _adjustmentReason,
        deviceId: widget.workspace.deviceId,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      );
      _showSnack(
        'Posted stocktake adjustment (${delta > 0 ? '+' : ''}$delta base units).',
      );
      _countedCtrl.clear();
      _noteCtrl.clear();
    } on OfflineModeDisabledException catch (e) {
      _showSnack(e.message);
    } on RemoteWriteRejectedException catch (e) {
      _showSnack('Rejected by server: ${GxFormatters.friendlyError(e)}');
    } catch (e) {
      _showSnack('Adjustment failed: ${GxFormatters.friendlyError(e)}');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Gene - Dec, 8, 2026: rename GxStatusColors to GenexyncStatusColors
    final statusColors = GenexyncStatusColors.of(context);
    // final statusColors = GxStatusColors.of(context);
    final ws = widget.workspace;

    return SignalBuilder(
      builder: (context) {
        // Gene - Dec, 25, 2026: limit receive and adjust target nodes to the member's allowed subtree
        final nodes = ws.accessiblePhysicalNodes;
        // final nodes = ws.nodeTreeStore.physicalNodes.value;
        final products = ws.catalogStore.products.value;
        final allBalances = ws.inventoryStore.allBalances.value;

        final nodeId = nodes.any((n) => n.id == _targetNodeId)
            ? _targetNodeId
            : (ws.nodeTreeStore.selectedNodeId.value ?? nodes.firstOrNull?.id);
        final productId = products.any((p) => p.id == _selectedProductId)
            ? _selectedProductId
            : products.firstOrNull?.id;
        final selectedProduct = products.firstWhereOrNull(
          (p) => p.id == productId,
        );

        final currentBal = (nodeId != null && productId != null)
            ? (allBalances
                      .firstWhereOrNull(
                        (b) => b.nodeId == nodeId && b.productId == productId,
                      )
                      ?.effectiveOnHandBase ??
                  0)
            : 0;

        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NeumorphicSurface(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                _tab == 0
                                    ? 'Inbound Receiving (Supplier -> Node)'
                                    : (_tab == 1
                                          ? 'Stocktake & Inventory Adjustment'
                                          : 'Lots & Expiry'),
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            SegmentedButton<int>(
                              showSelectedIcon: false,
                              segments: const [
                                ButtonSegment(
                                  value: 0,
                                  label: Text('Receive'),
                                  icon: Icon(Icons.download_outlined, size: 16),
                                ),
                                ButtonSegment(
                                  value: 1,
                                  label: Text('Adjust'),
                                  icon: Icon(
                                    Icons.fact_check_outlined,
                                    size: 16,
                                  ),
                                ),
                                ButtonSegment(
                                  value: 2,
                                  label: Text('Lots'),
                                  icon: Icon(
                                    Icons.event_available_outlined,
                                    size: 16,
                                  ),
                                ),
                              ],
                              selected: {_tab},
                              onSelectionChanged: (sel) =>
                                  setState(() => _tab = sel.first),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        if (nodes.isEmpty || products.isEmpty)
                          Text(
                            'Add at least one Stock Node and Product in Catalog & Setup first.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          )
                        else ...[
                          if (_tab == 0) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _barcodeCtrl,
                                    decoration: const InputDecoration(
                                      labelText:
                                          'Quick Barcode Lookup (optional)',
                                      hintText:
                                          'e.g. 480000100024 for Case of 24',
                                      prefixIcon: Icon(
                                        Icons.qr_code_scanner_outlined,
                                        size: 18,
                                      ),
                                    ),
                                    onSubmitted: (_) => _lookupBarcode(),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                FilledButton(
                                  onPressed: _lookupBarcode,
                                  child: const Text('Lookup'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                          ],
                          // Gene - Dec, 6, 2026: set isExpanded and ellipsis on dropdowns so long names never overflow on mobile
                          DropdownButtonFormField<String>(
                            initialValue: nodeId,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: _tab == 0
                                  ? 'Destination Stock Node'
                                  : 'Target Stock Node',
                            ),
                            items: [
                              for (final StockNode n in nodes)
                                DropdownMenuItem(
                                  value: n.id,
                                  child: Text(
                                    '${n.name} (${GxFormatters.nodeTypeLabel(n.nodeType)})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (v) => setState(() => _targetNodeId = v),
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            key: const ValueKey('recv-product-dropdown'),
                            initialValue: productId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Product / SKU',
                            ),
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
                            onChanged: (v) => setState(() {
                              _selectedProductId = v;
                              _selectedUomId = null;
                              _currentSerials = [];
                            }),
                          ),
                          const SizedBox(height: 14),
                          if (_tab == 0 && productId != null && nodeId != null)
                            Builder(
                              builder: (context) {
                                // Gene - Dec, 20, 2026: read cached UOMs from CatalogStore instead of inline StreamBuilder
                                final uoms =
                                    ws
                                        .catalogStore
                                        .uomsByProductId
                                        .value[productId] ??
                                    const <ProductUom>[];
                                final activeUom =
                                    uoms.firstWhereOrNull(
                                      (u) => u.id == _selectedUomId,
                                    ) ??
                                    uoms.firstWhereOrNull(
                                      (u) => u.isDefaultReceive,
                                    ) ??
                                    uoms.firstOrNull;
                                final qty =
                                    int.tryParse(_qtyCtrl.text.trim()) ?? 0;
                                final baseUnits =
                                    qty * (activeUom?.multiplierToBase ?? 1);
                                final stagedBaseTotal = _stagedLines.fold<int>(
                                  0,
                                  (sum, l) => sum + l.baseUnits,
                                );

                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (uoms.isNotEmpty) ...[
                                      DropdownButtonFormField<String>(
                                        initialValue: activeUom?.id,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                          labelText: 'Unit / Pack (UOM)',
                                        ),
                                        items: [
                                          for (final u in uoms)
                                            DropdownMenuItem(
                                              value: u.id,
                                              child: Text(
                                                '${u.name} (${u.uomCode} x${u.multiplierToBase})',
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                        ],
                                        onChanged: (v) =>
                                            setState(() => _selectedUomId = v),
                                      ),
                                      const SizedBox(height: 14),
                                    ],
                                    TextField(
                                      controller: _qtyCtrl,
                                      keyboardType: TextInputType.number,
                                      // Gene - Dec, 25, 2026: accept digits only for receive quantity
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                      decoration: InputDecoration(
                                        labelText:
                                            'Quantity (${activeUom?.uomCode ?? selectedProduct?.baseUom ?? 'pcs'})',
                                        errorText: _qtyError,
                                      ),
                                      onChanged: (_) => setState(() {
                                        _qtyError = null;
                                      }),
                                    ),
                                    if (selectedProduct?.trackSerials == true &&
                                        baseUnits > 0) ...[
                                      const SizedBox(height: 12),
                                      OutlinedButton.icon(
                                        key: const ValueKey('recv-serials-btn'),
                                        onPressed: () async {
                                          final picked =
                                              await SerialPickerDialog.show(
                                                context: context,
                                                product: selectedProduct!,
                                                requiredCount: baseUnits,
                                                entryMode: true,
                                                initialSelected:
                                                    _currentSerials,
                                                titlePrefix: 'Receive Serials',
                                              );
                                          if (picked != null && mounted) {
                                            setState(() {
                                              _currentSerials = picked;
                                              _qtyError = null;
                                            });
                                          }
                                        },
                                        icon: const Icon(
                                          Icons.qr_code_2,
                                          size: 18,
                                        ),
                                        label: Text(
                                          'Serials (${_currentSerials.length}/$baseUnits)',
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 12),
                                    OutlinedButton.icon(
                                      onPressed:
                                          (!ws.canManageInventory ||
                                              selectedProduct == null)
                                          ? null
                                          : () => _stageLine(
                                              selectedProduct,
                                              activeUom,
                                            ),
                                      icon: const Icon(
                                        Icons.playlist_add_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Add Line to Receipt'),
                                    ),
                                    if (_stagedLines.isNotEmpty) ...[
                                      const SizedBox(height: 12),
                                      NeumorphicSurface(
                                        recessed: true,
                                        borderRadius: AppTheme.controlRadius,
                                        padding: const EdgeInsets.all(12),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Staged Receipt Lines (${_stagedLines.length})',
                                              style: theme.textTheme.labelLarge,
                                            ),
                                            const SizedBox(height: 6),
                                            for (
                                              var i = 0;
                                              i < _stagedLines.length;
                                              i++
                                            )
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      '${_stagedLines[i].product.name} · ${_stagedLines[i].inputQty} ${_stagedLines[i].uom?.uomCode ?? _stagedLines[i].product.baseUom} (+${_stagedLines[i].baseUnits} ${_stagedLines[i].product.baseUom})',
                                                      style: theme
                                                          .textTheme
                                                          .bodySmall,
                                                    ),
                                                  ),
                                                  IconButton(
                                                    tooltip:
                                                        'Remove ${_stagedLines[i].product.name}',
                                                    icon: const Icon(
                                                      Icons.close_rounded,
                                                      size: 18,
                                                    ),
                                                    onPressed: () => setState(
                                                      () => _stagedLines
                                                          .removeAt(i),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 14),
                                    Semantics(
                                      container: true,
                                      liveRegion: true,
                                      child: NeumorphicSurface(
                                        recessed: true,
                                        borderRadius: AppTheme.controlRadius,
                                        padding: const EdgeInsets.all(12),
                                        child: Wrap(
                                          alignment: WrapAlignment.spaceBetween,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          spacing: 8,
                                          runSpacing: 4,
                                          children: [
                                            Text(
                                              _stagedLines.isNotEmpty
                                                  ? 'Staged Receipt Total'
                                                  : 'Ledger Posting Preview',
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                    color:
                                                        scheme.onSurfaceVariant,
                                                  ),
                                            ),
                                            Text(
                                              _stagedLines.isNotEmpty
                                                  ? '+$stagedBaseTotal base units (${_stagedLines.length} lines)'
                                                  : '+$baseUnits ${selectedProduct?.baseUom ?? 'pcs'} (current: $currentBal)',
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                    color: statusColors.synced,
                                                    fontFeatures: const [
                                                      FontFeature.tabularFigures(),
                                                    ],
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    FilledButton.icon(
                                      onPressed:
                                          (_submitting ||
                                              !ws.canManageInventory)
                                          ? null
                                          : () => _submitReceive(
                                              nodeId,
                                              selectedProduct,
                                              activeUom,
                                            ),
                                      icon: const Icon(Icons.check_rounded),
                                      label: Text(
                                        _submitting
                                            ? 'Posting...'
                                            : (_stagedLines.isNotEmpty
                                                  ? 'Post ${_stagedLines.length}-Line Receipt'
                                                  : 'Post Inbound Receipt'),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            )
                          else if (_tab == 1 &&
                              productId != null &&
                              nodeId != null) ...[
                            DropdownButtonFormField<String>(
                              initialValue: _adjustmentReason,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Adjustment Reason',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'adjustment',
                                  child: Text('Stocktake Adjustment'),
                                ),
                                DropdownMenuItem(
                                  value: 'opening_balance',
                                  child: Text('Opening Balance'),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _adjustmentReason = v);
                                }
                              },
                            ),
                            const SizedBox(height: 14),
                            NeumorphicSurface(
                              recessed: true,
                              borderRadius: AppTheme.controlRadius,
                              padding: const EdgeInsets.all(12),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  const Text('Current Effective On-Hand'),
                                  Text(
                                    '$currentBal ${selectedProduct?.baseUom ?? 'pcs'}',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: _countedCtrl,
                              keyboardType: TextInputType.number,
                              // Gene - Dec, 25, 2026: accept digits only for physical count input
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: InputDecoration(
                                labelText:
                                    'Physical Counted Qty (${selectedProduct?.baseUom ?? 'pcs'})',
                                hintText: 'Enter exact counted base units',
                                errorText: _countedError,
                              ),
                              onChanged: (_) => setState(() {
                                _countedError = null;
                              }),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _noteCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Reason / Stocktake Note',
                                hintText: 'Cycle count reconciliation',
                              ),
                            ),
                            const SizedBox(height: 12),
                            Builder(
                              builder: (context) {
                                final counted = int.tryParse(
                                  _countedCtrl.text.trim(),
                                );
                                final variance = counted == null
                                    ? null
                                    : counted - currentBal;
                                return Semantics(
                                  container: true,
                                  liveRegion: true,
                                  child: NeumorphicSurface(
                                    recessed: true,
                                    borderRadius: AppTheme.controlRadius,
                                    padding: const EdgeInsets.all(12),
                                    child: Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        const Text('Computed Variance Delta'),
                                        Text(
                                          variance == null
                                              ? '-'
                                              : '${variance > 0 ? '+' : ''}$variance ${selectedProduct?.baseUom ?? 'pcs'}',
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                                color:
                                                    variance == null ||
                                                        variance == 0
                                                    ? scheme.onSurfaceVariant
                                                    : (variance > 0
                                                          ? statusColors.synced
                                                          : statusColors
                                                                .critical),
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: (_submitting || !ws.canManageInventory)
                                  ? null
                                  : () => _submitAdjustment(
                                      nodeId,
                                      productId,
                                      currentBal,
                                    ),
                              icon: const Icon(Icons.fact_check_outlined),
                              label: Text(
                                _submitting
                                    ? 'Posting...'
                                    : 'Post Stocktake Adjustment',
                              ),
                            ),
                          ] else if (_tab == 2) ...[
                            Builder(
                              builder: (context) {
                                final lots =
                                    ws.warehouseOpsStore.inventoryLots.value;
                                final lotBalances =
                                    ws.warehouseOpsStore.lotBalances.value;
                                final nodeById = {
                                  for (final n
                                      in ws.nodeTreeStore.physicalNodes.value)
                                    n.id: n,
                                };
                                final prodById = {
                                  for (final p in products) p.id: p,
                                };
                                final filteredLots = _selectedProductId == null
                                    ? lots
                                    : lots
                                          .where(
                                            (l) =>
                                                l.productId ==
                                                _selectedProductId,
                                          )
                                          .toList();
                                final balByLot = <String, int>{};
                                for (final lb in lotBalances) {
                                  balByLot[lb.lotId] =
                                      (balByLot[lb.lotId] ?? 0) + lb.onHandBase;
                                }
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (_selectedProductId != null)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 10,
                                        ),
                                        child: Wrap(
                                          spacing: 8,
                                          children: [
                                            InputChip(
                                              label: Text(
                                                'Product: ${prodById[_selectedProductId]?.name ?? _selectedProductId}',
                                              ),
                                              onDeleted: () => setState(
                                                () => _selectedProductId = null,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    if (filteredLots.isEmpty)
                                      Text(
                                        'No tracked inventory lots recorded for this selection.',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      )
                                    else
                                      for (final lot in filteredLots)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 8,
                                          ),
                                          child: NeumorphicSurface(
                                            recessed: true,
                                            borderRadius:
                                                AppTheme.controlRadius,
                                            padding: const EdgeInsets.all(10),
                                            child: Wrap(
                                              alignment:
                                                  WrapAlignment.spaceBetween,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              spacing: 10,
                                              runSpacing: 6,
                                              children: [
                                                Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      '${lot.lotCode} · ${prodById[lot.productId]?.name ?? lot.productId}',
                                                      style: theme
                                                          .textTheme
                                                          .titleSmall,
                                                    ),
                                                    Text(
                                                      'On hand: ${balByLot[lot.id] ?? 0} ${prodById[lot.productId]?.baseUom ?? 'pcs'}'
                                                      '${lot.expiresAt != null ? ' · Exp: ${lot.expiresAt!.toLocal().toIso8601String().substring(0, 10)}' : ''}'
                                                      '${nodeById[nodeId]?.name != null ? ' · ${nodeById[nodeId]!.name}' : ''}',
                                                      style: theme
                                                          .textTheme
                                                          .bodySmall
                                                          ?.copyWith(
                                                            color: scheme
                                                                .onSurfaceVariant,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                                GenexyncStatusBadge(
                                                  label: lot.isQuarantined
                                                      ? 'Quarantined'
                                                      : 'Active Lot',
                                                  color: lot.isQuarantined
                                                      ? statusColors.critical
                                                      : statusColors.synced,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StagedReceiveLine {
  const _StagedReceiveLine({
    required this.product,
    required this.inputQty,
    this.uom,
    this.serialNos = const [],
  });

  final Product product;
  final ProductUom? uom;
  final int inputQty;
  final List<String> serialNos;

  int get baseUnits => inputQty * (uom?.multiplierToBase ?? 1);
}
