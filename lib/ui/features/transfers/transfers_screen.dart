import 'package:collection/collection.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/stock_transfer.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';
// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/models/stock_transfer.dart';
// import 'package:gx_sync/core/repositories/inventory_repository.dart';
// import 'package:gx_sync/core/state/workspace_session_store.dart';
// import 'package:gx_sync/ui/theme/app_theme.dart';
// import 'package:gx_sync/ui/widgets/formatters.dart';
// import 'package:gx_sync/ui/widgets/neumorphic_surface.dart';

class TransfersScreen extends StatefulWidget {
  const TransfersScreen({super.key, required this.workspace});

  final ActiveWorkspace workspace;

  @override
  State<TransfersScreen> createState() => _TransfersScreenState();
}

class _TransfersScreenState extends State<TransfersScreen> {
  int _mode = 0; // 0 = 2-step In-Transit, 1 = Direct Internal Move

  String? _directFromId;
  String? _directToId;
  String? _directProductId;
  String? _directUomId;
  final _directQtyCtrl = TextEditingController(text: '10');
  bool _submittingDirect = false;

  @override
  void dispose() {
    _directQtyCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openDispatchDialog(
    List<StockNode> nodes,
    List<Product> products,
  ) async {
    if (nodes.length < 2 || products.isEmpty) {
      _showSnack('Need at least 2 stock nodes and 1 product to dispatch.');
      return;
    }

    var fromId = nodes.first.id;
    var toId = nodes[1].id;
    var prodId = products.first.id;
    String? uomId;
    // Gene - Dec, 6, 2026: use plain strings + TextFormField in modal dialogs to avoid dispose-during-pop errors
    var qtyText = '1';
    var notesText = '';

    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Dispatch 2-Step Transfer'),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Gene - Dec, 6, 2026: expand dropdowns to prevent narrow mobile overflow
                    DropdownButtonFormField<String>(
                      initialValue: fromId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'From Node (Source)',
                      ),
                      items: [
                        for (final n in nodes)
                          DropdownMenuItem(
                            value: n.id,
                            child: Text(
                              '${n.name} (${n.code})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        setDialogState(() {
                          fromId = v;
                          if (toId == fromId) {
                            toId = nodes.firstWhere((n) => n.id != fromId).id;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: toId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'To Node (Destination)',
                      ),
                      items: [
                        for (final n in nodes.where((n) => n.id != fromId))
                          DropdownMenuItem(
                            value: n.id,
                            child: Text(
                              '${n.name} (${n.code})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) setDialogState(() => toId = v);
                      },
                    ),
                    const SizedBox(height: 12),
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
                    StreamBuilder<List<ProductUom>>(
                      stream: widget.workspace.catalogRepository
                          .watchUomsForProduct(widget.workspace.org.id, prodId),
                      builder: (context, snap) {
                        final uoms = snap.data ?? const [];
                        final activeUom =
                            uoms.firstWhereOrNull((u) => u.id == uomId) ??
                                uoms.firstOrNull;
                        uomId = activeUom?.id;
                        return Column(
                          children: [
                            if (uoms.isNotEmpty) ...[
                              DropdownButtonFormField<String>(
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
                                onChanged: (v) =>
                                    setDialogState(() => uomId = v),
                              ),
                              const SizedBox(height: 12),
                            ],
                            TextFormField(
                              initialValue: qtyText,
                              keyboardType: TextInputType.number,
                              onChanged: (v) => qtyText = v,
                              decoration: InputDecoration(
                                labelText:
                                    'Dispatch Qty (${activeUom?.uomCode ?? 'pcs'})',
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: notesText,
                      onChanged: (v) => notesText = v,
                      decoration: const InputDecoration(
                        labelText: 'Shipment Notes (optional)',
                      ),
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
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Dispatch to In-Transit'),
              ),
            ],
          );
        },
      ),
    );

    final qty = int.tryParse(qtyText.trim()) ?? 0;
    final notes = notesText.trim();

    if (submitted != true) return;
    if (qty <= 0) {
      _showSnack('Enter a positive dispatch quantity.');
      return;
    }

    try {
      final transfer = await widget.workspace.inventoryRepository
          .dispatchTransfer(
        orgId: widget.workspace.org.id,
        fromNodeId: fromId,
        toNodeId: toId,
        deviceId: widget.workspace.deviceId,
        notes: notes.isEmpty ? null : notes,
        lines: [
          MovementLineInput(
            productId: prodId,
            uomId: uomId,
            inputQty: qty,
          ),
        ],
      );
      _showSnack('Dispatched ${transfer.transferNo} to In-Transit.');
    } on OfflineModeDisabledException catch (e) {
      _showSnack(e.message);
    } on RemoteWriteRejectedException catch (e) {
      _showSnack('Dispatch rejected: ${e.message}');
    } catch (e) {
      _showSnack('Dispatch failed: $e');
    }
  }

  Future<void> _openReceiveVerifyDialog(
    StockTransfer transfer,
    Map<String, Product> productById,
  ) async {
    // Gene - Dec, 6, 2026: use one-shot getLines instead of watchLines().first for modal open
    final lines = await widget.workspace.transferStore.getLines(transfer.id);
    // final lines =
    //     await widget.workspace.transferStore.watchLines(transfer.id).first;
    if (!mounted) return;
    if (lines.isEmpty) {
      _showSnack('No transfer lines found for ${transfer.transferNo}.');
      return;
    }

    // Gene - Dec, 6, 2026: store receive/damaged inputs as plain strings with TextFormField to avoid controller dispose race on dialog close
    final receivedText = {
      for (final l in lines) l.productId: '${l.dispatchedBase}',
    };
    final damagedText = {
      for (final l in lines) l.productId: '0',
    };

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          // Gene - Dec, 8, 2026: rename GxStatusColors to GenexyncStatusColors
          final statusColors = GenexyncStatusColors.of(context);
          // final statusColors = GxStatusColors.of(context);
          var valid = true;
          return AlertDialog(
            title: Text('Receive & Verify ${transfer.transferNo}'),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final line in lines) ...[
                      Builder(
                        builder: (context) {
                          final prod = productById[line.productId];
                          final rec = int.tryParse(
                                receivedText[line.productId]!.trim(),
                              ) ??
                              -1;
                          final dmg = int.tryParse(
                                damagedText[line.productId]!.trim(),
                              ) ??
                              -1;
                          final lineValid = rec >= 0 &&
                              dmg >= 0 &&
                              (rec + dmg) <= line.dispatchedBase;
                          if (!lineValid) valid = false;
                          final shortage = lineValid
                              ? line.dispatchedBase - rec - dmg
                              : 0;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: NeumorphicSurface(
                              recessed: true,
                              borderRadius: AppTheme.controlRadius,
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${prod?.name ?? line.productId} · Dispatched: ${line.dispatchedBase} ${prod?.baseUom ?? 'pcs'}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          key: ValueKey(
                                            'recv-${line.productId}',
                                          ),
                                          initialValue:
                                              receivedText[line.productId],
                                          keyboardType: TextInputType.number,
                                          decoration: const InputDecoration(
                                            labelText: 'Good Received',
                                          ),
                                          onChanged: (v) => setDialogState(() {
                                            receivedText[line.productId] = v;
                                          }),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: TextFormField(
                                          key: ValueKey(
                                            'dmg-${line.productId}',
                                          ),
                                          initialValue:
                                              damagedText[line.productId],
                                          keyboardType: TextInputType.number,
                                          decoration: const InputDecoration(
                                            labelText: 'Damaged (Quarantine)',
                                          ),
                                          onChanged: (v) => setDialogState(() {
                                            damagedText[line.productId] = v;
                                          }),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  if (!lineValid)
                                    Text(
                                      'Received + Damaged cannot exceed ${line.dispatchedBase}.',
                                      style: TextStyle(
                                        color: statusColors.critical,
                                        fontSize: 12,
                                      ),
                                    )
                                  else
                                    Wrap(
                                      spacing: 8,
                                      children: [
                                        // Gene - Dec, 8, 2026: rename GxStatusBadge to GenexyncStatusBadge
                                        GenexyncStatusBadge(
                                          label: 'Shortage: $shortage',
                                          color: shortage > 0
                                              ? statusColors.critical
                                              : statusColors.synced,
                                        ),
                                        if (dmg > 0)
                                          GenexyncStatusBadge(
                                            label: 'Quarantine: $dmg',
                                            color: statusColors.warning,
                                          ),
                                        // GxStatusBadge(
                                        //   label: 'Shortage: $shortage',
                                        //   color: shortage > 0
                                        //       ? statusColors.critical
                                        //       : statusColors.synced,
                                        // ),
                                        // if (dmg > 0)
                                        //   GxStatusBadge(
                                        //     label: 'Quarantine: $dmg',
                                        //     color: statusColors.warning,
                                        //   ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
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
                onPressed: valid ? () => Navigator.of(context).pop(true) : null,
                child: const Text('Confirm Receipt'),
              ),
            ],
          );
        },
      ),
    );

    final inputs = <TransferReceiveLineInput>[];
    if (confirmed == true) {
      for (final line in lines) {
        inputs.add(
          TransferReceiveLineInput(
            productId: line.productId,
            receivedBase: int.parse(receivedText[line.productId]!.trim()),
            damagedBase: int.parse(damagedText[line.productId]!.trim()),
          ),
        );
      }
    }

    if (confirmed != true) return;
    try {
      await widget.workspace.inventoryRepository.receiveTransfer(
        orgId: widget.workspace.org.id,
        transferId: transfer.id,
        toNodeId: transfer.toNodeId,
        lines: inputs,
        deviceId: widget.workspace.deviceId,
      );
      _showSnack('Transfer ${transfer.transferNo} verified and received.');
    } on OfflineModeDisabledException catch (e) {
      _showSnack(e.message);
    } on RemoteWriteRejectedException catch (e) {
      _showSnack('Receive rejected: ${e.message}');
    } catch (e) {
      _showSnack('Receive failed: $e');
    }
  }

  Future<void> _submitDirectMove(
    String fromId,
    String toId,
    String prodId,
    ProductUom? uom,
  ) async {
    final qty = int.tryParse(_directQtyCtrl.text.trim()) ?? 0;
    if (qty <= 0) {
      _showSnack('Enter a positive move quantity.');
      return;
    }
    setState(() => _submittingDirect = true);
    try {
      await widget.workspace.inventoryRepository.directTransfer(
        orgId: widget.workspace.org.id,
        fromNodeId: fromId,
        toNodeId: toId,
        deviceId: widget.workspace.deviceId,
        lines: [
          MovementLineInput(
            productId: prodId,
            uomId: uom?.id,
            inputQty: qty,
          ),
        ],
      );
      final base = qty * (uom?.multiplierToBase ?? 1);
      _showSnack('Moved $base base units directly.');
    } on OfflineModeDisabledException catch (e) {
      _showSnack(e.message);
    } on RemoteWriteRejectedException catch (e) {
      _showSnack('Move rejected: ${e.message}');
    } catch (e) {
      _showSnack('Move failed: $e');
    } finally {
      if (mounted) setState(() => _submittingDirect = false);
    }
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
        final nodes = ws.nodeTreeStore.physicalNodes.value;
        final products = ws.catalogStore.products.value;
        final transfers = ws.transferStore.filteredTransfers.value;
        final filter = ws.transferStore.statusFilter.value;
        final nodeById = {for (final n in nodes) n.id: n};
        final productById = {for (final p in products) p.id: p};

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(
                            value: 0,
                            label: Text('2-Step Transfers'),
                            icon: Icon(Icons.local_shipping_outlined, size: 16),
                          ),
                          ButtonSegment(
                            value: 1,
                            label: Text('Direct Internal Move'),
                            icon: Icon(Icons.swap_horiz_rounded, size: 16),
                          ),
                        ],
                        selected: {_mode},
                        onSelectionChanged: (sel) =>
                            setState(() => _mode = sel.first),
                      ),
                      if (_mode == 0)
                        FilledButton.icon(
                          onPressed: () => _openDispatchDialog(nodes, products),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Dispatch Transfer'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_mode == 0) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in <(TransferStatus?, String)>[
                          (null, 'All'),
                          (TransferStatus.dispatched, 'In Transit'),
                          (TransferStatus.received, 'Received'),
                          (
                            TransferStatus.partiallyReceived,
                            'Partial / Variance',
                          ),
                        ])
                          ChoiceChip(
                            label: Text(entry.$2),
                            selected: filter == entry.$1,
                            onSelected: (_) =>
                                ws.transferStore.statusFilter.value = entry.$1,
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (transfers.isEmpty)
                      NeumorphicSurface(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'No transfers match this filter.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      for (final trf in transfers)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: NeumorphicSurface(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 10,
                                  runSpacing: 8,
                                  children: [
                                    Text(
                                      trf.transferNo,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(fontFamily: 'monospace'),
                                    ),
                                    // Gene - Dec, 8, 2026: rename GxStatusBadge to GenexyncStatusBadge
                                    GenexyncStatusBadge(
                                      label: GxFormatters.transferStatusLabel(
                                        trf.status,
                                      ),
                                      color: switch (trf.status) {
                                        TransferStatus.dispatched =>
                                          statusColors.warning,
                                        TransferStatus.received =>
                                          statusColors.synced,
                                        TransferStatus.partiallyReceived =>
                                          statusColors.critical,
                                        _ => scheme.onSurfaceVariant,
                                      },
                                    ),
                                    // GxStatusBadge(
                                    //   label: GxFormatters.transferStatusLabel(
                                    //     trf.status,
                                    //   ),
                                    //   color: switch (trf.status) {
                                    //     TransferStatus.dispatched =>
                                    //       statusColors.warning,
                                    //     TransferStatus.received =>
                                    //       statusColors.synced,
                                    //     TransferStatus.partiallyReceived =>
                                    //       statusColors.critical,
                                    //     _ => scheme.onSurfaceVariant,
                                    //   },
                                    // ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${nodeById[trf.fromNodeId]?.name ?? trf.fromNodeId}  ->  ${nodeById[trf.toNodeId]?.name ?? trf.toNodeId}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (trf.notes != null &&
                                    trf.notes!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    trf.notes!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                                if (trf.status ==
                                    TransferStatus.dispatched) ...[
                                  const SizedBox(height: 12),
                                  FilledButton.icon(
                                    onPressed: () => _openReceiveVerifyDialog(
                                      trf,
                                      productById,
                                    ),
                                    icon: const Icon(
                                      Icons.inventory_outlined,
                                      size: 16,
                                    ),
                                    label: const Text('Receive & Verify'),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                  ] else
                    _buildDirectMoveCard(context, nodes, products),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDirectMoveCard(
    BuildContext context,
    List<StockNode> nodes,
    List<Product> products,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (nodes.length < 2 || products.isEmpty) {
      return const NeumorphicSurface(
        child: Text('Need at least 2 stock nodes and 1 product.'),
      );
    }

    final fromId = nodes.any((n) => n.id == _directFromId)
        ? _directFromId!
        : nodes.first.id;
    final destOptions = nodes.where((n) => n.id != fromId).toList();
    final toId = destOptions.any((n) => n.id == _directToId)
        ? _directToId!
        : destOptions.first.id;
    final prodId = products.any((p) => p.id == _directProductId)
        ? _directProductId!
        : products.first.id;

    return NeumorphicSurface(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Direct Internal Move (Single-Step)',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Move stock immediately between in-building nodes (e.g. Backroom -> Retail Floor, or Retail Floor -> Dedicated POS Station).',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          // Gene - Dec, 6, 2026: expand direct-move dropdowns for mobile width safety
          DropdownButtonFormField<String>(
            initialValue: fromId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'From Node'),
            items: [
              for (final n in nodes)
                DropdownMenuItem(
                  value: n.id,
                  child: Text(
                    '${n.name} (${GxFormatters.nodeTypeLabel(n.nodeType)})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _directFromId = v),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: toId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'To Node'),
            items: [
              for (final n in destOptions)
                DropdownMenuItem(
                  value: n.id,
                  child: Text(
                    '${n.name} (${GxFormatters.nodeTypeLabel(n.nodeType)})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _directToId = v),
          ),
          const SizedBox(height: 12),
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
            onChanged: (v) => setState(() {
              _directProductId = v;
              _directUomId = null;
            }),
          ),
          const SizedBox(height: 12),
          StreamBuilder<List<ProductUom>>(
            stream: widget.workspace.catalogRepository
                .watchUomsForProduct(widget.workspace.org.id, prodId),
            builder: (context, snap) {
              final uoms = snap.data ?? const [];
              final activeUom =
                  uoms.firstWhereOrNull((u) => u.id == _directUomId) ??
                      uoms.firstOrNull;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (uoms.isNotEmpty) ...[
                    DropdownButtonFormField<String>(
                      initialValue: activeUom?.id,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Unit / Pack'),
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
                      onChanged: (v) => setState(() => _directUomId = v),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _directQtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Quantity (${activeUom?.uomCode ?? 'pcs'})',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _submittingDirect
                        ? null
                        : () => _submitDirectMove(
                              fromId,
                              toId,
                              prodId,
                              activeUom,
                            ),
                    icon: const Icon(Icons.swap_horiz_rounded),
                    label: Text(
                      _submittingDirect ? 'Moving...' : 'Post Direct Move',
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
