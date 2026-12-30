// Gene - Dec, 30, 2026: dialogs for serial capture/selection, BOM editor, kit assembly/disassembly, and serial warranty lookup
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/serial_kit_models.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';

class SerialPickerDialog {
  SerialPickerDialog._();

  /// Picks or enters [requiredCount] unique serial numbers for [product].
  /// When [entryMode] is true (Receiving / GRN / Kit Assemble), allows typing, pasting, or auto-generating serials.
  /// When [entryMode] is false, presents available serials from [availableSerials] for selection.
  static Future<List<String>?> show({
    required BuildContext context,
    required Product product,
    required int requiredCount,
    required bool entryMode,
    List<String> initialSelected = const [],
    List<InventorySerial> availableSerials = const [],
    String titlePrefix = 'Serial Numbers',
  }) {
    return showDialog<List<String>>(
      context: context,
      builder: (_) => _SerialPickerDialogBody(
        product: product,
        requiredCount: requiredCount,
        entryMode: entryMode,
        initialSelected: initialSelected,
        availableSerials: availableSerials,
        titlePrefix: titlePrefix,
      ),
    );
  }
}

class _SerialPickerDialogBody extends StatefulWidget {
  const _SerialPickerDialogBody({
    required this.product,
    required this.requiredCount,
    required this.entryMode,
    required this.initialSelected,
    required this.availableSerials,
    required this.titlePrefix,
  });

  final Product product;
  final int requiredCount;
  final bool entryMode;
  final List<String> initialSelected;
  final List<InventorySerial> availableSerials;
  final String titlePrefix;

  @override
  State<_SerialPickerDialogBody> createState() =>
      _SerialPickerDialogBodyState();
}

class _SerialPickerDialogBodyState extends State<_SerialPickerDialogBody> {
  late final List<String> _selected = <String>[...widget.initialSelected];
  final _inputCtrl = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  void _addSerial(String raw) {
    final parts = raw
        .split(RegExp(r'[\s,;]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return;
    for (final p in parts) {
      if (!widget.entryMode && widget.availableSerials.isNotEmpty) {
        final match = widget.availableSerials
            .where((s) => s.serialNo.toLowerCase() == p.toLowerCase())
            .firstOrNull;
        if (match == null) {
          setState(
            () => _errorText = 'Serial "$p" is not available at this node.',
          );
          return;
        }
        if (!_selected.contains(match.serialNo)) {
          _selected.add(match.serialNo);
        }
      } else {
        if (_selected.contains(p)) {
          setState(() => _errorText = 'Duplicate serial "$p".');
          return;
        }
        _selected.add(p);
      }
    }
    _errorText = null;
    _inputCtrl.clear();
    setState(() {});
  }

  void _autoGenerateRemaining() {
    final prefix = widget.product.sku
        .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
        .toUpperCase();
    final now = DateTime.now();
    final dateTag =
        '${now.year.toString().substring(2)}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    var seq = 1;
    while (_selected.length < widget.requiredCount) {
      final candidate =
          '$prefix-$dateTag-${seq.toString().padLeft(3, '0')}-${(now.millisecondsSinceEpoch % 1000).toString().padLeft(3, '0')}';
      if (!_selected.contains(candidate)) {
        _selected.add(candidate);
      }
      seq++;
    }
    setState(() => _errorText = null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text('${widget.titlePrefix} · ${widget.product.sku}'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 480),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Select or enter ${widget.requiredCount} unique serial number(s) (${_selected.length}/${widget.requiredCount} selected).',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('serial-input-field'),
                      controller: _inputCtrl,
                      decoration: InputDecoration(
                        labelText: widget.entryMode
                            ? 'Enter or paste serials'
                            : 'Scan or filter serial',
                        errorText: _errorText,
                      ),
                      onSubmitted: _addSerial,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    key: const ValueKey('serial-add-btn'),
                    onPressed: () => _addSerial(_inputCtrl.text),
                    child: const Text('Add'),
                  ),
                  if (widget.entryMode) ...[
                    const SizedBox(width: 6),
                    OutlinedButton(
                      key: const ValueKey('serial-autogen-btn'),
                      onPressed: _selected.length >= widget.requiredCount
                          ? null
                          : _autoGenerateRemaining,
                      child: const Text('Auto-Gen'),
                    ),
                  ],
                ],
              ),
              if (!widget.entryMode && widget.availableSerials.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Available Serials (${widget.availableSerials.length})',
                  style: theme.textTheme.labelMedium,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in widget.availableSerials)
                      FilterChip(
                        key: ValueKey('serial-chip-${s.serialNo}'),
                        label: Text(s.serialNo),
                        selected: _selected.contains(s.serialNo),
                        onSelected: (isSel) {
                          setState(() {
                            if (isSel) {
                              if (!_selected.contains(s.serialNo)) {
                                _selected.add(s.serialNo);
                              }
                            } else {
                              _selected.remove(s.serialNo);
                            }
                            _errorText = null;
                          });
                        },
                      ),
                  ],
                ),
              ],
              if (_selected.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Selected (${_selected.length})',
                  style: theme.textTheme.labelMedium,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final sn in _selected)
                      Chip(
                        key: ValueKey('serial-selected-$sn'),
                        label: Text(sn),
                        onDeleted: () => setState(() => _selected.remove(sn)),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('serial-confirm-btn'),
          onPressed: () {
            if (_selected.length != widget.requiredCount) {
              setState(() {
                _errorText =
                    'Expected ${widget.requiredCount} serial(s), got ${_selected.length}.';
              });
              return;
            }
            Navigator.of(context).pop(List<String>.of(_selected));
          },
          child: const Text('Confirm Serials'),
        ),
      ],
    );
  }
}

