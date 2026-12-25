// Gene - Dec, 25, 2026: exact integer basis-point tax and discount calculator shared across POS cart, receipts, and demo backend
class TaxMath {
  TaxMath._();

  /// Computes exact integer minor-unit tax using half-up rounding in basis points (10000 = 100%).
  /// Mirrors Postgres `private.compute_tax_minor(amount, bps, inclusive)`.
  static int computeTaxMinor({
    required int amountMinor,
    required int taxRateBps,
    required bool taxInclusive,
  }) {
    if (amountMinor <= 0 || taxRateBps <= 0) return 0;
    final clampedBps = taxRateBps.clamp(0, 10000);
    if (taxInclusive) {
      final denom = 10000 + clampedBps;
      final net = ((amountMinor * 10000) + (denom ~/ 2)) ~/ denom;
      return amountMinor - net;
    }
    return ((amountMinor * clampedBps) + 5000) ~/ 10000;
  }

  /// Computes exact integer discount from basis points (e.g. 1000 = 10.00%).
  static int computePercentDiscountMinor({
    required int amountMinor,
    required int discountBps,
  }) {
    if (amountMinor <= 0 || discountBps <= 0) return 0;
    final clamped = discountBps.clamp(0, 10000);
    return ((amountMinor * clamped) + 5000) ~/ 10000;
  }

  /// Computes complete cart breakdown across lines with per-line tax overrides and cart-level discount.
  static PosOrderTotals computeOrderTotals({
    required List<TaxableLineInput> lines,
    required int defaultTaxRateBps,
    required bool taxInclusive,
    int cartDiscountBps = 0,
    int cartDiscountFixedMinor = 0,
  }) {
    var grossSubtotal = 0;
    var lineDiscountTotal = 0;

    final lineNetAfterLineDiscount = <int>[];
    final lineTaxRates = <int>[];

    for (final line in lines) {
      final lineGross = line.lineGrossMinor;
      final lineDisc = line.discountMinor.clamp(0, lineGross);
      grossSubtotal += lineGross;
      lineDiscountTotal += lineDisc;
      lineNetAfterLineDiscount.add(lineGross - lineDisc);
      lineTaxRates.add(line.taxRateBps ?? defaultTaxRateBps);
    }

    final afterLineDiscounts = grossSubtotal - lineDiscountTotal;
    final pctCartDisc = computePercentDiscountMinor(
      amountMinor: afterLineDiscounts,
      discountBps: cartDiscountBps,
    );
    final rawCartDisc =
        pctCartDisc + cartDiscountFixedMinor.clamp(0, afterLineDiscounts);
    final cartDiscountTotal = rawCartDisc.clamp(0, afterLineDiscounts);

    // Prorate cart discount across lines deterministically so per-line tax stays exact.
    var taxTotal = 0;
    var remainingCartDisc = cartDiscountTotal;
    final lineTaxes = <int>[];

    for (var i = 0; i < lines.length; i++) {
      final lineBase = lineNetAfterLineDiscount[i];
      int share;
      if (afterLineDiscounts <= 0 || cartDiscountTotal <= 0) {
        share = 0;
      } else if (i == lines.length - 1) {
        share = remainingCartDisc.clamp(0, lineBase);
      } else {
        share =
            ((cartDiscountTotal * lineBase) + (afterLineDiscounts ~/ 2)) ~/
            afterLineDiscounts;
        share = share.clamp(0, remainingCartDisc).clamp(0, lineBase);
      }
      remainingCartDisc -= share;
      final taxable = (lineBase - share).clamp(0, lineBase);
      final tax = computeTaxMinor(
        amountMinor: taxable,
        taxRateBps: lineTaxRates[i],
        taxInclusive: taxInclusive,
      );
      lineTaxes.add(tax);
      taxTotal += tax;
    }

    final totalDiscount = lineDiscountTotal + cartDiscountTotal;
    final netAfterAllDiscounts = (grossSubtotal - totalDiscount).clamp(
      0,
      grossSubtotal,
    );
    final grandTotal = taxInclusive
        ? netAfterAllDiscounts
        : netAfterAllDiscounts + taxTotal;

    return PosOrderTotals(
      subtotalMinor: grossSubtotal,
      lineDiscountMinor: lineDiscountTotal,
      cartDiscountMinor: cartDiscountTotal,
      totalDiscountMinor: totalDiscount,
      taxMinor: taxTotal,
      grandTotalMinor: grandTotal,
      taxInclusive: taxInclusive,
      lineTaxesMinor: lineTaxes,
    );
  }
}

class TaxableLineInput {
  const TaxableLineInput({
    required this.lineGrossMinor,
    this.discountMinor = 0,
    this.taxRateBps,
  });

  final int lineGrossMinor;
  final int discountMinor;
  final int? taxRateBps;
}

class PosOrderTotals {
  const PosOrderTotals({
    required this.subtotalMinor,
    required this.lineDiscountMinor,
    required this.cartDiscountMinor,
    required this.totalDiscountMinor,
    required this.taxMinor,
    required this.grandTotalMinor,
    required this.taxInclusive,
    required this.lineTaxesMinor,
  });

  final int subtotalMinor;
  final int lineDiscountMinor;
  final int cartDiscountMinor;
  final int totalDiscountMinor;
  final int taxMinor;
  final int grandTotalMinor;
  final bool taxInclusive;
  final List<int> lineTaxesMinor;
}
