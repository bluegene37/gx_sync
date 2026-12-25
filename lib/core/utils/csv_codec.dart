// Gene - Dec, 25, 2026: pure-Dart RFC-4180 CSV encoder/decoder and catalog dry-run importer
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/ui/widgets/formatters.dart';

class CsvCodec {
  CsvCodec._();

  /// Encodes rows into RFC-4180 CSV text with CRLF line endings.
  static String encode(List<List<Object?>> rows) {
    final buf = StringBuffer();
    for (var r = 0; r < rows.length; r++) {
      final row = rows[r];
      for (var c = 0; c < row.length; c++) {
        if (c > 0) buf.write(',');
        buf.write(_escapeCell(row[c]?.toString() ?? ''));
      }
      if (r < rows.length - 1) buf.write('\r\n');
    }
    return buf.toString();
  }

  static String _escapeCell(String value) {
    final needsQuotes =
        value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuotes) return value;
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  /// Parses RFC-4180 CSV text (strips UTF-8 BOM if present, skips empty trailing lines).
  static List<List<String>> decode(String input) {
    var text = input;
    if (text.startsWith('\uFEFF')) {
      text = text.substring(1);
    }
    if (text.trim().isEmpty) return const [];

    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          field.write(ch);
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
        } else if (ch == ',') {
          row.add(field.toString());
          field.clear();
        } else if (ch == '\r') {
          if (i + 1 < text.length && text[i + 1] == '\n') {
            i++;
          }
          row.add(field.toString());
          field.clear();
          rows.add(row);
          row = <String>[];
        } else if (ch == '\n') {
          row.add(field.toString());
          field.clear();
          rows.add(row);
          row = <String>[];
        } else {
          field.write(ch);
        }
      }
    }

    if (field.isNotEmpty || row.isNotEmpty) {
      row.add(field.toString());
      rows.add(row);
    }

    return rows.where((r) => r.any((cell) => cell.trim().isNotEmpty)).toList();
  }
}

class CatalogCsvRowDraft {
  const CatalogCsvRowDraft({
    required this.lineNumber,
    required this.sku,
    required this.name,
    required this.baseUom,
    required this.costMinor,
    required this.priceMinor,
    this.barcode,
    this.categoryCode,
    this.reorderPointBase = 0,
    this.reorderQtyBase = 0,
    this.trackLots = false,
    this.openingQtyBase = 0,
  });

  final int lineNumber;
  final String sku;
  final String name;
  final String baseUom;
  final int costMinor;
  final int priceMinor;
  final String? barcode;
  final String? categoryCode;
  final int reorderPointBase;
  final int reorderQtyBase;
  final bool trackLots;
  final int openingQtyBase;
}

class CatalogCsvValidationResult {
  const CatalogCsvValidationResult({
    required this.validRows,
    required this.errors,
  });

  final List<CatalogCsvRowDraft> validRows;
  final List<String> errors;

  bool get hasErrors => errors.isNotEmpty;
}

class CatalogCsvHelper {
  CatalogCsvHelper._();

  static const headers = [
    'sku',
    'name',
    'base_uom',
    'cost',
    'price',
    'barcode',
    'category_code',
    'reorder_point',
    'reorder_qty',
    'track_lots',
    'opening_qty',
  ];

  static String exportProductsCsv(
    List<Product> products, {
    Map<String, ProductCategory> categoryById = const {},
    Map<String, List<ProductBarcode>> barcodesByProductId = const {},
  }) {
    final rows = <List<Object?>>[headers];
    for (final p in products) {
      final firstBarcode =
          barcodesByProductId[p.id]?.firstOrNull?.barcode ?? '';
      final catCode = p.categoryId != null
          ? (categoryById[p.categoryId]?.code ?? '')
          : '';
      rows.add([
        p.sku,
        p.name,
        p.baseUom,
        (p.costMinor / 100).toStringAsFixed(2),
        (p.priceMinor / 100).toStringAsFixed(2),
        firstBarcode,
        catCode,
        p.reorderPointBase,
        p.reorderQtyBase,
        p.trackLots ? 'true' : 'false',
        0,
      ]);
    }
    return CsvCodec.encode(rows);
  }