class ProductBomDialog {
  ProductBomDialog._();

  static Future<void> show({
    required BuildContext context,
    required ActiveWorkspace workspace,
    required Product parentProduct,
  }) async {
    final existing = await workspace.db.serialKitDao.getBomForParent(
      workspace.org.id,
      parentProduct.id,
    );
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _ProductBomDialogBody(
        workspace: workspace,
        parentProduct: parentProduct,
        existing: existing,
      ),
    );
  }
}

class _ProductBomDialogBody extends StatefulWidget {
  const _ProductBomDialogBody({
    required this.workspace,
    required this.parentProduct,
    required this.existing,
  });

  final ActiveWorkspace workspace;
  final Product parentProduct;
  final List<ProductBomComponent> existing;

  @override
  State<_ProductBomDialogBody> createState() => _ProductBomDialogBodyState();
}

class _ProductBomDialogBodyState extends State<_ProductBomDialogBody> {
  late final List<({String componentId, int qtyBase})> _components = [
    for (final b in widget.existing)
      (componentId: b.componentProductId, qtyBase: b.qtyBase),
  ];
  late final List<Product> _candidates = widget
      .workspace
      .catalogStore
      .products
      .value
      .where((p) => p.id != widget.parentProduct.id && p.isActive)
      .toList();
  late String? _pickedId = _candidates.firstOrNull?.id;
  final _qtyCtrl = TextEditingController(text: '1');
  bool _saving = false;
  String? _errorMsg;

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prodById = {
      for (final p in widget.workspace.catalogStore.allProducts.value) p.id: p,
    };
    return AlertDialog(
      title: Text(
        'BOM · ${widget.parentProduct.name} (${widget.parentProduct.kitMode.label})',
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<String>(
                      key: const ValueKey('bom-component-dropdown'),
                      initialValue: _pickedId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Component SKU',
                      ),
                      items: [
                        for (final p in _candidates)
                          DropdownMenuItem(
                            value: p.id,
                            child: Text(
                              '${p.sku} · ${p.name}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() => _pickedId = v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      key: const ValueKey('bom-qty-field'),
                      controller: _qtyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Qty'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    key: const ValueKey('bom-add-component-btn'),
                    onPressed: _pickedId == null
                        ? null
                        : () {
                            final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
                            if (qty <= 0) {
                              setState(
                                () => _errorMsg = 'Component qty must be > 0.',
                              );
                              return;
                            }
                            setState(() {
                              _errorMsg = null;
                              final idx = _components.indexWhere(
                                (c) => c.componentId == _pickedId,
                              );
                              if (idx >= 0) {
                                _components[idx] = (
                                  componentId: _pickedId!,
                                  qtyBase: _components[idx].qtyBase + qty,
                                );
                              } else {
                                _components.add((
                                  componentId: _pickedId!,
                                  qtyBase: qty,
                                ));
                              }
                              _qtyCtrl.text = '1';
                            });
                          },
                    child: const Text('Add'),
                  ),
                ],
              ),
              if (_errorMsg != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorMsg!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (_components.isEmpty)
                const Text('No BOM components configured yet.')
              else
                for (var i = 0; i < _components.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: NeumorphicSurface(
                      recessed: true,
                      borderRadius: AppTheme.controlRadius,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${_components[i].qtyBase}x ${prodById[_components[i].componentId]?.name ?? _components[i].componentId}',
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: () =>
                                setState(() => _components.removeAt(i)),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
      actions: [
        if (widget.parentProduct.kitMode == KitMode.assembled)
          OutlinedButton(
            key: const ValueKey('bom-assemble-btn'),
            onPressed: _saving
                ? null
                : () async {
                    Navigator.of(context).pop();
                    await KitAssemblyDialog.show(
                      context: context,
                      workspace: widget.workspace,
                      kitProduct: widget.parentProduct,
                    );
                  },
            child: const Text('Assemble / Disassemble'),
          ),
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('bom-save-btn'),
          onPressed: _saving
              ? null
              : () async {
                  setState(() {
                    _saving = true;
                    _errorMsg = null;
                  });
                  try {
                    await widget.workspace.runAdminAction(
                      (admin) => admin.upsertProductBom(
                        orgId: widget.workspace.org.id,
                        parentProductId: widget.parentProduct.id,
                        components: [
                          for (final c in _components)
                            BomComponentInput(
                              componentProductId: c.componentId,
                              qtyBase: c.qtyBase,
                            ),
                        ],
                      ),
                    );
                    if (context.mounted) Navigator.of(context).pop();
                  } catch (err) {
                    if (mounted) {
                      setState(() {
                        _saving = false;
                        _errorMsg = GxFormatters.friendlyError(err);
                      });
                    }
                  }
                },
          child: const Text('Save BOM'),
        ),
      ],
    );
  }
}

class KitAssemblyDialog {
  KitAssemblyDialog._();

  static Future<void> show({
    required BuildContext context,
    required ActiveWorkspace workspace,
    required Product kitProduct,
  }) async {
    final nodes = workspace.accessiblePhysicalNodes;
    if (nodes.isEmpty) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _KitAssemblyDialogBody(
        workspace: workspace,
        kitProduct: kitProduct,
        nodes: nodes,
      ),
    );
  }
}

class _KitAssemblyDialogBody extends StatefulWidget {
  const _KitAssemblyDialogBody({
    required this.workspace,
    required this.kitProduct,
    required this.nodes,
  });

