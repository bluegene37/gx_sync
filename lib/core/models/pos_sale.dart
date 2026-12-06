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
  });

  final String productId;
  final String? productUomId;
  final int inputQty;
  final int qtyBase;
  final int unitPriceMinor;
  final int lineTotalMinor;

  Map<String, dynamic> toRpcJson() => {
        'product_id': productId,
        if (productUomId != null) 'product_uom_id': productUomId,
        'input_qty': inputQty,
        'qty_base': qtyBase,
        'unit_price_minor': unitPriceMinor,
        'line_total_minor': lineTotalMinor,
      };
}

class PosSale {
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
}
