// Gene - Dec, 25, 2026: pure-Dart ESC/POS 58mm and 80mm thermal receipt byte encoder and text preview
import 'dart:convert';
import 'dart:typed_data';

import 'package:genexync/core/models/org_settings.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/ui/widgets/formatters.dart';

enum ThermalPaperWidth {
  mm58(32),
  mm80(48);

  const ThermalPaperWidth(this.columns);
  final int columns;
}

class EscPosEncoder {
  EscPosEncoder._();

  static const _escInit = [0x1B, 0x40];
  static const _alignLeft = [0x1B, 0x61, 0x00];
  static const _alignCenter = [0x1B, 0x61, 0x01];
  static const _boldOn = [0x1B, 0x45, 0x01];
  static const _boldOff = [0x1B, 0x45, 0x00];
  static const _partialCut = [0x1D, 0x56, 0x42, 0x00];

  static String _leftRight(String left, String right, int cols) {
    final space = cols - left.length - right.length;
    if (space >= 1) {
      return '$left${' ' * space}$right';
    }
    final maxLeft = (cols - right.length - 1).clamp(1, cols);
    final truncated = left.length > maxLeft ? left.substring(0, maxLeft) : left;
    return '$truncated $right';
  }

  static String _center(String text, int cols) {
    if (text.length >= cols) return text.substring(0, cols);
    final pad = (cols - text.length) ~/ 2;
    return '${' ' * pad}$text';
  }

  /// Generates monospaced plain-text preview matching thermal column width.
  static String renderReceiptText({
    required PosSale sale,
    required PosTerminal terminal,
    required OrgSettings orgSettings,
    required String orgName,
    required Map<String, Product> productById,
    ThermalPaperWidth width = ThermalPaperWidth.mm80,
  }) {
    final cols = width.columns;
    final hr = '-' * cols;
    final sym = orgSettings.currencySymbol;
    final buf = StringBuffer();

    buf.writeln(_center(orgName, cols));
    if (orgSettings.receiptHeader.trim().isNotEmpty) {
      for (final line in orgSettings.receiptHeader.trim().split('\n')) {
        buf.writeln(_center(line.trim(), cols));
      }
    }
    buf.writeln(_center('${terminal.code} - ${terminal.name}', cols));
    buf.writeln(hr);
    buf.writeln(_leftRight('Receipt:', sale.receiptNo, cols));
    buf.writeln(
      _leftRight(
        'Date:',
        sale.soldAt
            .toLocal()
            .toIso8601String()
            .substring(0, 19)
            .replaceFirst('T', ' '),
        cols,
      ),
    );
    if (sale.customerName != null && sale.customerName!.trim().isNotEmpty) {
      buf.writeln(_leftRight('Customer:', sale.customerName!.trim(), cols));
    }
    buf.writeln(hr);

    for (final line in sale.lines) {
      final prod = productById[line.productId];
      final title = '${line.inputQty}x ${prod?.name ?? line.productId}';
      final price = GxFormatters.formatMinor(line.lineTotalMinor, symbol: sym);
      buf.writeln(_leftRight(title, price, cols));
      if (line.discountMinor > 0) {
        buf.writeln(
          _leftRight(
            '  Line Discount',
            '-${GxFormatters.formatMinor(line.discountMinor, symbol: sym)}',
            cols,
          ),
        );
      }
    }

    buf.writeln(hr);
    buf.writeln(
      _leftRight(
        'Subtotal',
        GxFormatters.formatMinor(sale.effectiveSubtotalMinor, symbol: sym),
        cols,
      ),
    );
    if (sale.discountMinor > 0) {
      buf.writeln(
        _leftRight(
          'Discount',
          '-${GxFormatters.formatMinor(sale.discountMinor, symbol: sym)}',
          cols,
        ),
      );
    }
    if (sale.taxMinor > 0) {
      buf.writeln(
        _leftRight(
          sale.taxInclusive ? 'Tax (Incl.)' : 'Tax',
          GxFormatters.formatMinor(sale.taxMinor, symbol: sym),
          cols,
        ),
      );
    }
    buf.writeln(
      _leftRight(
        'TOTAL',
        GxFormatters.formatMinor(sale.totalMinor, symbol: sym),
        cols,
      ),
    );
    buf.writeln(hr);

    if (sale.payments.isNotEmpty) {
      for (final p in sale.payments) {
        buf.writeln(
          _leftRight(
            p.method.label,
            GxFormatters.formatMinor(p.amountMinor, symbol: sym),
            cols,
          ),
        );
      }
    } else {
      buf.writeln(
        _leftRight(
          'Tendered',
          GxFormatters.formatMinor(
            sale.tenderedMinor > 0 ? sale.tenderedMinor : sale.totalMinor,
            symbol: sym,
          ),
          cols,
        ),
      );
    }
    if (sale.changeMinor > 0) {
      buf.writeln(
        _leftRight(
          'Change Due',
          GxFormatters.formatMinor(sale.changeMinor, symbol: sym),
          cols,
        ),
      );
    }

    if (orgSettings.receiptFooter.trim().isNotEmpty) {
      buf.writeln(hr);
      for (final line in orgSettings.receiptFooter.trim().split('\n')) {
        buf.writeln(_center(line.trim(), cols));
      }
    }
    return buf.toString();
  }