  final ActiveWorkspace workspace;
  final Product kitProduct;
  final List<StockNode> nodes;

  @override
  State<_KitAssemblyDialogBody> createState() => _KitAssemblyDialogBodyState();
}

class _KitAssemblyDialogBodyState extends State<_KitAssemblyDialogBody> {
  late String _nodeId = _pickInitialNode();
  bool _disassemble = false;
  final _qtyCtrl = TextEditingController(text: '1');
  final _notesCtrl = TextEditingController();
  List<String> _serials = <String>[];
  String? _errorMsg;
  bool _submitting = false;

  String _pickInitialNode() {
    final candidate =
        widget.workspace.nodeTreeStore.activeStockNodeId.value ??
        widget.nodes.first.id;
    return widget.nodes.any((n) => n.id == candidate)
        ? candidate
        : widget.nodes.first.id;
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
    return AlertDialog(
      title: Text('Kit Build · ${widget.kitProduct.sku}'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('Assemble'),
                  icon: Icon(Icons.build_outlined, size: 16),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('Disassemble'),
                  icon: Icon(Icons.unarchive_outlined, size: 16),
                ),
              ],
              selected: {_disassemble},
              onSelectionChanged: (s) => setState(() {
                _disassemble = s.first;
                _serials = const [];
              }),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const ValueKey('kit-node-dropdown'),
              initialValue: _nodeId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Stock Node'),
              items: [
                for (final n in widget.nodes)
                  DropdownMenuItem(
                    value: n.id,
                    child: Text(n.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) {
                if (v != null) {
                  setState(() {
                    _nodeId = v;
                    _serials = const [];
                  });
                }
              },
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey('kit-qty-field'),
              controller: _qtyCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Quantity'),
              onChanged: (_) => setState(() {}),
            ),
            if (widget.kitProduct.trackSerials && qty > 0) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.qr_code_2, size: 16),
                label: Text('Serials (${_serials.length}/$qty)'),
                onPressed: () async {
                  final available = _disassemble
                      ? await widget.workspace.db.serialKitDao
                            .getSerialsForProductAtNode(
                              widget.workspace.org.id,
                              widget.kitProduct.id,
                              _nodeId,
                            )
                      : const <InventorySerial>[];
                  if (!context.mounted) return;
                  final picked = await SerialPickerDialog.show(
                    context: context,
                    product: widget.kitProduct,
                    requiredCount: qty,
                    entryMode: !_disassemble,
                    initialSelected: _serials,
                    availableSerials: available,
                  );
                  if (picked != null && mounted) {
                    setState(() => _serials = picked);
                  }
                },
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: _notesCtrl,
              decoration: const InputDecoration(labelText: 'Notes (optional)'),
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorMsg!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('kit-submit-btn'),
          onPressed: _submitting
              ? null
              : () async {
                  if (qty <= 0) {
                    setState(
                      () => _errorMsg = 'Enter a quantity greater than 0.',
                    );
                    return;
                  }
                  if (widget.kitProduct.trackSerials &&
                      _serials.length != qty) {
                    setState(() => _errorMsg = 'Select/enter $qty serial(s).');
                    return;
                  }
                  setState(() {
                    _submitting = true;
                    _errorMsg = null;
                  });
                  try {
                    if (_disassemble) {
                      await widget.workspace.inventoryRepository.disassembleKit(
                        orgId: widget.workspace.org.id,
                        nodeId: _nodeId,
                        kitProductId: widget.kitProduct.id,
                        qtyBase: qty,
                        deviceId: widget.workspace.deviceId,
                        serialNos: _serials,
                        notes: _notesCtrl.text,
                      );
                    } else {
                      await widget.workspace.inventoryRepository.assembleKit(
                        orgId: widget.workspace.org.id,
                        nodeId: _nodeId,
                        kitProductId: widget.kitProduct.id,
                        qtyBase: qty,
                        deviceId: widget.workspace.deviceId,
                        serialNos: _serials,
                        notes: _notesCtrl.text,
                      );
                    }
                    if (context.mounted) Navigator.of(context).pop();
                  } catch (err) {
                    if (mounted) {
                      setState(() {
                        _submitting = false;
                        _errorMsg = GxFormatters.friendlyError(err);
                      });
                    }
                  }
                },
          child: Text(_disassemble ? 'Disassemble' : 'Assemble'),
        ),
      ],
    );
  }
}

