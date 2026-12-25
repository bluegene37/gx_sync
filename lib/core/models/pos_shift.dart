// Gene - Dec, 25, 2026: models for POS split tender payments, shifts, cash drawer movements, and offline held carts
enum PosPaymentMethod {
  cash('cash', 'Cash'),
  card('card', 'Card'),
  ewallet('ewallet', 'E-Wallet'),
  bankTransfer('bank_transfer', 'Bank Transfer'),
  storeCredit('store_credit', 'Store Credit');

  const PosPaymentMethod(this.wire, this.label);
  final String wire;
  final String label;

  static PosPaymentMethod fromWire(String value) {
    for (final m in PosPaymentMethod.values) {
      if (m.wire == value) return m;
    }
    return PosPaymentMethod.cash;
  }
}

class PosSalePayment {
  const PosSalePayment({
    required this.method,
    required this.amountMinor,
    this.id,
    this.referenceNo,
  });

  final String? id;
  final PosPaymentMethod method;
  final int amountMinor;
  final String? referenceNo;

  Map<String, dynamic> toRpcJson() => {
    'payment_method': method.wire,
    'amount_minor': amountMinor,
    if (referenceNo != null && referenceNo!.trim().isNotEmpty)
      'reference_no': referenceNo!.trim(),
  };

  factory PosSalePayment.fromJson(Map<String, dynamic> json) {
    return PosSalePayment(
      id: json['id'] as String?,
      method: PosPaymentMethod.fromWire(
        json['payment_method'] as String? ?? 'cash',
      ),
      amountMinor: (json['amount_minor'] as num?)?.toInt() ?? 0,
      referenceNo: json['reference_no'] as String?,
    );
  }
}

enum PosShiftStatus {
  open('open'),
  closed('closed');

  const PosShiftStatus(this.wire);
  final String wire;

  static PosShiftStatus fromWire(String value) =>
      value == 'closed' ? PosShiftStatus.closed : PosShiftStatus.open;
}

enum CashMovementType {
  paidIn('paid_in', 'Cash Paid In'),
  paidOut('paid_out', 'Cash Paid Out'),
  safeDrop('safe_drop', 'Safe Drop');

  const CashMovementType(this.wire, this.label);
  final String wire;
  final String label;

  bool get isInflow => this == CashMovementType.paidIn;

  static CashMovementType fromWire(String value) {
    for (final t in CashMovementType.values) {
      if (t.wire == value) return t;
    }
    return CashMovementType.paidOut;
  }
}

class PosShiftCashMovement {
  const PosShiftCashMovement({
    required this.id,
    required this.orgId,
    required this.shiftId,
    required this.movementType,
    required this.amountMinor,
    required this.reason,
    required this.occurredAt,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String shiftId;
  final CashMovementType movementType;
  final int amountMinor;
  final String reason;
  final DateTime occurredAt;
  final int syncSeq;

  int get signedCashDeltaMinor =>
      movementType.isInflow ? amountMinor : -amountMinor;

  factory PosShiftCashMovement.fromJson(Map<String, dynamic> json) {
    return PosShiftCashMovement(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      shiftId: json['shift_id'] as String,
      movementType: CashMovementType.fromWire(
        json['movement_type'] as String? ?? 'paid_out',
      ),
      amountMinor: (json['amount_minor'] as num?)?.toInt() ?? 0,
      reason: json['reason'] as String? ?? '',
      occurredAt:
          DateTime.tryParse(json['occurred_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class PosShift {
  const PosShift({
    required this.id,
    required this.orgId,
    required this.posTerminalId,
    required this.status,
    required this.openingFloatMinor,
    required this.openedAt,
    this.cashierUserId,
    this.expectedCashMinor = 0,
    this.countedCashMinor,
    this.cashVarianceMinor,
    this.closedAt,
    this.notes = '',
    this.syncSeq = 0,
    this.cashMovements = const [],
  });

  final String id;
  final String orgId;
  final String posTerminalId;
  final String? cashierUserId;
  final PosShiftStatus status;
  final int openingFloatMinor;
  final int expectedCashMinor;
  final int? countedCashMinor;
  final int? cashVarianceMinor;
  final DateTime openedAt;
  final DateTime? closedAt;
  final String notes;
  final int syncSeq;
  final List<PosShiftCashMovement> cashMovements;

  bool get isOpen => status == PosShiftStatus.open;

  factory PosShift.fromJson(Map<String, dynamic> json) {
    final rawMoves = json['cash_movements'] as List<dynamic>? ?? const [];
    return PosShift(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      posTerminalId: json['pos_terminal_id'] as String,
      cashierUserId: json['cashier_user_id'] as String?,
      status: PosShiftStatus.fromWire(json['status'] as String? ?? 'open'),
      openingFloatMinor: (json['opening_float_minor'] as num?)?.toInt() ?? 0,
      expectedCashMinor: (json['expected_cash_minor'] as num?)?.toInt() ?? 0,
      countedCashMinor: (json['counted_cash_minor'] as num?)?.toInt(),
      cashVarianceMinor: (json['cash_variance_minor'] as num?)?.toInt(),
      openedAt:
          DateTime.tryParse(json['opened_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
      closedAt: json['closed_at'] != null
          ? DateTime.tryParse(json['closed_at'] as String)
          : null,
      notes: json['notes'] as String? ?? '',
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
      cashMovements: [
        for (final m in rawMoves)
          PosShiftCashMovement.fromJson(Map<String, dynamic>.from(m as Map)),
      ],
    );
  }
}

class HeldCartSummary {
  const HeldCartSummary({
    required this.id,
    required this.orgId,
    required this.posTerminalId,
    required this.label,
    required this.itemCount,
    required this.totalMinor,
    required this.payloadJson,
    required this.savedAt,
  });

  final String id;
  final String orgId;
  final String posTerminalId;
  final String label;
  final int itemCount;
  final int totalMinor;
  final String payloadJson;
  final DateTime savedAt;
}
