import 'package:collection/collection.dart';
// Gene - Dec, 25, 2026: import services for digits-only quantity input formatting
import 'package:flutter/services.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

class PosTerminalScreen extends StatefulWidget {
  const PosTerminalScreen({super.key, required this.workspace});

  final ActiveWorkspace workspace;

  @override
  State<PosTerminalScreen> createState() => _PosTerminalScreenState();
}

class _PosTerminalScreenState extends State<PosTerminalScreen> {
  int _mode = 0; // 0 = Register, 1 = Receipts & Returns
  final _barcodeCtrl = TextEditingController();
  // Gene - Dec, 23, 2026: keep barcode field focused for scanner guns and show inline errors
  final _barcodeFocusNode = FocusNode();
  String? _barcodeError;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  List<PosSale> _cloudSales = const [];
  bool _loadingCloudSales = false;

  @override
  void dispose() {
    _barcodeCtrl.dispose();
    _barcodeFocusNode.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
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

  Future<void> _completeSale(PosTerminal terminal) async {
    final ws = widget.workspace;
    try {
      final sale = await ws.posCartStore.checkout(deviceId: ws.deviceId);
      if (!mounted) return;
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

  Future<void> _showReceiptDialog(
    PosSale sale,
    PosTerminal terminal, {
    required bool queuedOffline,
  }) async {
    final ws = widget.workspace;
    final currency = ws.settingsStore.currencySymbol.value;
    final productById = {
      for (final p in ws.catalogStore.products.value) p.id: p,
    };

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Receipt ${sale.receiptNo}'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${terminal.code} · ${terminal.usesSharedPool ? 'Shared Pool' : 'Dedicated Stock'}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  sale.soldAt
                      .toLocal()
                      .toIso8601String()
                      .substring(0, 19)
                      .replaceFirst('T', ' '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                GenexyncStatusBadge(
                  label: queuedOffline ? 'Queued Offline' : 'Synced',
                  color: queuedOffline
                      ? GenexyncStatusColors.of(context).warning
                      : GenexyncStatusColors.of(context).synced,
                ),
                const Divider(height: 20),
                for (final line in sale.lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${line.inputQty}x ${productById[line.productId]?.name ?? line.productId} (${line.qtyBase} base)',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        Text(
                          GxFormatters.formatMinor(
                            line.lineTotalMinor,
                            symbol: currency,
                          ),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ),
                  ),
                const Divider(height: 20),
                // Gene - Dec, 23, 2026: wrap receipt total row so scaled text doesn't overflow horizontally
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Total',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      GxFormatters.formatMinor(
                        sale.totalMinor,
                        symbol: currency,
                      ),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                // Row(
                //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                //   children: [
                //     Text(
                //       'Total',
                //       style: Theme.of(context).textTheme.titleMedium,
                //     ),
                //     Text(
                //       GxFormatters.formatMinor(
                //         sale.totalMinor,
                //         symbol: currency,
                //       ),
                //       style: Theme.of(context).textTheme.titleMedium?.copyWith(
                //         fontFeatures: const [FontFeature.tabularFigures()],
                //       ),
                //     ),
                //   ],
                // ),
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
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
    final qtyText = <int, String>{
      for (var i = 0; i < sale.lines.length; i++)
        i: '${sale.lines[i].inputQty}',
    };
    final damaged = <int, bool>{
      for (var i = 0; i < sale.lines.length; i++) i: false,
    };
    var markRefunded = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final valid = [
            for (var i = 0; i < sale.lines.length; i++)
              () {
                final q = int.tryParse(qtyText[i]!.trim());
                return q != null && q >= 0 && q <= sale.lines[i].inputQty;
              }(),
          ].every((v) => v);
          final anyPositive = [
            for (var i = 0; i < sale.lines.length; i++)
              (int.tryParse(qtyText[i]!.trim()) ?? 0) > 0,
          ].any((v) => v);

          return AlertDialog(
            title: Text('Return Items (${sale.receiptNo})'),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < sale.lines.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: NeumorphicSurface(
                          recessed: true,
                          borderRadius: AppTheme.controlRadius,
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${productById[sale.lines[i].productId]?.name ?? sale.lines[i].productId} (Sold: ${sale.lines[i].inputQty})',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                key: ValueKey('ret-qty-$i'),
                                initialValue: qtyText[i],
                                keyboardType: TextInputType.number,
                                // Gene - Dec, 25, 2026: restrict return qty input to digits
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                // Gene - Dec, 23, 2026: attach valid return range error directly to the field
                                decoration: InputDecoration(
                                  labelText: 'Return Qty',
                                  errorText: () {
                                    final q = int.tryParse(qtyText[i]!.trim());
                                    if (q == null ||
                                        q < 0 ||
                                        q > sale.lines[i].inputQty) {
                                      return 'Enter 0 to ${sale.lines[i].inputQty}';
                                    }
                                    return null;
                                  }(),
                                ),
                                onChanged: (v) =>
                                    setDialogState(() => qtyText[i] = v),
                              ),
                              SwitchListTile(
                                key: ValueKey('ret-dmg-$i'),
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Damaged (send to Quarantine)',
                                ),
                                value: damaged[i] ?? false,
                                onChanged: (v) =>
                                    setDialogState(() => damaged[i] = v),
                              ),
                            ],
                          ),
                        ),
                      ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Mark sale as Refunded'),
                      value: markRefunded,
                      onChanged: (v) =>
                          setDialogState(() => markRefunded = v ?? false),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: (valid && anyPositive)
                    ? () => Navigator.of(context).pop(true)
                    : null,
                child: const Text('Post Return'),
              ),
            ],
          );
        },
      ),
    );
    if (confirmed != true) return;

    final returnLines = <PosReturnLineInput>[];
    // Gene - Dec, 25, 2026: only mark local sale refunded when every sold unit is included in this return
    var allSoldReturned = sale.lines.isNotEmpty;
    for (var i = 0; i < sale.lines.length; i++) {
      final q = int.tryParse(qtyText[i]!.trim()) ?? 0;
      if (q < sale.lines[i].inputQty) {
        allSoldReturned = false;
      }
      if (q > 0) {
        returnLines.add(
          PosReturnLineInput(
            productId: sale.lines[i].productId,
            productUomId: sale.lines[i].productUomId,
            inputQty: q,
            isDamaged: damaged[i] ?? false,
          ),
        );
      }
    }
    if (returnLines.isEmpty) return;

    try {
      await widget.workspace.posCartStore.submitReturn(
        deviceId: widget.workspace.deviceId,
        terminal: terminal,
        originalSaleId: sale.id,
        markRefunded: markRefunded && allSoldReturned,
        lines: returnLines,
      );
      // await widget.workspace.posCartStore.submitReturn(
      //   deviceId: widget.workspace.deviceId,
      //   terminal: terminal,
      //   originalSaleId: sale.id,
      //   markRefunded: markRefunded,
      //   lines: returnLines,
      // );
      _showSnack('Return posted for ${sale.receiptNo}.');
      if (_mode == 1) await _loadCloudSales(terminal.id);
    } on OfflineModeDisabledException catch (e) {
      _showSnack(e.message);
    } on RemoteWriteRejectedException catch (e) {
      _showSnack('Return rejected: ${GxFormatters.friendlyError(e)}');
    } catch (e) {
      _showSnack('Return failed: ${GxFormatters.friendlyError(e)}');
    }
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
                decoration: const InputDecoration(
                  labelText: 'Search SKU or Product',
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
                                GenexyncStatusBadge(
                                  label: '$avail ${prod.baseUom}',
                                  color: avail <= 0
                                      ? statusColors.critical
                                      : statusColors.synced,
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
                  if (cartLines.isNotEmpty)
                    TextButton(
                      onPressed: ws.posCartStore.clearCart,
                      child: const Text('Clear'),
                    ),
                ],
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
                                    '${line.uom?.name ?? line.product.baseUom} · ${line.qtyBase} base',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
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
              // Gene - Dec, 25, 2026: announce live cart total updates to screen readers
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
                        ws.posCartStore.subtotalMinor.value,
                        symbol: currency,
                      ),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              // Row(
              //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
              //   children: [
              //     Text('Total', style: theme.textTheme.titleMedium),
              //     Text(
              //       GxFormatters.formatMinor(
              //         ws.posCartStore.subtotalMinor.value,
              //         symbol: currency,
              //       ),
              //       style: theme.textTheme.headlineSmall?.copyWith(
              //         fontFeatures: const [FontFeature.tabularFigures()],
              //       ),
              //     ),
              //   ],
              // ),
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
            ],
          ),
        );

        // Gene - Dec, 25, 2026: filter local sales to the active terminal and let server sales win on merge
        final localForTerminal = ws.posCartStore.recentSales.value.where(
          (s) => s.posTerminalId == terminal.id,
        );
        final mergedSales = <String, PosSale>{
          for (final s in localForTerminal) s.id: s,
          for (final s in _cloudSales) s.id: s,
        }.values.toList()..sort((a, b) => b.soldAt.compareTo(a.soldAt));
        // final mergedSales = <String, PosSale>{
        //   for (final s in _cloudSales) s.id: s,
        //   for (final s in ws.posCartStore.recentSales.value) s.id: s,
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
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: NeumorphicSurface(
                      recessed: true,
                      borderRadius: AppTheme.controlRadius,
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
                                color: sale.status == PosSaleStatus.completed
                                    ? statusColors.synced
                                    : statusColors.warning,
                              ),
                              if (sale.status == PosSaleStatus.completed)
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
                                    label: 'Return items for ${sale.receiptNo}',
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
                  ),
            ],
          ),
        );

        return LayoutBuilder(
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
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                                    child: FocusTraversalGroup(child: cartPane),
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
