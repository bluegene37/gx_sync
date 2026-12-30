// Gene - Dec, 30, 2026: Milestone 11 Accounts Payable 3-way match invoice, payment, and aging models

enum SupplierInvoiceStatus {
  draft('draft', 'Draft'),
  open('open', 'Open'),
  partiallyPaid('partially_paid', 'Partially Paid'),
  paid('paid', 'Paid'),
  disputed('disputed', 'Disputed'),
  voided('voided', 'Voided');

  const SupplierInvoiceStatus(this.wire, this.label);
  final String wire;
  final String label;

  static SupplierInvoiceStatus fromWire(String? wire) {
    return SupplierInvoiceStatus.values.firstWhere(
      (s) => s.wire == wire,
      orElse: () => SupplierInvoiceStatus.open,
    );
  }
}

class SupplierInvoiceLineInput {
  const SupplierInvoiceLineInput({
    required this.productId,
    required this.billedQtyBase,
    required this.unitCostMinor,
  });

  final String productId;
  final int billedQtyBase;
  final int unitCostMinor;

  Map<String, dynamic> toRpcJson() => {
    'product_id': productId,
    'billed_qty_base': billedQtyBase,
    'unit_cost_minor': unitCostMinor,
  };
}

class SupplierInvoice {
  const SupplierInvoice({
    required this.id,
    required this.orgId,
    required this.supplierId,
    this.poId,
    required this.invoiceNo,
    required this.status,
    required this.subtotalMinor,
    required this.taxMinor,
    required this.totalMinor,
    required this.paidMinor,
    required this.matchVarianceMinor,
    required this.issuedAt,
    this.dueAt,
    this.notes = '',
    required this.createdAt,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String supplierId;
  final String? poId;
  final String invoiceNo;
  final SupplierInvoiceStatus status;
  final int subtotalMinor;
  final int taxMinor;
  final int totalMinor;
  final int paidMinor;
  final int matchVarianceMinor;
  final DateTime issuedAt;
  final DateTime? dueAt;
  final String notes;
  final DateTime createdAt;
  final int syncSeq;

  int get balanceDueMinor => (totalMinor - paidMinor).clamp(0, 1 << 50);

  bool get isPayable =>
      status != SupplierInvoiceStatus.paid &&
      status != SupplierInvoiceStatus.voided &&
      balanceDueMinor > 0;

  bool get canVoid => paidMinor == 0 && status != SupplierInvoiceStatus.voided;

  bool get isThreeWayMatched => poId != null && matchVarianceMinor == 0;

  bool get hasVariance =>
      status == SupplierInvoiceStatus.disputed || matchVarianceMinor != 0;

  factory SupplierInvoice.fromJson(Map<String, dynamic> json) {
    return SupplierInvoice(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      supplierId: json['supplier_id'] as String,
      poId: json['po_id'] as String?,
      invoiceNo: json['invoice_no'] as String,
      status: SupplierInvoiceStatus.fromWire(json['status'] as String?),
      subtotalMinor: (json['subtotal_minor'] as num?)?.toInt() ?? 0,
      taxMinor: (json['tax_minor'] as num?)?.toInt() ?? 0,
      totalMinor: (json['total_minor'] as num?)?.toInt() ?? 0,
      paidMinor: (json['paid_minor'] as num?)?.toInt() ?? 0,
      matchVarianceMinor: (json['match_variance_minor'] as num?)?.toInt() ?? 0,
      issuedAt: DateTime.parse(json['issued_at'] as String),
      dueAt: json['due_at'] != null
          ? DateTime.tryParse(json['due_at'] as String)
          : null,
      notes: json['notes'] as String? ?? '',
      createdAt: DateTime.parse(json['created_at'] as String),
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class SupplierInvoiceLine {
  const SupplierInvoiceLine({
    required this.id,
    required this.orgId,
    required this.invoiceId,
    required this.productId,
    required this.billedQtyBase,
    required this.unitCostMinor,
    required this.lineTotalMinor,
    this.qtyVarianceBase = 0,
    this.costVarianceMinor = 0,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String invoiceId;
  final String productId;
  final int billedQtyBase;
  final int unitCostMinor;
  final int lineTotalMinor;
  final int qtyVarianceBase;
  final int costVarianceMinor;
  final int syncSeq;

  bool get hasLineVariance => qtyVarianceBase != 0 || costVarianceMinor != 0;

  factory SupplierInvoiceLine.fromJson(Map<String, dynamic> json) {
    return SupplierInvoiceLine(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      invoiceId: json['invoice_id'] as String,
      productId: json['product_id'] as String,
      billedQtyBase: (json['billed_qty_base'] as num?)?.toInt() ?? 0,
      unitCostMinor: (json['unit_cost_minor'] as num?)?.toInt() ?? 0,
      lineTotalMinor: (json['line_total_minor'] as num?)?.toInt() ?? 0,
      qtyVarianceBase: (json['qty_variance_base'] as num?)?.toInt() ?? 0,
      costVarianceMinor: (json['cost_variance_minor'] as num?)?.toInt() ?? 0,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class SupplierPayment {
  const SupplierPayment({
    required this.id,
    required this.orgId,
    required this.invoiceId,
    required this.amountMinor,
    this.paymentMethod = 'bank_transfer',
    this.referenceNo = '',
    required this.paidAt,
    this.notes = '',
    this.createdBy,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String invoiceId;
  final int amountMinor;
  final String paymentMethod;
  final String referenceNo;
  final DateTime paidAt;
  final String notes;
  final String? createdBy;
  final int syncSeq;

  factory SupplierPayment.fromJson(Map<String, dynamic> json) {
    return SupplierPayment(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      invoiceId: json['invoice_id'] as String,
      amountMinor: (json['amount_minor'] as num?)?.toInt() ?? 0,
      paymentMethod: json['payment_method'] as String? ?? 'bank_transfer',
      referenceNo: json['reference_no'] as String? ?? '',
      paidAt: DateTime.parse(json['paid_at'] as String),
      notes: json['notes'] as String? ?? '',
      createdBy: json['created_by'] as String?,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class ApAgingSummary {
  const ApAgingSummary({
    this.currentMinor = 0,
    this.days1To30Minor = 0,
    this.days31To60Minor = 0,
    this.days60PlusMinor = 0,
    this.openCount = 0,
    this.disputedCount = 0,
  });

  final int currentMinor;
  final int days1To30Minor;
  final int days31To60Minor;
  final int days60PlusMinor;
  final int openCount;
  final int disputedCount;

  int get totalOutstandingMinor =>
      currentMinor + days1To30Minor + days31To60Minor + days60PlusMinor;
}