class SerialLookupDialog {
  SerialLookupDialog._();

  static Future<void> show({
    required BuildContext context,
    required ActiveWorkspace workspace,
  }) async {
    var queryText = '';
    SerialStatus? statusFilter;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;
          final statusColors = GenexyncStatusColors.of(context);
          final prodById = {
            for (final p in workspace.catalogStore.allProducts.value) p.id: p,
          };
          final nodeById = {
            for (final n in workspace.nodeTreeStore.nodes.value) n.id: n,
          };
          return AlertDialog(
            title: const Text('Serial & Warranty Lookup'),
            content: SizedBox(
              width: 680,
              height: 480,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('serial-lookup-search'),
                          decoration: const InputDecoration(
                            labelText: 'Search Serial Number or SKU',
                            prefixIcon: Icon(Icons.search, size: 18),
                          ),
                          onChanged: (v) => setDialogState(() => queryText = v),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 170,
                        child: DropdownButtonFormField<SerialStatus?>(
                          initialValue: statusFilter,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Status',
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('All Statuses'),
                            ),
                            for (final st in SerialStatus.values)
                              DropdownMenuItem(
                                value: st,
                                child: Text(st.label),
                              ),
                          ],
                          onChanged: (v) =>
                              setDialogState(() => statusFilter = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: StreamBuilder<List<InventorySerial>>(
                      stream: workspace.db.serialKitDao.watchSerials(
                        workspace.org.id,
                        status: statusFilter,
                      ),
                      builder: (context, snap) {
                        final q = queryText.trim().toLowerCase();
                        final all = snap.data ?? const <InventorySerial>[];
                        final filtered = q.isEmpty
                            ? all
                            : all.where((s) {
                                final prod = prodById[s.productId];
                                return s.serialNo.toLowerCase().contains(q) ||
                                    (prod?.sku.toLowerCase().contains(q) ??
                                        false) ||
                                    (prod?.name.toLowerCase().contains(q) ??
                                        false);
                              }).toList();
                        if (filtered.isEmpty) {
                          return const Center(
                            child: Text('No matching serial numbers found.'),
                          );
                        }
                        final now = DateTime.now().toUtc();
                        return ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            final ser = filtered[i];
                            final prod = prodById[ser.productId];
                            final nodeName = ser.nodeId == null
                                ? '-'
                                : (nodeById[ser.nodeId!]?.name ?? ser.nodeId!);
                            final warrantyText = ser.warrantyExpiresAt == null
                                ? 'No warranty'
                                : '${ser.isWarrantyActiveAt(now) ? 'Active' : 'Expired'} (${ser.warrantyExpiresAt!.toLocal().toIso8601String().substring(0, 10)})';
                            return NeumorphicSurface(
                              recessed: true,
                              borderRadius: AppTheme.controlRadius,
                              padding: const EdgeInsets.all(10),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${ser.serialNo} · ${prod?.sku ?? ser.productId}',
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      Text(
                                        '${prod?.name ?? ''} · Node: $nodeName · $warrantyText',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                  Wrap(
                                    spacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      GenexyncStatusBadge(
                                        label: ser.status.label,
                                        color: switch (ser.status) {
                                          SerialStatus.inStock =>
                                            statusColors.synced,
                                          SerialStatus.inTransit =>
                                            scheme.primary,
                                          SerialStatus.sold => scheme.secondary,
                                          SerialStatus.quarantined =>
                                            statusColors.warning,
                                          SerialStatus.scrapped =>
                                            statusColors.critical,
                                        },
                                      ),
                                      if (workspace.canManageInventory) ...[
                                        TextButton(
                                          onPressed: () async {
                                            await workspace.runAdminAction(
                                              (
                                                admin,
                                              ) => admin.updateInventorySerial(
                                                orgId: workspace.org.id,
                                                serialId: ser.id,
                                                warrantyExpiresAt:
                                                    DateTime.now().toUtc().add(
                                                      const Duration(days: 365),
                                                    ),
                                              ),
                                            );
                                          },
                                          child: const Text('+1y Warranty'),
                                        ),
                                        if (ser.status == SerialStatus.inStock)
                                          TextButton(
                                            key: ValueKey(
                                              'serial-quarantine-${ser.id}',
                                            ),
                                            onPressed: () async {
                                              await workspace.runAdminAction(
                                                (admin) =>
                                                    admin.updateInventorySerial(
                                                      orgId: workspace.org.id,
                                                      serialId: ser.id,
                                                      status: SerialStatus
                                                          .quarantined,
                                                    ),
                                              );
                                            },
                                            child: const Text('Quarantine'),
                                          ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }
}
