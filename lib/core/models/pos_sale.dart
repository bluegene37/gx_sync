// Gene - Dec, 25, 2026: import PosSalePayment for split tender receipts
import 'package:genexync/core/models/pos_shift.dart';

enum PosSaleStatus {
  completed('completed'),
  voided('voided'),
  refunded('refunded');

  const PosSaleStatus(this.wire);
  final String wire;

  static PosSaleStatus fromWire(String value) {
    for (final status in PosSaleStatus.values) {
      if (status.wire == value) return status;
    }
    throw ArgumentError.value(value, 'value', 'Unknown PosSaleStatus');
  }
}

class PosSaleLine {
  const PosSaleLine({
    required this.productId,
    required this.inputQty,
    required this.qtyBase,
    required this.unitPriceMinor,
    required this.lineTotalMinor,
    this.productUomId,
    this.discountMinor = 0,
    this.taxMinor = 0,
    this.unitCostMinor = 0,
  });

  final String productId;
  final String? productUomId;
  final int inputQty;
  final int qtyBase;
  final int unitPriceMinor;
  final int lineTotalMinor;
  final int discountMinor;
  final int taxMinor;
  final int unitCostMinor;

  Map<String, dynamic> toRpcJson() => {
    'product_id': productId,
    if (productUomId != null) 'product_uom_id': productUomId,
    'input_qty': inputQty,
    'qty_base': qtyBase,
    'unit_price_minor': unitPriceMinor,
    'line_total_minor': lineTotalMinor,
    if (discountMinor > 0) 'discount_minor': discountMinor,
    if (taxMinor > 0) 'tax_minor': taxMinor,
    if (unitCostMinor > 0) 'unit_cost_minor': unitCostMinor,
  };
}

class PosSale {
  // Gene - Dec, 25, 2026: extend PosSale with shift, subtotal, discount, tax, tender, change, customer, and split payments
  const PosSale({
    required this.id,
    required this.orgId,
    required this.posTerminalId,
    required this.locationNodeId,
    required this.stockNodeId,
    required this.receiptNo,
    required this.totalMinor,
    required this.status,
    required this.idempotencyKey,
    required this.soldAt,
    required this.lines,
    this.shiftId,
    this.subtotalMinor = 0,
    this.discountMinor = 0,
    this.taxMinor = 0,
    this.taxInclusive = false,
    this.tenderedMinor = 0,
    this.changeMinor = 0,
    this.customerName,
    this.notes,
    this.payments = const [],
  });

  final String id;
  final String orgId;
  final String posTerminalId;
  final String locationNodeId;
  final String stockNodeId;
  final String receiptNo;
  final int totalMinor;
  final PosSaleStatus status;
  final String idempotencyKey;
  final DateTime soldAt;
  final List<PosSaleLine> lines;
  final String? shiftId;
  final int subtotalMinor;
  final int discountMinor;
  final int taxMinor;
  final bool taxInclusive;
  final int tenderedMinor;
  final int changeMinor;
  final String? customerName;
  final String? notes;
  final List<PosSalePayment> payments;

  int get effectiveSubtotalMinor => subtotalMinor > 0
      ? subtotalMinor
      : lines.fold<int>(0, (s, l) => s + l.lineTotalMinor);
}