  static CatalogCsvValidationResult parseCatalogCsv(
    String csvText, {
    Set<String> existingSkus = const {},
  }) {
    final rawRows = CsvCodec.decode(csvText);
    if (rawRows.isEmpty) {
      return const CatalogCsvValidationResult(
        validRows: [],
        errors: ['CSV is empty.'],
      );
    }

    final headerMap = <String, int>{};
    final firstRow = rawRows.first;
    for (var i = 0; i < firstRow.length; i++) {
      headerMap[firstRow[i].trim().toLowerCase()] = i;
    }

    if (!headerMap.containsKey('sku') || !headerMap.containsKey('name')) {
      return const CatalogCsvValidationResult(
        validRows: [],
        errors: ['Header row must include at least "sku" and "name" columns.'],
      );
    }

    String cell(List<String> r, String key) {
      final idx = headerMap[key];
      if (idx == null || idx >= r.length) return '';
      return r[idx].trim();
    }

    final valid = <CatalogCsvRowDraft>[];
    final errors = <String>[];
    final seenSkus = <String>{
      for (final s in existingSkus) s.trim().toUpperCase(),
    };

    for (var i = 1; i < rawRows.length; i++) {
      final lineNo = i + 1;
      final r = rawRows[i];
      final sku = cell(r, 'sku').toUpperCase();
      final name = cell(r, 'name');
      final baseUom = cell(r, 'base_uom').isEmpty ? 'pcs' : cell(r, 'base_uom');
      final costRaw = cell(r, 'cost');
      final priceRaw = cell(r, 'price');
      final barcode = cell(r, 'barcode');
      final catCode = cell(r, 'category_code').toUpperCase();
      final reorderPtRaw = cell(r, 'reorder_point');
      final reorderQtyRaw = cell(r, 'reorder_qty');
      final trackLotsRaw = cell(r, 'track_lots').toLowerCase();
      final openingRaw = cell(r, 'opening_qty');

      if (sku.isEmpty) {
        errors.add('Row $lineNo: SKU is required.');
        continue;
      }
      if (!seenSkus.add(sku)) {
        errors.add('Row $lineNo: Duplicate SKU "$sku".');
        continue;
      }
      if (name.isEmpty) {
        errors.add('Row $lineNo ($sku): Product name is required.');
        continue;
      }

      final costMinor = costRaw.isEmpty ? 0 : GxFormatters.parseMinor(costRaw);
      final priceMinor = priceRaw.isEmpty
          ? 0
          : GxFormatters.parseMinor(priceRaw);
      if (costMinor == null || costMinor < 0) {
        errors.add('Row $lineNo ($sku): Invalid cost "$costRaw".');
        continue;
      }
      if (priceMinor == null || priceMinor < 0) {
        errors.add('Row $lineNo ($sku): Invalid price "$priceRaw".');
        continue;
      }

      final reorderPoint = reorderPtRaw.isEmpty
          ? 0
          : (int.tryParse(reorderPtRaw) ?? -1);
      final reorderQty = reorderQtyRaw.isEmpty
          ? 0
          : (int.tryParse(reorderQtyRaw) ?? -1);
      final openingQty = openingRaw.isEmpty
          ? 0
          : (int.tryParse(openingRaw) ?? -1);
      if (reorderPoint < 0 || reorderQty < 0 || openingQty < 0) {
        errors.add(
          'Row $lineNo ($sku): reorder_point, reorder_qty, and opening_qty must be >= 0.',
        );
        continue;
      }

      final trackLots =
          trackLotsRaw == 'true' ||
          trackLotsRaw == '1' ||
          trackLotsRaw == 'yes';

      valid.add(
        CatalogCsvRowDraft(
          lineNumber: lineNo,
          sku: sku,
          name: name,
          baseUom: baseUom,
          costMinor: costMinor,
          priceMinor: priceMinor,
          barcode: barcode.isEmpty ? null : barcode,
          categoryCode: catCode.isEmpty ? null : catCode,
          reorderPointBase: reorderPoint,
          reorderQtyBase: reorderQty,
          trackLots: trackLots,
          openingQtyBase: openingQty,
        ),
      );
    }

    return CatalogCsvValidationResult(validRows: valid, errors: errors);
  }
}
