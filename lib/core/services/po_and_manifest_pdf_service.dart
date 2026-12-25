// Gene - Dec, 25, 2026: pure-Dart offline PDF generator for Purchase Orders and Transfer Picking Slips
import 'dart:typed_data';

import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/stock_transfer.dart';
import 'package:genexync/core/models/warehouse_ops.dart';
import 'package:genexync/core/services/receipt_pdf_service.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class PoAndManifestPdfService {
  PoAndManifestPdfService._();

  static Future<Uint8List> buildPurchaseOrderPdf({
    required PurchaseOrder po,
    required List<PurchaseOrderLine> lines,
    required Supplier? supplier,
    required StockNode? targetNode,
    required String orgName,
    required String currencySymbol,
    required Map<String, Product> productById,
    pw.ThemeData? themeOverride,
  }) async {
    final theme = themeOverride ?? await ReceiptPdfService.loadFontTheme();
    final doc = pw.Document(theme: theme);

    final subtotal = lines.fold<int>(0, (s, l) => s + l.lineSubtotalMinor);
    final grandTotal = subtotal + po.totalLandedOverheadMinor;

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      orgName,
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'PURCHASE ORDER',
                      style: const pw.TextStyle(fontSize: 11),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      po.poNo,
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Status: ${po.status.label}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.Text(
                      'Created: ${po.createdAt.toLocal().toIso8601String().substring(0, 10)}',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ],
                ),
              ],
            ),
            pw.Divider(height: 22),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Supplier',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        supplier?.name ?? po.supplierId,
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                      if (supplier != null && supplier.contactName.isNotEmpty)
                        pw.Text(
                          supplier.contactName,
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      if (supplier != null && supplier.email.isNotEmpty)
                        pw.Text(
                          supplier.email,
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                    ],
                  ),
                ),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Ship To',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        targetNode != null
                            ? '${targetNode.name} (${targetNode.code})'
                            : po.targetNodeId,
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                      if (po.expectedAt != null)
                        pw.Text(
                          'Expected: ${po.expectedAt!.toLocal().toIso8601String().substring(0, 10)}',
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 18),
            pw.TableHelper.fromTextArray(
              headers: const [
                'SKU',
                'Product',
                'Ordered',
                'Received',
                'Unit Cost',
                'Line Total',
              ],
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 9.5,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              data: [
                for (final l in lines)
                  [
                    productById[l.productId]?.sku ?? l.productId,
                    productById[l.productId]?.name ?? l.productId,
                    '${l.orderedBase} ${productById[l.productId]?.baseUom ?? 'pcs'}',
                    '${l.receivedBase}',
                    GxFormatters.formatMinor(
                      l.unitCostMinor,
                      symbol: currencySymbol,
                    ),
                    GxFormatters.formatMinor(
                      l.lineSubtotalMinor,
                      symbol: currencySymbol,
                    ),
                  ],
              ],
            ),
            pw.SizedBox(height: 14),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.SizedBox(
                width: 220,
                child: pw.Column(
                  children: [
                    _summaryRow(
                      'Merchandise Subtotal',
                      GxFormatters.formatMinor(
                        subtotal,
                        symbol: currencySymbol,
                      ),
                    ),
                    if (po.shippingCostMinor > 0)
                      _summaryRow(
                        'Shipping / Freight',
                        GxFormatters.formatMinor(
                          po.shippingCostMinor,
                          symbol: currencySymbol,
                        ),
                      ),
                    if (po.otherCostMinor > 0)
                      _summaryRow(
                        'Duties & Other Costs',
                        GxFormatters.formatMinor(
                          po.otherCostMinor,
                          symbol: currencySymbol,
                        ),
                      ),
                    pw.Divider(height: 10),
                    _summaryRow(
                      'Landed Total',
                      GxFormatters.formatMinor(
                        grandTotal,
                        symbol: currencySymbol,
                      ),
                      bold: true,
                    ),
                  ],
                ),
              ),
            ),
            if (po.notes.isNotEmpty) ...[
              pw.SizedBox(height: 16),
              pw.Text(
                'Notes: ${po.notes}',
                style: const pw.TextStyle(fontSize: 9),
              ),
            ],
          ],
        ),
      ),
    );

    return doc.save();
  }

  static Future<Uint8List> buildTransferPickingSlipPdf({
    required StockTransfer transfer,
    required List<StockTransferLine> lines,
    required StockNode? fromNode,
    required StockNode? toNode,
    required String orgName,
    required Map<String, Product> productById,
    pw.ThemeData? themeOverride,
  }) async {
    final theme = themeOverride ?? await ReceiptPdfService.loadFontTheme();
    final doc = pw.Document(theme: theme);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(
              '$orgName · Transfer Picking Slip',
              style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Transfer: ${transfer.transferNo} · Status: ${transfer.status.wire.toUpperCase()}',
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.Text(
              'From: ${fromNode?.name ?? transfer.fromNodeId}  ->  To: ${toNode?.name ?? transfer.toNodeId}',
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.SizedBox(height: 14),
            pw.TableHelper.fromTextArray(
              headers: const [
                'SKU',
                'Product',
                'Requested',
                'Dispatched',
                'Received',
                'Damaged',
              ],
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 9.5,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              data: [
                for (final l in lines)
                  [
                    productById[l.productId]?.sku ?? l.productId,
                    productById[l.productId]?.name ?? l.productId,
                    '${l.requestedBase}',
                    '${l.dispatchedBase}',
                    '${l.receivedBase}',
                    '${l.damagedBase}',
                  ],
              ],
            ),
          ],
        ),
      ),
    );
    return doc.save();
  }

  static pw.Widget _summaryRow(
    String label,
    String value, {
    bool bold = false,
  }) {
    final style = pw.TextStyle(
      fontSize: 9.5,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: style),
          pw.Text(value, style: style),
        ],
      ),
    );
  }
}
