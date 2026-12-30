// Gene - Dec, 30, 2026: offline vector barcode label PDF generator (A4 3x8 grid and thermal shelf tags)
import 'dart:typed_data';

import 'package:barcode/barcode.dart' as bc;
import 'package:genexync/core/services/receipt_pdf_service.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

enum BarcodeFormatKind {
  code128('Code 128'),
  ean13('EAN-13'),
  qrCode('QR Code');

  const BarcodeFormatKind(this.label);
  final String label;
}

class LabelPrintItem {
  const LabelPrintItem({
    required this.sku,
    required this.name,
    required this.barcodeValue,
    required this.priceMinor,
    this.uomCode = 'pcs',
    this.quantity = 1,
    this.lotOrSerial,
  });

  final String sku;
  final String name;
  final String barcodeValue;
  final int priceMinor;
  final String uomCode;
  final int quantity;
  final String? lotOrSerial;
}

class BarcodeLabelPdfService {
  BarcodeLabelPdfService._();

  static const int _a4Cols = 3;
  static const int _a4Rows = 8;
  static const int _labelsPerA4Page = _a4Cols * _a4Rows;

  static List<LabelPrintItem> _expandCopies(List<LabelPrintItem> items) {
    final expanded = <LabelPrintItem>[];
    for (final item in items) {
      final count = item.quantity < 1 ? 1 : item.quantity;
      for (var i = 0; i < count; i++) {
        expanded.add(item);
      }
    }
    return expanded;
  }

  static ({bc.Barcode symbology, String data}) _resolveBarcode(
    BarcodeFormatKind format,
    String rawValue,
  ) {
    final clean = rawValue.trim().isEmpty ? '000000' : rawValue.trim();
    switch (format) {
      case BarcodeFormatKind.code128:
        return (symbology: bc.Barcode.code128(), data: clean);
      case BarcodeFormatKind.qrCode:
        return (symbology: bc.Barcode.qrCode(), data: clean);
      case BarcodeFormatKind.ean13:
        final digitsOnly = clean.replaceAll(RegExp(r'[^0-9]'), '');
        if (digitsOnly.length == 12 || digitsOnly.length == 13) {
          final ean = bc.Barcode.ean13();
          if (ean.isValid(digitsOnly)) {
            return (symbology: ean, data: digitsOnly);
          }
        }
        // Fall back to Code-128 when SKU/barcode is non-numeric or invalid EAN-13 checksum.
        return (symbology: bc.Barcode.code128(), data: clean);
    }
  }

  static String _truncate(String value, int maxLen) {
    final trimmed = value.trim();
    if (trimmed.length <= maxLen) return trimmed;
    return '${trimmed.substring(0, maxLen - 1)}...';
  }

