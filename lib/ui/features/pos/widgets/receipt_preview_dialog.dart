// Gene - Dec, 25, 2026: commercial POS receipt dialog with tax/discount/tender breakdown, PDF print, and ESC/POS thermal preview
import 'package:flutter/services.dart';
import 'package:genexync/core/models/pos_sale.dart';
// Gene - Dec, 30, 2026: import PosPaymentMethod and ThermalPrinterTransport for direct thermal printing
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/services/esc_pos_encoder.dart';
import 'package:genexync/core/services/printer/printer_transport.dart';
import 'package:genexync/core/services/receipt_pdf_service.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

Future<void> showCommercialReceiptDialog({
  required BuildContext context,
  required ActiveWorkspace workspace,
  required PosSale sale,
  required PosTerminal terminal,
  required bool queuedOffline,
}) async {
  final currency = workspace.settingsStore.currencySymbol.value;
  final orgSettings = workspace.orgSettingsStore.settings.value.copyWith(
    currencySymbol: currency,
  );
  final productById = {
    for (final p in workspace.catalogStore.products.value) p.id: p,
  };
  final printerProfile = workspace.settingsStore.printerProfile.value;
  var showThermalPreview = false;

  await showDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) {
        final thermalText = EscPosEncoder.renderReceiptText(
          sale: sale,
          terminal: terminal,
          orgSettings: orgSettings,
          orgName: workspace.org.name,
          productById: productById,
          width: printerProfile.paperWidth,
        );

        return AlertDialog(
          title: Text('Receipt ${sale.receiptNo}'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460, maxHeight: 520),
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
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      GenexyncStatusBadge(
                        label: queuedOffline ? 'Queued Offline' : 'Synced',
                        color: queuedOffline
                            ? GenexyncStatusColors.of(context).warning
                            : GenexyncStatusColors.of(context).synced,
                      ),
                      // Gene - Dec, 30, 2026: surface void/return status and reason in receipt preview
                      if (sale.status != PosSaleStatus.completed)
                        GenexyncStatusBadge(
                          label: sale.status.wire,
                          color: sale.status == PosSaleStatus.voided
                              ? GenexyncStatusColors.of(context).critical
                              : GenexyncStatusColors.of(context).warning,
                        ),
                      if (sale.customerName != null)
                        GenexyncStatusBadge(
                          label: sale.customerName!,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                    ],
                  ),
                  if (sale.voidReason != null &&
                      sale.voidReason!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Void reason: ${sale.voidReason}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: GenexyncStatusColors.of(context).critical,
                      ),
                    ),
                  ],
                  const Divider(height: 18),
                  if (showThermalPreview)
                    NeumorphicSurface(
                      recessed: true,
                      borderRadius: AppTheme.controlRadius,
                      padding: const EdgeInsets.all(10),
                      child: SelectableText(
                        thermalText,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(fontFamily: 'monospace', fontSize: 11),
                      ),
                    )
                  else ...[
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
                    const Divider(height: 18),
                    if (sale.discountMinor > 0 || sale.taxMinor > 0) ...[
                      _kv(
                        context,
                        'Subtotal',
                        GxFormatters.formatMinor(
                          sale.effectiveSubtotalMinor,
                          symbol: currency,
                        ),
                      ),
                      if (sale.discountMinor > 0)
                        _kv(
                          context,
                          'Discount',
                          '-${GxFormatters.formatMinor(sale.discountMinor, symbol: currency)}',
                        ),
                      if (sale.taxMinor > 0)
                        _kv(
                          context,
                          sale.taxInclusive ? 'Tax (Incl.)' : 'Tax',
                          GxFormatters.formatMinor(
                            sale.taxMinor,
                            symbol: currency,
                          ),
                        ),
                      const SizedBox(height: 4),
                    ],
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
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ),
                    if (sale.payments.isNotEmpty) ...[
                      const Divider(height: 16),
                      for (final p in sale.payments)
                        _kv(
                          context,
                          p.method.label,
                          GxFormatters.formatMinor(
                            p.amountMinor,
                            symbol: currency,
                          ),
                        ),
                    ],
                    if (sale.changeMinor > 0)
                      _kv(
                        context,
                        'Change Due',
                        GxFormatters.formatMinor(
                          sale.changeMinor,
                          symbol: currency,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => setDialogState(
                () => showThermalPreview = !showThermalPreview,
              ),
              child: Text(
                showThermalPreview ? 'Standard View' : 'Thermal 80mm',
              ),
            ),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: thermalText));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Thermal receipt text copied.')),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Copy'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final pdfBytes = await ReceiptPdfService.buildReceiptPdf(
                  sale: sale,
                  terminal: terminal,
                  orgSettings: orgSettings,
                  orgName: workspace.org.name,
                  productById: productById,
                );
                await Printing.layoutPdf(onLayout: (_) async => pdfBytes);
              },
              icon: const Icon(Icons.print_outlined, size: 16),
              label: const Text('PDF / Print'),
            ),
            if (printerProfile.mode != PrinterTransportMode.spooler)
              OutlinedButton.icon(
                key: const ValueKey('receipt-direct-print-btn'),
                onPressed: () async {
                  final hasCash =
                      sale.payments.isEmpty ||
                      sale.payments.any(
                        (p) => p.method == PosPaymentMethod.cash,
                      );
                  final bytes = EscPosEncoder.encodeReceiptBytes(
                    sale: sale,
                    terminal: terminal,
                    orgSettings: orgSettings,
                    orgName: workspace.org.name,
                    productById: productById,
                    width: printerProfile.paperWidth,
                    appendCashDrawerKick:
                        printerProfile.kickDrawerOnCash && hasCash,
                  );
                  try {
                    await ThermalPrinterTransport.sendBytes(
                      profile: printerProfile,
                      bytes: bytes,
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Receipt sent to thermal printer.'),
                      ),
                    );
                  } catch (err) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Thermal print failed: ${GxFormatters.friendlyError(err)}',
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.receipt_outlined, size: 16),
                label: const Text('Direct Thermal Print'),
              ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ],
        );
      },
    ),
  );
}

Widget _kv(BuildContext context, String label, String value) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Text(
          value,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    ),
  );
}
