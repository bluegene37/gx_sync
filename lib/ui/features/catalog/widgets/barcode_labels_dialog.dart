// Gene - Dec, 30, 2026: offline barcode label sheet (A4 3x8) and thermal shelf tag PDF dialog
import 'dart:typed_data';

import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/services/barcode_label_pdf_service.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

enum _LabelSheetMode {
  a4Grid('A4 3x8 Label Sheet (24/page)'),
  shelf58('Thermal Shelf Tag (58mm)'),
  shelf80('Thermal Shelf Tag (80mm)');

  const _LabelSheetMode(this.label);
  final String label;
}

class BarcodeLabelsDialog {
  BarcodeLabelsDialog._();

  static Future<void> show({
    required BuildContext context,
    required ActiveWorkspace workspace,
    Product? initialProduct,
  }) async {
    final products = workspace.catalogStore.products.value;
    final barcodesByProd = workspace.catalogStore.barcodesByProductId.value;
    final uomsByProd = workspace.catalogStore.uomsByProductId.value;

    final copiesByProductId = <String, int>{
      if (initialProduct != null)
        initialProduct.id: 1
      else
        for (final p in products.take(3)) p.id: 1,
    };

    var sheetMode = _LabelSheetMode.a4Grid;
    var symbology = BarcodeFormatKind.code128;
    var includeOrgHeader = true;
    var generating = false;
    String? errorMsg;

    List<LabelPrintItem> buildItems() {
      final result = <LabelPrintItem>[];
      for (final prod in products) {
        final qty = copiesByProductId[prod.id] ?? 0;
        if (qty <= 0) continue;
        final bc = barcodesByProd[prod.id]?.firstOrNull?.barcode ?? prod.sku;
        final uom = uomsByProd[prod.id]?.firstOrNull?.uomCode ?? prod.baseUom;
        result.add(
          LabelPrintItem(
            sku: prod.sku,
            name: prod.name,
            barcodeValue: bc,
            priceMinor: prod.priceMinor,
            uomCode: uom,
            quantity: qty,
          ),
        );
      }
      return result;
    }

    Future<Uint8List> generateBytes() {
      final items = buildItems();
      final currency = workspace.settingsStore.currencySymbol.value;
      final header = includeOrgHeader ? workspace.org.name : null;
      return switch (sheetMode) {
        _LabelSheetMode.a4Grid => BarcodeLabelPdfService.buildA4LabelSheetPdf(
          items: items,
          currencySymbol: currency,
          orgHeader: header,
          format: symbology,
        ),
        _LabelSheetMode.shelf58 => BarcodeLabelPdfService.buildShelfTagsPdf(
          items: items,
          currencySymbol: currency,
          orgHeader: header,
          format: symbology,
          rollWidthMm: 58,
        ),
        _LabelSheetMode.shelf80 => BarcodeLabelPdfService.buildShelfTagsPdf(
          items: items,
          currencySymbol: currency,
          orgHeader: header,
          format: symbology,
          rollWidthMm: 80,
        ),
      };
    }

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final currency = workspace.settingsStore.currencySymbol.value;
          final totalLabels = copiesByProductId.values.fold<int>(
            0,
            (s, c) => s + c,
          );
          return AlertDialog(
            title: const Text('Barcode & Shelf Label Printer'),
            content: SizedBox(
              width: 620,
              height: 460,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<_LabelSheetMode>(
                          key: const ValueKey('labels-format-dropdown'),
                          initialValue: sheetMode,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Layout Format',
                          ),
                          items: [
                            for (final m in _LabelSheetMode.values)
                              DropdownMenuItem(value: m, child: Text(m.label)),
                          ],
                          onChanged: (v) {
                            if (v != null) setDialogState(() => sheetMode = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<BarcodeFormatKind>(
                          key: const ValueKey('labels-symbology-dropdown'),
                          initialValue: symbology,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Symbology',
                          ),
                          items: [
                            for (final k in BarcodeFormatKind.values)
                              DropdownMenuItem(value: k, child: Text(k.label)),
                          ],
                          onChanged: (v) {
                            if (v != null) setDialogState(() => symbology = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Include Store Header'),
                    value: includeOrgHeader,
                    onChanged: (v) =>
                        setDialogState(() => includeOrgHeader = v),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: ListView.separated(
                      itemCount: products.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, i) {
                        final prod = products[i];
                        final copies = copiesByProductId[prod.id] ?? 0;
                        final bc =
                            barcodesByProd[prod.id]?.firstOrNull?.barcode ??
                            prod.sku;
                        return NeumorphicSurface(
                          recessed: true,
                          borderRadius: AppTheme.controlRadius,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${prod.name} (${prod.sku})',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    Text(
                                      'Code: $bc · ${GxFormatters.formatMinor(prod.priceMinor, symbol: currency)}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.remove_circle_outline,
                                  size: 18,
                                ),
                                onPressed: copies <= 0
                                    ? null
                                    : () => setDialogState(() {
                                        if (copies <= 1) {
                                          copiesByProductId.remove(prod.id);
                                        } else {
                                          copiesByProductId[prod.id] =
                                              copies - 1;
                                        }
                                      }),
                              ),
                              SizedBox(
                                width: 28,
                                child: Text(
                                  '$copies',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  size: 18,
                                ),
                                onPressed: () => setDialogState(() {
                                  copiesByProductId[prod.id] = copies + 1;
                                }),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  if (errorMsg != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      errorMsg!,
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
                onPressed: generating
                    ? null
                    : () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
              FilledButton.icon(
                key: const ValueKey('labels-preview-btn'),
                icon: const Icon(Icons.print_outlined, size: 16),
                label: Text('Print / Save PDF ($totalLabels)'),
                onPressed: generating || totalLabels <= 0
                    ? null
                    : () async {
                        setDialogState(() {
                          generating = true;
                          errorMsg = null;
                        });
                        try {
                          final pdfBytes = await generateBytes();
                          await Printing.layoutPdf(
                            onLayout: (_) async => pdfBytes,
                          );
                        } catch (err) {
                          setDialogState(
                            () => errorMsg = GxFormatters.friendlyError(err),
                          );
                        } finally {
                          if (context.mounted) {
                            setDialogState(() => generating = false);
                          }
                        }
                      },
              ),
            ],
          );
        },
      ),
    );
  }
}