  /// Generates a multi-page A4 (3x8 = 24 labels/page) adhesive label sheet PDF.
  static Future<Uint8List> buildA4LabelSheetPdf({
    required List<LabelPrintItem> items,
    required String currencySymbol,
    String? orgHeader,
    BarcodeFormatKind format = BarcodeFormatKind.code128,
    pw.ThemeData? themeOverride,
  }) async {
    final theme = themeOverride ?? await ReceiptPdfService.loadFontTheme();
    final doc = pw.Document(theme: theme);
    final expanded = _expandCopies(items);
    final header = orgHeader?.trim();

    if (expanded.isEmpty) {
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (_) => pw.Center(child: pw.Text('No labels selected')),
        ),
      );
      return doc.save();
    }

    for (var offset = 0; offset < expanded.length; offset += _labelsPerA4Page) {
      final pageSlice = expanded.sublist(
        offset,
        (offset + _labelsPerA4Page) > expanded.length
            ? expanded.length
            : offset + _labelsPerA4Page,
      );

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(10 * PdfPageFormat.mm),
          build: (_) {
            final rows = <pw.Widget>[];
            for (var r = 0; r < _a4Rows; r++) {
              final cells = <pw.Widget>[];
              for (var c = 0; c < _a4Cols; c++) {
                final idx = r * _a4Cols + c;
                if (idx >= pageSlice.length) {
                  cells.add(pw.Expanded(child: pw.SizedBox()));
                } else {
                  final item = pageSlice[idx];
                  final resolved = _resolveBarcode(format, item.barcodeValue);
                  final isQr = format == BarcodeFormatKind.qrCode;
                  cells.add(
                    pw.Expanded(
                      child: pw.Container(
                        height: 33 * PdfPageFormat.mm,
                        margin: const pw.EdgeInsets.all(2 * PdfPageFormat.mm),
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 2.5 * PdfPageFormat.mm,
                          vertical: 1.5 * PdfPageFormat.mm,
                        ),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(
                            color: PdfColors.grey400,
                            width: 0.4,
                          ),
                          borderRadius: pw.BorderRadius.circular(2),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            if (header != null && header.isNotEmpty)
                              pw.Text(
                                _truncate(header, 24),
                                style: pw.TextStyle(
                                  fontSize: 6.5,
                                  color: PdfColors.grey700,
                                ),
                              ),
                            pw.Text(
                              _truncate(item.name, 26),
                              maxLines: 1,
                              style: pw.TextStyle(
                                fontSize: 8,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Row(
                              mainAxisAlignment:
                                  pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text(
                                  item.sku,
                                  style: const pw.TextStyle(fontSize: 7),
                                ),
                                pw.Text(
                                  GxFormatters.formatMinor(
                                    item.priceMinor,
                                    symbol: currencySymbol,
                                  ),
                                  style: pw.TextStyle(
                                    fontSize: 9,
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            pw.Center(
                              child: pw.BarcodeWidget(
                                barcode: resolved.symbology,
                                data: resolved.data,
                                width: isQr
                                    ? 14 * PdfPageFormat.mm
                                    : 48 * PdfPageFormat.mm,
                                height: isQr
                                    ? 14 * PdfPageFormat.mm
                                    : 10 * PdfPageFormat.mm,
                                drawText: !isQr,
                                textStyle: const pw.TextStyle(fontSize: 6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }
              }
              rows.add(pw.Row(children: cells));
            }
            return pw.Column(children: rows);
          },
        ),
      );
    }

    return doc.save();
  }

  /// Generates thermal roll / shelf-edge tag PDF pages with bold price, UOM, SKU, and vector barcode.
  static Future<Uint8List> buildShelfTagsPdf({
    required List<LabelPrintItem> items,
    required String currencySymbol,
    String? orgHeader,
    BarcodeFormatKind format = BarcodeFormatKind.code128,
    double rollWidthMm = 58,
    pw.ThemeData? themeOverride,
  }) async {
    final theme = themeOverride ?? await ReceiptPdfService.loadFontTheme();
    final doc = pw.Document(theme: theme);
    final expanded = _expandCopies(items);
    final header = orgHeader?.trim();
    final pageFormat = PdfPageFormat(
      rollWidthMm * PdfPageFormat.mm,
      36 * PdfPageFormat.mm,
      marginAll: 2.5 * PdfPageFormat.mm,
    );

    if (expanded.isEmpty) {
      doc.addPage(
        pw.Page(
          pageFormat: pageFormat,
          build: (_) => pw.Center(child: pw.Text('No tags selected')),
        ),
      );
      return doc.save();
    }

    for (final item in expanded) {
      final resolved = _resolveBarcode(format, item.barcodeValue);
      final isQr = format == BarcodeFormatKind.qrCode;

      doc.addPage(
        pw.Page(
          pageFormat: pageFormat,
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              if (header != null && header.isNotEmpty)
                pw.Text(
                  _truncate(header, 28),
                  style: pw.TextStyle(fontSize: 6.5, color: PdfColors.grey700),
                ),
              pw.Text(
                _truncate(item.name, 30),
                maxLines: 1,
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        '${item.sku} · ${item.uomCode}',
                        style: const pw.TextStyle(fontSize: 7),
                      ),
                      if (item.lotOrSerial != null &&
                          item.lotOrSerial!.trim().isNotEmpty)
                        pw.Text(
                          _truncate(item.lotOrSerial!, 22),
                          style: const pw.TextStyle(fontSize: 6.5),
                        ),
                    ],
                  ),
                  pw.Text(
                    GxFormatters.formatMinor(
                      item.priceMinor,
                      symbol: currencySymbol,
                    ),
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
              pw.Center(
                child: pw.BarcodeWidget(
                  barcode: resolved.symbology,
                  data: resolved.data,
                  width: isQr
                      ? 12 * PdfPageFormat.mm
                      : (rollWidthMm - 8) * PdfPageFormat.mm,
                  height: isQr ? 12 * PdfPageFormat.mm : 10 * PdfPageFormat.mm,
                  drawText: !isQr,
                  textStyle: const pw.TextStyle(fontSize: 6),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return doc.save();
  }
}