  // Gene - Dec, 30, 2026: ESC p cash drawer kick pulse for pin 0 or pin 1
  static Uint8List cashDrawerKickBytes({int pin = 0}) =>
      Uint8List.fromList([0x1B, 0x70, pin == 1 ? 0x01 : 0x00, 0x19, 0xFA]);

  // Gene - Dec, 30, 2026: test print payload with optional drawer kick
  static Uint8List encodeTestPrintBytes({
    ThermalPaperWidth width = ThermalPaperWidth.mm80,
    String title = 'GENEXYNC PRINTER TEST',
    bool appendCashDrawerKick = false,
  }) {
    final cols = width.columns;
    final hr = '-' * cols;
    final bytes = BytesBuilder();
    bytes.add(_escInit);
    bytes.add(_alignCenter);
    bytes.add(_boldOn);
    bytes.add(utf8.encode('$title\n'));
    bytes.add(_boldOff);
    bytes.add(_alignLeft);
    bytes.add(utf8.encode('$hr\n'));
    bytes.add(
      utf8.encode(
        'Width: ${width == ThermalPaperWidth.mm58 ? '58mm' : '80mm'} ($cols cols)\n',
      ),
    );
    bytes.add(
      utf8.encode(
        'Time:  ${DateTime.now().toLocal().toIso8601String().substring(0, 19)}\n',
      ),
    );
    bytes.add(utf8.encode('$hr\n\n\n'));
    bytes.add(_partialCut);
    if (appendCashDrawerKick) {
      bytes.add(cashDrawerKickBytes());
    }
    return bytes.toBytes();
  }

  // Gene - Dec, 30, 2026: add optional cash drawer kick pulse after receipt cut
  /// Encodes standard ESC/POS printer bytes ready to send over USB, LAN, or Bluetooth SPP.
  static Uint8List encodeReceiptBytes({
    required PosSale sale,
    required PosTerminal terminal,
    required OrgSettings orgSettings,
    required String orgName,
    required Map<String, Product> productById,
    ThermalPaperWidth width = ThermalPaperWidth.mm80,
    bool appendCashDrawerKick = false,
  }) {
    final text = renderReceiptText(
      sale: sale,
      terminal: terminal,
      orgSettings: orgSettings,
      orgName: orgName,
      productById: productById,
      width: width,
    );
    final bytes = BytesBuilder();
    bytes.add(_escInit);
    bytes.add(_alignCenter);
    bytes.add(_boldOn);
    bytes.add(utf8.encode('$orgName\n'));
    bytes.add(_boldOff);
    bytes.add(_alignLeft);
    bytes.add(utf8.encode(text));
    bytes.add(utf8.encode('\n\n\n'));
    bytes.add(_partialCut);
    if (appendCashDrawerKick) {
      bytes.add(cashDrawerKickBytes());
    }
    return bytes.toBytes();
  }
  // /// Encodes standard ESC/POS printer bytes ready to send over USB, LAN, or Bluetooth SPP.
  // static Uint8List encodeReceiptBytes({
  //   required PosSale sale,
  //   required PosTerminal terminal,
  //   required OrgSettings orgSettings,
  //   required String orgName,
  //   required Map<String, Product> productById,
  //   ThermalPaperWidth width = ThermalPaperWidth.mm80,
  // }) {
  //   final text = renderReceiptText(
  //     sale: sale,
  //     terminal: terminal,
  //     orgSettings: orgSettings,
  //     orgName: orgName,
  //     productById: productById,
  //     width: width,
  //   );
  //   final bytes = BytesBuilder();
  //   bytes.add(_escInit);
  //   bytes.add(_alignCenter);
  //   bytes.add(_boldOn);
  //   bytes.add(utf8.encode('$orgName\n'));
  //   bytes.add(_boldOff);
  //   bytes.add(_alignLeft);
  //   bytes.add(utf8.encode(text));
  //   bytes.add(utf8.encode('\n\n\n'));
  //   bytes.add(_partialCut);
  //   return bytes.toBytes();
  // }

