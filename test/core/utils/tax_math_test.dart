import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/core/utils/tax_math.dart';

void main() {
  group('TaxMath', () {
    test('exclusive tax uses exact integer half-up rounding', () {
      // $10.00 @ 8.00% = $0.80
      expect(
        TaxMath.computeTaxMinor(
          amountMinor: 1000,
          taxRateBps: 800,
          taxInclusive: false,
        ),
        80,
      );
      // $1.05 @ 8.25% = 8.6625 cents -> rounds half-up to 9
      expect(
        TaxMath.computeTaxMinor(
          amountMinor: 105,
          taxRateBps: 825,
          taxInclusive: false,
        ),
        9,
      );
      // Exact half boundary: 100 * 50 / 10000 = 0.5 -> rounds half-up to 1
      expect(
        TaxMath.computeTaxMinor(
          amountMinor: 100,
          taxRateBps: 50,
          taxInclusive: false,
        ),
        1,
      );
    });

    test(
      'inclusive tax extracts embedded VAT without changing gross total',
      () {
        // $11.20 inclusive of 12% VAT -> net $10.00, tax $1.20
        expect(
          TaxMath.computeTaxMinor(
            amountMinor: 1120,
            taxRateBps: 1200,
            taxInclusive: true,
          ),
          120,
        );
        // Zero or negative amounts yield 0 tax
        expect(
          TaxMath.computeTaxMinor(
            amountMinor: 0,
            taxRateBps: 1200,
            taxInclusive: true,
          ),
          0,
        );
      },
    );

    test(
      'computeOrderTotals handles mixed tax rates and prorated discounts',
      () {
        final totals = TaxMath.computeOrderTotals(
          lines: const [
            TaxableLineInput(lineGrossMinor: 2000, taxRateBps: null), // org 10%
            TaxableLineInput(lineGrossMinor: 1000, taxRateBps: 0), // tax-exempt
          ],
          defaultTaxRateBps: 1000,
          taxInclusive: false,
          cartDiscountBps: 1000, // 10% off $30.00 = $3.00 ($2.00 + $1.00)
        );

        expect(totals.subtotalMinor, 3000);
        expect(totals.totalDiscountMinor, 300);
        // Only line 1 ($20 - $2 = $18) is taxed at 10% = $1.80
        expect(totals.taxMinor, 180);
        expect(totals.lineTaxesMinor, [180, 0]);
        expect(totals.grandTotalMinor, 2880);
      },
    );

    test('computeOrderTotals clamps excessive discounts to subtotal', () {
      final totals = TaxMath.computeOrderTotals(
        lines: const [TaxableLineInput(lineGrossMinor: 500)],
        defaultTaxRateBps: 800,
        taxInclusive: true,
        cartDiscountFixedMinor: 9999,
      );

      expect(totals.totalDiscountMinor, 500);
      expect(totals.taxMinor, 0);
      expect(totals.grandTotalMinor, 0);
    });
  });
}
