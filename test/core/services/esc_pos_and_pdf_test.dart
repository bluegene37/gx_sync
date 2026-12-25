import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/core/models/org_settings.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/services/esc_pos_encoder.dart';
import 'package:genexync/core/services/receipt_pdf_service.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  final sampleProduct = Product(
    id: 'prod-1',
    orgId: 'org-1',
    sku: 'WATER-500',
    name: 'Spring Water 500ml',
    baseUom: 'bottle',
    costMinor: 60,
    priceMinor: 150,
    isActive: true,
    syncSeq: 1,
  );
  final sampleTerminal = PosTerminal(
    id: 'term-1',
    orgId: 'org-1',
    locationNodeId: 'loc-1',
    stockNodeId: 'loc-1',
    code: 'POS-01',
    name: 'Front Register',
    isActive: true,
    syncSeq: 1,
  );
  final sampleSettings = OrgSettings(
    orgId: 'org-1',
    currencyCode: 'USD',
    currencySymbol: r'$',
    defaultTaxRateBps: 800,
    taxInclusive: false,
    receiptHeader: 'Thank you for shopping',
    receiptFooter: 'No returns after 30 days',
    syncSeq: 1,
  );
  final sampleSale = PosSale(
    id: 'sale-1',
    orgId: 'org-1',
    posTerminalId: 'term-1',
    locationNodeId: 'loc-1',
    stockNodeId: 'loc-1',
    receiptNo: 'RCP-20261225-001',
    totalMinor: 3110,
    subtotalMinor: 3200,
    discountMinor: 320,
    taxMinor: 230,
    taxInclusive: false,
    tenderedMinor: 4000,
    changeMinor: 890,
    customerName: 'Alex Rivera',
    status: PosSaleStatus.completed,
    idempotencyKey: 'idem-sale-1',
    soldAt: DateTime.utc(2026, 12, 25, 14, 30),
    lines: const [
      PosSaleLine(
        productId: 'prod-1',
        inputQty: 1,
        qtyBase: 24,
        unitPriceMinor: 3200,
        lineTotalMinor: 3200,
        discountMinor: 320,
        taxMinor: 230,
      ),
    ],
    payments: const [
      PosSalePayment(method: PosPaymentMethod.cash, amountMinor: 2000),
      PosSalePayment(
        method: PosPaymentMethod.card,
        amountMinor: 2000,
        referenceNo: 'AUTH-991',
      ),
    ],
  );

  group('EscPosEncoder & ReceiptPdfService', () {
    test('renders 58mm & 80mm thermal text and ESC/POS binary bytes', () {
      final text80 = EscPosEncoder.renderReceiptText(
        sale: sampleSale,
        terminal: sampleTerminal,
        orgSettings: sampleSettings,
        orgName: 'Genexync Demo Corp',
        productById: {'prod-1': sampleProduct},
        width: ThermalPaperWidth.mm80,
      );
      expect(text80, contains('RCP-20261225-001'));
      expect(text80, contains('Alex Rivera'));
      expect(text80, contains(r'$31.10'));
      expect(text80, contains(r'$8.90'));
      expect(text80, contains('Card'));

      final text58 = EscPosEncoder.renderReceiptText(
        sale: sampleSale,
        terminal: sampleTerminal,
        orgSettings: sampleSettings,
        orgName: 'Genexync Demo Corp',
        productById: {'prod-1': sampleProduct},
        width: ThermalPaperWidth.mm58,
      );
      expect(text58, contains('RCP-20261225-001'));

      final bytes = EscPosEncoder.encodeReceiptBytes(
        sale: sampleSale,
        terminal: sampleTerminal,
        orgSettings: sampleSettings,
        orgName: 'Genexync Demo Corp',
        productById: {'prod-1': sampleProduct},
      );
      // Starts with ESC @ (0x1B 0x40) and ends with GS V B 0 partial cut
      expect(bytes[0], 0x1B);
      expect(bytes[1], 0x40);
      expect(bytes.sublist(bytes.length - 4), [0x1D, 0x56, 0x42, 0x00]);
    });

    test(
      'generates valid PDF bytes for thermal receipt and A4 Z-report',
      () async {
        final receiptPdf = await ReceiptPdfService.buildReceiptPdf(
          sale: sampleSale,
          terminal: sampleTerminal,
          orgSettings: sampleSettings,
          orgName: 'Genexync Demo Corp',
          productById: {'prod-1': sampleProduct},
          themeOverride: pw.ThemeData.base(),
        );
        expect(receiptPdf.length, greaterThan(500));
        expect(ascii.decode(receiptPdf.sublist(0, 5)), '%PDF-');

        final shift = PosShift(
          id: 'shift-1',
          orgId: 'org-1',
          posTerminalId: 'term-1',
          status: PosShiftStatus.closed,
          openingFloatMinor: 10000,
          expectedCashMinor: 11110,
          countedCashMinor: 11000,
          cashVarianceMinor: -110,
          openedAt: DateTime.utc(2026, 12, 25, 8, 0),
          closedAt: DateTime.utc(2026, 12, 25, 16, 0),
          cashMovements: [
            PosShiftCashMovement(
              id: 'cm-1',
              orgId: 'org-1',
              shiftId: 'shift-1',
              movementType: CashMovementType.safeDrop,
              amountMinor: 5000,
              reason: 'Midday drop',
              occurredAt: DateTime.utc(2026, 12, 25, 12, 0),
            ),
          ],
        );

        final shiftText = EscPosEncoder.renderShiftReportText(
          shift: shift,
          terminal: sampleTerminal,
          orgName: 'Genexync Demo Corp',
          currencySymbol: r'$',
          saleCount: 1,
          grossSalesMinor: 3110,
          discountsMinor: 320,
          taxMinor: 230,
          totalsByMethod: const {
            PosPaymentMethod.cash: 1110,
            PosPaymentMethod.card: 2000,
          },
          isZReport: true,
        );
        expect(shiftText, contains('Z-REPORT'));
        expect(shiftText, contains('Expected Cash'));
        expect(shiftText, contains('Cash Variance'));

        final shiftPdf = await ReceiptPdfService.buildShiftReportPdf(
          shift: shift,
          terminal: sampleTerminal,
          orgName: 'Genexync Demo Corp',
          currencySymbol: r'$',
          saleCount: 1,
          grossSalesMinor: 3110,
          discountsMinor: 320,
          taxMinor: 230,
          totalsByMethod: const {
            PosPaymentMethod.cash: 1110,
            PosPaymentMethod.card: 2000,
          },
          isZReport: true,
          themeOverride: pw.ThemeData.base(),
        );
        expect(shiftPdf.length, greaterThan(500));
        expect(ascii.decode(shiftPdf.sublist(0, 5)), '%PDF-');
      },
    );
  });
}