  /// Renders a shift X-Report (mid-shift) or Z-Report (end-of-shift) thermal summary.
  static String renderShiftReportText({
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
    ThermalPaperWidth width = ThermalPaperWidth.mm80,
  }) {
    final cols = width.columns;
    final hr = '-' * cols;
    final buf = StringBuffer();
    buf.writeln(_center(orgName, cols));
    buf.writeln(
      _center(
        isZReport ? '*** Z-REPORT (CLOSE) ***' : '*** X-REPORT (MID-SHIFT) ***',
        cols,
      ),
    );
    buf.writeln(_center('${terminal.code} - ${terminal.name}', cols));
    buf.writeln(hr);
    buf.writeln(
      _leftRight('Shift Status:', shift.status.wire.toUpperCase(), cols),
    );
    buf.writeln(
      _leftRight(
        'Opened:',
        shift.openedAt
            .toLocal()
            .toIso8601String()
            .substring(0, 19)
            .replaceFirst('T', ' '),
        cols,
      ),
    );
    if (shift.closedAt != null) {
      buf.writeln(
        _leftRight(
          'Closed:',
          shift.closedAt!
              .toLocal()
              .toIso8601String()
              .substring(0, 19)
              .replaceFirst('T', ' '),
          cols,
        ),
      );
    }
    buf.writeln(hr);
    buf.writeln(_leftRight('Sales Count', '$saleCount', cols));
    buf.writeln(
      _leftRight(
        'Gross Sales',
        GxFormatters.formatMinor(grossSalesMinor, symbol: currencySymbol),
        cols,
      ),
    );
    buf.writeln(
      _leftRight(
        'Discounts',
        '-${GxFormatters.formatMinor(discountsMinor, symbol: currencySymbol)}',
        cols,
      ),
    );
    buf.writeln(
      _leftRight(
        'Tax Collected',
        GxFormatters.formatMinor(taxMinor, symbol: currencySymbol),
        cols,
      ),
    );
    buf.writeln(hr);
    for (final method in PosPaymentMethod.values) {
      final amt = totalsByMethod[method] ?? 0;
      if (amt > 0) {
        buf.writeln(
          _leftRight(
            method.label,
            GxFormatters.formatMinor(amt, symbol: currencySymbol),
            cols,
          ),
        );
      }
    }
    buf.writeln(hr);
    buf.writeln(
      _leftRight(
        'Opening Float',
        GxFormatters.formatMinor(
          shift.openingFloatMinor,
          symbol: currencySymbol,
        ),
        cols,
      ),
    );
    final netCashMoves = shift.cashMovements.fold<int>(
      0,
      (s, m) => s + m.signedCashDeltaMinor,
    );
    buf.writeln(
      _leftRight(
        'Cash In/Out Net',
        GxFormatters.formatMinor(netCashMoves, symbol: currencySymbol),
        cols,
      ),
    );
    buf.writeln(
      _leftRight(
        'Expected Cash',
        GxFormatters.formatMinor(
          shift.expectedCashMinor,
          symbol: currencySymbol,
        ),
        cols,
      ),
    );
    if (shift.countedCashMinor != null) {
      buf.writeln(
        _leftRight(
          'Counted Cash',
          GxFormatters.formatMinor(
            shift.countedCashMinor!,
            symbol: currencySymbol,
          ),
          cols,
        ),
      );
      buf.writeln(
        _leftRight(
          'Cash Variance',
          GxFormatters.formatMinor(
            shift.cashVarianceMinor ?? 0,
            symbol: currencySymbol,
          ),
          cols,
        ),
      );
    }
    return buf.toString();
  }
}
