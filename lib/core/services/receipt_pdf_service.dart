// Gene - Dec, 25, 2026: offline PDF receipt and X/Z shift report generator using bundled Roboto font
import 'package:flutter/services.dart';
import 'package:genexync/core/models/org_settings.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class ReceiptPdfService {
  ReceiptPdfService._();

  static pw.ThemeData? _cachedTheme;

  static Future<pw.ThemeData> loadFontTheme() async {
    if (_cachedTheme != null) return _cachedTheme!;
    try {
      final regularData = await rootBundle.load(
        'assets/fonts/Roboto-Regular.ttf',
      );
      final boldData = await rootBundle.load('assets/fonts/Roboto-Bold.ttf');
      _cachedTheme = pw.ThemeData.withFont(
        base: pw.Font.ttf(regularData),
        bold: pw.Font.ttf(boldData),
      );
    } catch (_) {
      _cachedTheme = pw.ThemeData.base();
    }
    return _cachedTheme!;
  }

  /// Generates an 80mm-style thermal PDF receipt with Code128 receipt barcode.
  static Future<Uint8List> buildReceiptPdf({
    required PosSale sale,
    required PosTerminal terminal,
    required OrgSettings orgSettings,
    required String orgName,
    required Map<String, Product> productById,
    pw.ThemeData? themeOverride,
  }) async {
    final theme = themeOverride ?? await loadFontTheme();
    final sym = orgSettings.currencySymbol;
    final doc = pw.Document(theme: theme);

    const rollWidth = 80 * PdfPageFormat.mm;
    final pageFormat = PdfPageFormat(
      rollWidth,
      double.infinity,
      marginAll: 4 * PdfPageFormat.mm,
    );

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            pw.Text(
              orgName,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
            if (orgSettings.receiptHeader.trim().isNotEmpty)
              pw.Text(
                orgSettings.receiptHeader.trim(),
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 8),
              ),
            pw.SizedBox(height: 2),
            pw.Text(
              '${terminal.code} · ${terminal.name}',
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.Divider(thickness: 0.5),
            _kvRow('Receipt', sale.receiptNo),
            _kvRow(
              'Date',
              sale.soldAt
                  .toLocal()
                  .toIso8601String()
                  .substring(0, 19)
                  .replaceFirst('T', ' '),
            ),
            if (sale.customerName != null &&
                sale.customerName!.trim().isNotEmpty)
              _kvRow('Customer', sale.customerName!.trim()),
            pw.Divider(thickness: 0.5),
            for (final line in sale.lines) ...[
              _kvRow(
                '${line.inputQty}x ${productById[line.productId]?.name ?? line.productId}',
                GxFormatters.formatMinor(line.lineTotalMinor, symbol: sym),
              ),
              if (line.discountMinor > 0)
                _kvRow(
                  '  Discount',
                  '-${GxFormatters.formatMinor(line.discountMinor, symbol: sym)}',
                  fontSize: 7.5,
                ),
            ],
            pw.Divider(thickness: 0.5),
            _kvRow(
              'Subtotal',
              GxFormatters.formatMinor(
                sale.effectiveSubtotalMinor,
                symbol: sym,
              ),
            ),
            if (sale.discountMinor > 0)
              _kvRow(
                'Discount',
                '-${GxFormatters.formatMinor(sale.discountMinor, symbol: sym)}',
              ),
            if (sale.taxMinor > 0)
              _kvRow(
                sale.taxInclusive ? 'Tax (Incl.)' : 'Tax',
                GxFormatters.formatMinor(sale.taxMinor, symbol: sym),
              ),
            pw.SizedBox(height: 2),
            _kvRow(
              'TOTAL',
              GxFormatters.formatMinor(sale.totalMinor, symbol: sym),
              bold: true,
              fontSize: 10,
            ),
            pw.Divider(thickness: 0.5),
            if (sale.payments.isNotEmpty)
              for (final p in sale.payments)
                _kvRow(
                  p.method.label,
                  GxFormatters.formatMinor(p.amountMinor, symbol: sym),
                )
            else
              _kvRow(
                'Tendered',
                GxFormatters.formatMinor(
                  sale.tenderedMinor > 0 ? sale.tenderedMinor : sale.totalMinor,
                  symbol: sym,
                ),
              ),
            if (sale.changeMinor > 0)
              _kvRow(
                'Change Due',
                GxFormatters.formatMinor(sale.changeMinor, symbol: sym),
              ),
            pw.SizedBox(height: 8),
            pw.Center(
              child: pw.BarcodeWidget(
                barcode: pw.Barcode.code128(),
                data: sale.receiptNo,
                width: 56 * PdfPageFormat.mm,
                height: 11 * PdfPageFormat.mm,
                drawText: false,
              ),
            ),
            if (orgSettings.receiptFooter.trim().isNotEmpty) ...[
              pw.SizedBox(height: 6),
              pw.Text(
                orgSettings.receiptFooter.trim(),
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 8),
              ),
            ],
          ],
        ),
      ),
    );

    return doc.save();
  }

  /// Generates an A4 shift X-Report or Z-Report PDF document.
  static Future<Uint8List> buildShiftReportPdf({
    required PosShift shift,
    required PosTerminal terminal,
    required String orgName,
    required String currencySymbol,
    required int saleCount,
    required int grossSalesMinor,
    required int discountsMinor,
    required int taxMinor,
    required Map<PosPaymentMethod, int> totalsByMethod,
    required bool isZReport,
    pw.ThemeData? themeOverride,
  }) async {
    final theme = themeOverride ?? await loadFontTheme();
    final doc = pw.Document(theme: theme);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(
              '$orgName · ${isZReport ? 'Shift Z-Report (Closed)' : 'Shift X-Report (Mid-Shift)'}',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Terminal: ${terminal.code} (${terminal.name}) · Status: ${shift.status.wire.toUpperCase()}',
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.Text(
              'Opened: ${shift.openedAt.toLocal().toIso8601String().substring(0, 19).replaceFirst('T', ' ')}'
              '${shift.closedAt != null ? ' · Closed: ${shift.closedAt!.toLocal().toIso8601String().substring(0, 19).replaceFirst('T', ' ')}' : ''}',
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.Divider(height: 20),
            _kvRow('Sales Count', '$saleCount', fontSize: 10.5),
            _kvRow(
              'Gross Sales',
              GxFormatters.formatMinor(grossSalesMinor, symbol: currencySymbol),
              fontSize: 10.5,
            ),
            _kvRow(
              'Discounts',
              '-${GxFormatters.formatMinor(discountsMinor, symbol: currencySymbol)}',
              fontSize: 10.5,
            ),
            _kvRow(
              'Tax Collected',
              GxFormatters.formatMinor(taxMinor, symbol: currencySymbol),
              fontSize: 10.5,
            ),
            pw.Divider(height: 18),
            pw.Text(
              'Tender Breakdown',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            for (final method in PosPaymentMethod.values)
              if ((totalsByMethod[method] ?? 0) > 0)
                _kvRow(
                  method.label,
                  GxFormatters.formatMinor(
                    totalsByMethod[method]!,
                    symbol: currencySymbol,
                  ),
                  fontSize: 10.5,
                ),
            pw.Divider(height: 18),
            pw.Text(
              'Cash Drawer Reconciliation',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            _kvRow(
              'Opening Float',
              GxFormatters.formatMinor(
                shift.openingFloatMinor,
                symbol: currencySymbol,
              ),
              fontSize: 10.5,
            ),
            _kvRow(
              'Expected Drawer Cash',
              GxFormatters.formatMinor(
                shift.expectedCashMinor,
                symbol: currencySymbol,
              ),
              fontSize: 10.5,
              bold: true,
            ),
            if (shift.countedCashMinor != null) ...[
              _kvRow(
                'Counted Cash',
                GxFormatters.formatMinor(
                  shift.countedCashMinor!,
                  symbol: currencySymbol,
                ),
                fontSize: 10.5,
              ),
              _kvRow(
                'Cash Variance',
                GxFormatters.formatMinor(
                  shift.cashVarianceMinor ?? 0,
                  symbol: currencySymbol,
                ),
                fontSize: 10.5,
                bold: true,
              ),
            ],
          ],
        ),
      ),
    );

    return doc.save();
  }

  static pw.Widget _kvRow(
    String label,
    String value, {
    bool bold = false,
    double fontSize = 8.5,
  }) {
    final style = pw.TextStyle(
      fontSize: fontSize,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(child: pw.Text(label, style: style)),
          pw.SizedBox(width: 8),
          pw.Text(value, style: style),
        ],
      ),
    );
  }
}
