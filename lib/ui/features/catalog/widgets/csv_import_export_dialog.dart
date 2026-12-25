// Gene - Dec, 25, 2026: bulk CSV import (with dry-run validation) and export dialog for Catalog & Setup
import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/core/utils/csv_codec.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';

class CsvCatalogDialog extends StatefulWidget {
  const CsvCatalogDialog({super.key, required this.workspace});

  final ActiveWorkspace workspace;

  static Future<void> show(BuildContext context, ActiveWorkspace workspace) {
    return showDialog<void>(
      context: context,
      builder: (_) => CsvCatalogDialog(workspace: workspace),
    );
  }

  @override
  State<CsvCatalogDialog> createState() => _CsvCatalogDialogState();
}

class _CsvCatalogDialogState extends State<CsvCatalogDialog> {
  static const _sampleCsv =
      'sku,name,base_uom,cost,price,barcode,category_code,reorder_point,reorder_qty,track_lots,opening_qty\n'
      'TEA-GREEN,Green Tea Bottle 500ml,pcs,0.95,1.80,480000900001,BEV,24,72,true,24\n'
      'BAR-OAT,Oat Energy Bar,pcs,1.10,2.25,480000900002,SNK,30,60,false,30';

  final _csvCtrl = TextEditingController(text: _sampleCsv);
  String? _openingNodeId;
  CatalogCsvValidationResult? _preview;
  bool _importing = false;
  int _mode = 0; // 0 = Import, 1 = Export

  @override
  void initState() {
    super.initState();
    _openingNodeId = widget.workspace.accessiblePhysicalNodes.firstOrNull?.id;
    _runDryRun();
  }

  @override
  void dispose() {
    _csvCtrl.dispose();
    super.dispose();
  }

  void _runDryRun() {
    final existingSkus = widget.workspace.catalogStore.allProducts.value
        .map((p) => p.sku)
        .toSet();
    setState(() {
      _preview = CatalogCsvHelper.parseCatalogCsv(
        _csvCtrl.text,
        existingSkus: existingSkus,
      );
    });
  }

  Future<void> _executeImport() async {
    _runDryRun();
    final preview = _preview;
    if (preview == null || preview.validRows.isEmpty) return;

    final ws = widget.workspace;
    final categoriesByCode = {
      for (final c in ws.catalogStore.allCategories.value)
        c.code.toUpperCase(): c.id,
    };

    setState(() => _importing = true);
    var created = 0;
    final openingLines = <MovementLineInput>[];
    try {
      for (final row in preview.validRows) {
        final product = await ws.runAdminAction(
          (admin) => admin.createProductWithBaseUom(
            orgId: ws.org.id,
            sku: row.sku,
            name: row.name,
            baseUom: row.baseUom,
            costMinor: row.costMinor,
            priceMinor: row.priceMinor,
            barcode: row.barcode,
            categoryId: row.categoryCode == null
                ? null
                : categoriesByCode[row.categoryCode],
            trackLots: row.trackLots,
            reorderPointBase: row.reorderPointBase,
            reorderQtyBase: row.reorderQtyBase,
          ),
        );
        created++;
        if (row.openingQtyBase > 0) {
          openingLines.add(
            MovementLineInput(
              productId: product.id,
              inputQty: row.openingQtyBase,
            ),
          );
        }
      }

      if (openingLines.isNotEmpty && _openingNodeId != null) {
        await ws.inventoryRepository.receiveStock(
          orgId: ws.org.id,
          targetNodeId: _openingNodeId!,
          deviceId: ws.deviceId,
          lines: openingLines,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Imported $created SKU(s)${openingLines.isNotEmpty ? ' with opening stock.' : '.'}',
          ),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'CSV import failed: ${GxFormatters.friendlyError(err)}',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColors = GenexyncStatusColors.of(context);
    final ws = widget.workspace;
    final nodes = ws.accessiblePhysicalNodes;

    final exportCsv = CatalogCsvHelper.exportProductsCsv(
      ws.catalogStore.allProducts.value,
      categoryById: ws.catalogStore.categoryById.value,
      barcodesByProductId: ws.catalogStore.barcodesByProductId.value,
    );

    return AlertDialog(
      title: const Text('Catalog Bulk CSV Import & Export'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 540),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(
                    value: 0,
                    label: Text('Import CSV'),
                    icon: Icon(Icons.upload_file_outlined, size: 16),
                  ),
                  ButtonSegment(
                    value: 1,
                    label: Text('Export CSV'),
                    icon: Icon(Icons.download_outlined, size: 16),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (sel) => setState(() => _mode = sel.first),
              ),
              const SizedBox(height: 12),
              if (_mode == 1) ...[
                Text(
                  'Copy this RFC-4180 CSV snapshot of ${ws.catalogStore.allProducts.value.length} product(s).',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                NeumorphicSurface(
                  recessed: true,
                  borderRadius: AppTheme.controlRadius,
                  padding: const EdgeInsets.all(12),
                  child: SelectableText(
                    exportCsv,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: exportCsv));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Catalog CSV copied.')),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy CSV'),
                  ),
                ),
              ] else ...[
                if (nodes.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    initialValue: nodes.any((n) => n.id == _openingNodeId)
                        ? _openingNodeId
                        : nodes.first.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Opening Stock Destination Node (optional)',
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
                    onChanged: (v) => setState(() => _openingNodeId = v),
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  key: const ValueKey('csv-import-input'),
                  controller: _csvCtrl,
                  maxLines: 7,
                  onChanged: (_) => _runDryRun(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Paste CSV rows',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 10),
                if (_preview != null) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      GenexyncStatusBadge(
                        label: '${_preview!.validRows.length} valid row(s)',
                        color: _preview!.validRows.isNotEmpty
                            ? statusColors.synced
                            : scheme.onSurfaceVariant,
                      ),
                      if (_preview!.hasErrors)
                        GenexyncStatusBadge(
                          label: '${_preview!.errors.length} error(s)',
                          color: statusColors.critical,
                        ),
                    ],
                  ),
                  if (_preview!.hasErrors) ...[
                    const SizedBox(height: 8),
                    for (final err in _preview!.errors.take(6))
                      Text(
                        err,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: statusColors.critical,
                        ),
                      ),
                  ],
                ],
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _importing ? null : () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        if (_mode == 0)
          FilledButton.icon(
            key: const ValueKey('csv-import-submit'),
            onPressed:
                (_importing || _preview == null || _preview!.validRows.isEmpty)
                ? null
                : _executeImport,
            icon: const Icon(Icons.check_rounded, size: 16),
            label: Text(
              _importing
                  ? 'Importing...'
                  : 'Import ${_preview?.validRows.length ?? 0} SKU(s)',
            ),
          ),
      ],
    );
  }
}
