// Gene - Dec, 25, 2026: import PosSalePayment for split tender receipts
import 'package:genexync/core/models/pos_shift.dart';
// Gene - Dec, 30, 2026: import serial parser helper
import 'package:genexync/core/models/serial_kit_models.dart';

// Gene - Dec, 30, 2026: add partiallyRefunded status, returnedBase tracking, void metadata, and PosSale.fromJson
// enum PosSaleStatus {
//   completed('completed'),
//   voided('voided'),
//   refunded('refunded');
enum PosSaleStatus {
  completed('completed'),
  partiallyRefunded('partially_refunded'),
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
  // const PosSaleLine({
  //   required this.productId,
  //   required this.inputQty,
  //   required this.qtyBase,
  //   required this.unitPriceMinor,
  //   required this.lineTotalMinor,
  //   this.productUomId,
  //   this.discountMinor = 0,
  //   this.taxMinor = 0,
  //   this.unitCostMinor = 0,
  // });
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
    this.returnedBase = 0,
    // Gene - Dec, 30, 2026: carry selected serial numbers per POS sale line
    this.serialNos = const [],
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
  final int returnedBase;
  final List<String> serialNos;

  int get remainingReturnableBase => (qtyBase - returnedBase).clamp(0, qtyBase);

  factory PosSaleLine.fromJson(Map<String, dynamic> json) {
    return PosSaleLine(
      productId: json['product_id'] as String,
      productUomId: json['product_uom_id'] as String?,
      inputQty: (json['input_qty'] as num).toInt(),
      qtyBase: (json['qty_base'] as num).toInt(),
      unitPriceMinor: (json['unit_price_minor'] as num).toInt(),
      lineTotalMinor: (json['line_total_minor'] as num).toInt(),
      discountMinor: (json['discount_minor'] as num?)?.toInt() ?? 0,
      taxMinor: (json['tax_minor'] as num?)?.toInt() ?? 0,
      unitCostMinor: (json['unit_cost_minor'] as num?)?.toInt() ?? 0,
      returnedBase: (json['returned_base'] as num?)?.toInt() ?? 0,
      serialNos: parseSerialNosJson(json['serial_nos']),
    );
  }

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
    if (serialNos.isNotEmpty) 'serial_nos': serialNos,
  };
}

class PosSale {
  // Gene - Dec, 25, 2026: extend PosSale with shift, subtotal, discount, tax, tender, change, customer, and split payments
  // const PosSale({
  //   required this.id,
  //   required this.orgId,
  //   required this.posTerminalId,
  //   required this.locationNodeId,
  //   required this.stockNodeId,
  //   required this.receiptNo,
  //   required this.totalMinor,
  //   required this.status,
  //   required this.idempotencyKey,
  //   required this.soldAt,
  //   required this.lines,
  //   this.shiftId,
  //   this.subtotalMinor = 0,
  //   this.discountMinor = 0,
  //   this.taxMinor = 0,
  //   this.taxInclusive = false,
  //   this.tenderedMinor = 0,
  //   this.changeMinor = 0,
  //   this.customerName,
  //   this.notes,
  //   this.payments = const [],
  // });
  // Gene - Dec, 30, 2026: add customerId, promoCode, and loyalty points fields to PosSale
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
    this.customerId,
    this.customerName,
    this.promoCode,
    this.loyaltyPointsEarned = 0,
    this.loyaltyPointsRedeemed = 0,
    // Gene - Dec, 30, 2026: store optional manager authorizerUserId on overridden POS sales
    this.authorizerUserId,
    this.notes,
    this.voidReason,
    this.voidedAt,
    this.syncSeq = 0,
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
  final String? customerId;
  final String? customerName;
  final String? promoCode;
  final int loyaltyPointsEarned;
  final int loyaltyPointsRedeemed;
  final String? authorizerUserId;
  final String? notes;
  final String? voidReason;
  final DateTime? voidedAt;
  final int syncSeq;
  final List<PosSalePayment> payments;

  int get effectiveSubtotalMinor => subtotalMinor > 0
      ? subtotalMinor
      : lines.fold<int>(0, (s, l) => s + l.lineTotalMinor);

  factory PosSale.fromJson(Map<String, dynamic> json) {
    final rawLines = json['lines'] as List<dynamic>? ?? const [];
    final rawPayments = json['payments'] as List<dynamic>? ?? const [];
    return PosSale(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      posTerminalId: json['pos_terminal_id'] as String,
      locationNodeId: json['location_node_id'] as String,
      stockNodeId: json['stock_node_id'] as String,
      receiptNo: json['receipt_no'] as String,
      totalMinor: (json['total_minor'] as num?)?.toInt() ?? 0,
      status: PosSaleStatus.fromWire(json['status'] as String? ?? 'completed'),
      idempotencyKey: json['idempotency_key'] as String,
      soldAt: DateTime.parse(json['sold_at'] as String),
      shiftId: json['shift_id'] as String?,
      subtotalMinor: (json['subtotal_minor'] as num?)?.toInt() ?? 0,
      discountMinor: (json['discount_minor'] as num?)?.toInt() ?? 0,
      taxMinor: (json['tax_minor'] as num?)?.toInt() ?? 0,
      taxInclusive: json['tax_inclusive'] as bool? ?? false,
      tenderedMinor: (json['tendered_minor'] as num?)?.toInt() ?? 0,
      changeMinor: (json['change_minor'] as num?)?.toInt() ?? 0,
      customerId: json['customer_id'] as String?,
      customerName: json['customer_name'] as String?,
      promoCode: json['promo_code'] as String?,
      loyaltyPointsEarned:
          (json['loyalty_points_earned'] as num?)?.toInt() ?? 0,
      loyaltyPointsRedeemed:
          (json['loyalty_points_redeemed'] as num?)?.toInt() ?? 0,
      authorizerUserId: json['authorizer_user_id'] as String?,
      notes: json['notes'] as String?,
      voidReason: json['void_reason'] as String?,
      voidedAt: json['voided_at'] != null
          ? DateTime.tryParse(json['voided_at'] as String)
          : null,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
      payments: [
        for (final p in rawPayments)
          PosSalePayment.fromJson(Map<String, dynamic>.from(p as Map)),
      ],
      lines: [
        for (final l in rawLines)
          PosSaleLine.fromJson(Map<String, dynamic>.from(l as Map)),
      ],
    );
  }
}
