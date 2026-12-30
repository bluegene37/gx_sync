// Gene - Dec, 25, 2026: pure-Dart executive CSV and offline PDF report exporter for valuation and sales analytics
import 'dart:typed_data';

import 'package:genexync/core/models/analytics_models.dart';
// Gene - Dec, 30, 2026: import AP & warehouse models for intelligence and AP aging exports
import 'package:genexync/core/models/ap_audit_models.dart';
import 'package:genexync/core/models/warehouse_ops.dart';
import 'package:genexync/core/services/receipt_pdf_service.dart';
import 'package:genexync/core/utils/csv_codec.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class ReportExportService {
  ReportExportService._();

  static String exportValuationCsv(
    InventoryValuationSummary summary, {
    required String currencySymbol,
  }) {
    final rows = <List<String>>[
      ['Section', 'Name', 'Code', 'Units (Base)', 'Cost Value'],
      for (final n in summary.byNode)
        [
          'Node',
          n.nodeName,
          n.nodeCode,
          '${n.unitsBase}',
          GxFormatters.formatMinor(n.totalValueMinor, symbol: currencySymbol),
        ],
      for (final c in summary.byCategory)
        [
          'Category',
          c.categoryName,
          '',
          '${c.unitsBase}',
          GxFormatters.formatMinor(c.totalValueMinor, symbol: currencySymbol),
        ],
    ];
    return CsvCodec.encode(rows);
  }

  static String exportTopProductsCsv(
    List<TopProductMetric> products, {
    required String currencySymbol,
  }) {
    final rows = <List<String>>[
      [
        'SKU',
        'Product',
        'Units Sold',
        'Revenue',
        'COGS',
        'Gross Profit',
        'Margin %',
      ],
      for (final p in products)
        [
          p.sku,
          p.productName,
          '${p.unitsSoldBase}',
          GxFormatters.formatMinor(p.revenueMinor, symbol: currencySymbol),
          GxFormatters.formatMinor(p.cogsMinor, symbol: currencySymbol),
          GxFormatters.formatMinor(p.grossProfitMinor, symbol: currencySymbol),
          '${(p.marginBps / 100).toStringAsFixed(2)}%',
        ],
    ];
    return CsvCodec.encode(rows);
  }

  static Future<Uint8List> buildExecutiveReportPdf({
    required String orgName,
    required String currencySymbol,
    required int periodDays,
    required InventoryValuationSummary valuation,
    required SalesAnalyticsReport sales,
    required List<TopProductMetric> topProducts,
    required ShrinkageSummary shrinkage,
    pw.ThemeData? themeOverride,
  }) async {
    final theme = themeOverride ?? await ReceiptPdfService.loadFontTheme();
    final doc = pw.Document(theme: theme);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Text(
            '$orgName · Executive Inventory & Margin Report',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Period: Last $periodDays days · Generated ${DateTime.now().toLocal().toIso8601String().substring(0, 16).replaceFirst('T', ' ')}',
            style: const pw.TextStyle(fontSize: 9.5),
          ),
          pw.Divider(height: 20),
          pw.Text(
            'Key Metrics',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['Metric', 'Value'],
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9.5,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            data: [
              [
                'Total Inventory Valuation (Moving Avg Cost)',
                '${GxFormatters.formatMinor(valuation.totalCostValueMinor, symbol: currencySymbol)} (${valuation.totalUnitsBase} base units)',
              ],
              [
                'Retail Value / Unrealized Margin',
                '${GxFormatters.formatMinor(valuation.totalRetailValueMinor, symbol: currencySymbol)} / ${GxFormatters.formatMinor(valuation.unrealizedMarginMinor, symbol: currencySymbol)}',
              ],
              [
                'Gross Sales Revenue (${sales.orderCount} orders)',
                GxFormatters.formatMinor(
                  sales.revenueMinor,
                  symbol: currencySymbol,
                ),
              ],
              [
                'COGS & Gross Profit (${(sales.grossMarginBps / 100).toStringAsFixed(1)}% margin)',
                'COGS ${GxFormatters.formatMinor(sales.cogsMinor, symbol: currencySymbol)} · Profit ${GxFormatters.formatMinor(sales.grossProfitMinor, symbol: currencySymbol)}',
              ],
              [
                'Shrinkage & Discrepancies (${shrinkage.eventCount} events)',
                '${shrinkage.lostUnitsBase} base units (${GxFormatters.formatMinor(shrinkage.lostCostMinor, symbol: currencySymbol)})',
              ],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Inventory Value by Node',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['Node', 'Code', 'Units (Base)', 'Valuation'],
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9.5,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            data: [
              for (final n in valuation.byNode)
                [
                  n.nodeName,
                  n.nodeCode,
                  '${n.unitsBase}',
                  GxFormatters.formatMinor(
                    n.totalValueMinor,
                    symbol: currencySymbol,
                  ),
                ],
            ],
          ),
          if (topProducts.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            pw.Text(
              'Top Performing SKUs',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: const [
                'SKU',
                'Product',
                'Units',
                'Revenue',
                'Profit',
                'Margin',
              ],
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 9.5,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              data: [
                for (final p in topProducts)
                  [
                    p.sku,
                    p.productName,
                    '${p.unitsSoldBase}',
                    GxFormatters.formatMinor(
                      p.revenueMinor,
                      symbol: currencySymbol,
                    ),
                    GxFormatters.formatMinor(
                      p.grossProfitMinor,
                      symbol: currencySymbol,
                    ),
                    '${(p.marginBps / 100).toStringAsFixed(1)}%',
                  ],
              ],
            ),
          ],
        ],
      ),
    );
    return doc.save();
  }

  // Gene - Dec, 30, 2026: Milestone 11 ABC intelligence CSV and AP Aging CSV/PDF exports
  static String exportIntelligenceCsv(
    List<SkuIntelligenceMetric> metrics, {
    required String currencySymbol,
  }) {
    final rows = <List<String>>[
      [
        'SKU',
        'Product',
        'ABC Class',
        'On Hand (Base)',
        'Sold (Base)',
        'Revenue',
        'COGS',
        'Gross Profit',
        'Cum Profit %',
        'Daily Velocity',
        'Days of Supply',
        'Dead Stock',
      ],
      for (final m in metrics)
        [
          m.sku,
          m.productName,
          m.abcClass.wire,
          '${m.onHandBase}',
          '${m.soldBase}',
          GxFormatters.formatMinor(m.revenueMinor, symbol: currencySymbol),
          GxFormatters.formatMinor(m.cogsMinor, symbol: currencySymbol),
          GxFormatters.formatMinor(m.grossProfitMinor, symbol: currencySymbol),
          '${(m.cumulativeProfitBps / 100).toStringAsFixed(2)}%',
          (m.dailyVelocityMilli / 1000).toStringAsFixed(2),
          m.daysOfSupply?.toString() ?? 'N/A',
          m.isDeadStock ? 'Yes' : 'No',
        ],
    ];
    return CsvCodec.encode(rows);
  }

  static String exportApAgingCsv(
    List<SupplierInvoice> invoices,
    Map<String, Supplier> supplierById, {
    required String currencySymbol,
    DateTime? now,
  }) {
    final ref = (now ?? DateTime.now()).toUtc();
    final rows = <List<String>>[
      [
        'Invoice No',
        'Supplier',
        'Status',
        'Issued',
        'Due',
        'Aging Bucket',
        'Total',
        'Paid',
        'Balance Due',
        '3-Way Variance',
      ],
      for (final inv in invoices)
        () {
          final due = inv.dueAt?.toUtc();
          String bucket;
          if (!inv.isPayable) {
            bucket = 'Settled';
          } else if (due == null || !due.isBefore(ref)) {
            bucket = 'Current';
          } else {
            final days = ref.difference(due).inDays;
            if (days <= 0) {
              bucket = 'Current';
            } else if (days <= 30) {
              bucket = '1-30d Overdue';
            } else if (days <= 60) {
              bucket = '31-60d Overdue';
            } else {
              bucket = '60d+ Overdue';
            }
          }
          return [
            inv.invoiceNo,
            supplierById[inv.supplierId]?.name ?? inv.supplierId,
            inv.status.label,
            inv.issuedAt.toLocal().toIso8601String().substring(0, 10),
            inv.dueAt?.toLocal().toIso8601String().substring(0, 10) ?? '-',
            bucket,
            GxFormatters.formatMinor(inv.totalMinor, symbol: currencySymbol),
            GxFormatters.formatMinor(inv.paidMinor, symbol: currencySymbol),
            GxFormatters.formatMinor(
              inv.balanceDueMinor,
              symbol: currencySymbol,
            ),
            GxFormatters.formatMinor(
              inv.matchVarianceMinor,
              symbol: currencySymbol,
            ),
          ];
        }(),
    ];
    return CsvCodec.encode(rows);
  }

  static Future<Uint8List> buildApAgingPdf({
    required String orgName,
    required String currencySymbol,
    required ApAgingSummary aging,
    required List<SupplierInvoice> invoices,
    required Map<String, Supplier> supplierById,
    pw.ThemeData? themeOverride,
  }) async {
    final theme = themeOverride ?? await ReceiptPdfService.loadFontTheme();
    final doc = pw.Document(theme: theme);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Text(
            '$orgName · Accounts Payable & Aging Report',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Generated ${DateTime.now().toLocal().toIso8601String().substring(0, 16).replaceFirst('T', ' ')}',
            style: const pw.TextStyle(fontSize: 9.5),
          ),
          pw.Divider(height: 20),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Current',
              '1-30d',
              '31-60d',
              '60d+',
              'Total Outstanding',
            ],
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9.5,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            data: [
              [
                GxFormatters.formatMinor(
                  aging.currentMinor,
                  symbol: currencySymbol,
                ),
                GxFormatters.formatMinor(
                  aging.days1To30Minor,
                  symbol: currencySymbol,
                ),
                GxFormatters.formatMinor(
                  aging.days31To60Minor,
                  symbol: currencySymbol,
                ),
                GxFormatters.formatMinor(
                  aging.days60PlusMinor,
                  symbol: currencySymbol,
                ),
                GxFormatters.formatMinor(
                  aging.totalOutstandingMinor,
                  symbol: currencySymbol,
                ),
              ],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Invoice',
              'Supplier',
              'Status',
              'Due',
              'Total',
              'Balance',
              'Variance',
            ],
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            data: [
              for (final inv in invoices)
                [
                  inv.invoiceNo,
                  supplierById[inv.supplierId]?.name ?? inv.supplierId,
                  inv.status.label,
                  inv.dueAt?.toLocal().toIso8601String().substring(0, 10) ??
                      '-',
                  GxFormatters.formatMinor(
                    inv.totalMinor,
                    symbol: currencySymbol,
                  ),
                  GxFormatters.formatMinor(
                    inv.balanceDueMinor,
                    symbol: currencySymbol,
                  ),
                  GxFormatters.formatMinor(
                    inv.matchVarianceMinor,
                    symbol: currencySymbol,
                  ),
                ],
            ],
          ),
        ],
      ),
    );
    return doc.save();
  }
}
