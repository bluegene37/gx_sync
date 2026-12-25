// Gene - Dec, 25, 2026: Milestone 5 warehouse operations models (par levels, stocktakes, suppliers, POs, opt-in lots/FEFO)

class NodeReorderPolicy {
  const NodeReorderPolicy({
    required this.orgId,
    required this.nodeId,
    required this.productId,
    required this.minStockBase,
    required this.reorderQtyBase,
    this.syncSeq = 0,
    this.updatedAt,
  });

  final String orgId;
  final String nodeId;
  final String productId;
  final int minStockBase;
  final int reorderQtyBase;
  final int syncSeq;
  final DateTime? updatedAt;

  Map<String, dynamic> toJson() => {
    'org_id': orgId,
    'node_id': nodeId,
    'product_id': productId,
    'min_stock_base': minStockBase,
    'reorder_qty_base': reorderQtyBase,
    'sync_seq': syncSeq,
    if (updatedAt != null) 'updated_at': updatedAt!.toUtc().toIso8601String(),
  };

  factory NodeReorderPolicy.fromJson(Map<String, dynamic> json) {
    return NodeReorderPolicy(
      orgId: json['org_id'] as String,
      nodeId: json['node_id'] as String,
      productId: json['product_id'] as String,
      minStockBase: (json['min_stock_base'] as num?)?.toInt() ?? 0,
      reorderQtyBase: (json['reorder_qty_base'] as num?)?.toInt() ?? 0,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }
}

enum StocktakeStatus {
  draft('draft', 'Draft'),
  counting('counting', 'Counting'),
  committed('committed', 'Committed'),
  cancelled('cancelled', 'Cancelled');

  const StocktakeStatus(this.wire, this.label);
  final String wire;
  final String label;

  static StocktakeStatus fromWire(String? wire) {
    return StocktakeStatus.values.firstWhere(
      (s) => s.wire == wire,
      orElse: () => StocktakeStatus.committed,
    );
  }
}

class StocktakeSession {
  const StocktakeSession({
    required this.id,
    required this.orgId,
    required this.nodeId,
    required this.sessionNo,
    required this.status,
    this.notes = '',
    required this.startedAt,
    this.committedAt,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String nodeId;
  final String sessionNo;
  final StocktakeStatus status;
  final String notes;
  final DateTime startedAt;
  final DateTime? committedAt;
  final int syncSeq;

  factory StocktakeSession.fromJson(Map<String, dynamic> json) {
    return StocktakeSession(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      nodeId: json['node_id'] as String,
      sessionNo: json['session_no'] as String,
      status: StocktakeStatus.fromWire(json['status'] as String?),
      notes: json['notes'] as String? ?? '',
      startedAt: DateTime.parse(json['started_at'] as String),
      committedAt: json['committed_at'] != null
          ? DateTime.tryParse(json['committed_at'] as String)
          : null,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class StocktakeLine {
  const StocktakeLine({
    required this.id,
    required this.orgId,
    required this.sessionId,
    required this.productId,
    required this.expectedBase,
    required this.countedBase,
    required this.varianceBase,
    this.unitCostMinor = 0,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String sessionId;
  final String productId;
  final int expectedBase;
  final int countedBase;
  final int varianceBase;
  final int unitCostMinor;
  final int syncSeq;

  int get varianceValueMinor => varianceBase * unitCostMinor;

  factory StocktakeLine.fromJson(Map<String, dynamic> json) {
    return StocktakeLine(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      sessionId: json['session_id'] as String,
      productId: json['product_id'] as String,
      expectedBase: (json['expected_base'] as num?)?.toInt() ?? 0,
      countedBase: (json['counted_base'] as num?)?.toInt() ?? 0,
      varianceBase: (json['variance_base'] as num?)?.toInt() ?? 0,
      unitCostMinor: (json['unit_cost_minor'] as num?)?.toInt() ?? 0,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class Supplier {
  const Supplier({
    required this.id,
    required this.orgId,
    required this.code,
    required this.name,
    this.contactName = '',
    this.email = '',
    this.phone = '',
    this.address = '',
    this.leadTimeDays = 3,
    this.isActive = true,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String code;
  final String name;
  final String contactName;
  final String email;
  final String phone;
  final String address;
  final int leadTimeDays;
  final bool isActive;
  final int syncSeq;

  factory Supplier.fromJson(Map<String, dynamic> json) {
    return Supplier(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      code: json['code'] as String,
      name: json['name'] as String,
      contactName: json['contact_name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      address: json['address'] as String? ?? '',
      leadTimeDays: (json['lead_time_days'] as num?)?.toInt() ?? 3,
      isActive: json['is_active'] as bool? ?? true,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

enum PurchaseOrderStatus {
  draft('draft', 'Draft'),
  ordered('ordered', 'Ordered'),
  partiallyReceived('partially_received', 'Partial'),
  received('received', 'Received'),
  cancelled('cancelled', 'Cancelled');

  const PurchaseOrderStatus(this.wire, this.label);
  final String wire;
  final String label;

  static PurchaseOrderStatus fromWire(String? wire) {
    return PurchaseOrderStatus.values.firstWhere(
      (s) => s.wire == wire,
      orElse: () => PurchaseOrderStatus.draft,
    );
  }
}

class PurchaseOrder {
  const PurchaseOrder({
    required this.id,
    required this.orgId,
    required this.supplierId,
    required this.targetNodeId,
    required this.poNo,
    required this.status,
    this.expectedAt,
    this.shippingCostMinor = 0,
    this.otherCostMinor = 0,
    this.notes = '',
    required this.createdAt,
    this.orderedAt,
    this.receivedAt,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String supplierId;
  final String targetNodeId;
  final String poNo;
  final PurchaseOrderStatus status;
  final DateTime? expectedAt;
  final int shippingCostMinor;
  final int otherCostMinor;
  final String notes;
  final DateTime createdAt;
  final DateTime? orderedAt;
  final DateTime? receivedAt;
  final int syncSeq;

  bool get canReceive =>
      status == PurchaseOrderStatus.ordered ||
      status == PurchaseOrderStatus.partiallyReceived;

  int get totalLandedOverheadMinor => shippingCostMinor + otherCostMinor;

  factory PurchaseOrder.fromJson(Map<String, dynamic> json) {
    return PurchaseOrder(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      supplierId: json['supplier_id'] as String,
      targetNodeId: json['target_node_id'] as String,
      poNo: json['po_no'] as String,
      status: PurchaseOrderStatus.fromWire(json['status'] as String?),
      expectedAt: json['expected_at'] != null
          ? DateTime.tryParse(json['expected_at'] as String)
          : null,
      shippingCostMinor: (json['shipping_cost_minor'] as num?)?.toInt() ?? 0,
      otherCostMinor: (json['other_cost_minor'] as num?)?.toInt() ?? 0,
      notes: json['notes'] as String? ?? '',
      createdAt: DateTime.parse(json['created_at'] as String),
      orderedAt: json['ordered_at'] != null
          ? DateTime.tryParse(json['ordered_at'] as String)
          : null,
      receivedAt: json['received_at'] != null
          ? DateTime.tryParse(json['received_at'] as String)
          : null,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class PurchaseOrderLine {
  const PurchaseOrderLine({
    required this.id,
    required this.orgId,
    required this.poId,
    required this.productId,
    this.inputUomId,
    required this.orderedBase,
    required this.receivedBase,
    required this.unitCostMinor,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String poId;
  final String productId;
  final String? inputUomId;
  final int orderedBase;
  final int receivedBase;
  final int unitCostMinor;
  final int syncSeq;

  int get remainingBase => (orderedBase - receivedBase).clamp(0, orderedBase);
  int get lineSubtotalMinor => orderedBase * unitCostMinor;

  factory PurchaseOrderLine.fromJson(Map<String, dynamic> json) {
    return PurchaseOrderLine(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      poId: json['po_id'] as String,
      productId: json['product_id'] as String,
      inputUomId: json['input_uom_id'] as String?,
      orderedBase: (json['ordered_base'] as num?)?.toInt() ?? 0,
      receivedBase: (json['received_base'] as num?)?.toInt() ?? 0,
      unitCostMinor: (json['unit_cost_minor'] as num?)?.toInt() ?? 0,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class InventoryLot {
  const InventoryLot({
    required this.id,
    required this.orgId,
    required this.productId,
    required this.lotCode,
    this.manufacturedAt,
    this.expiresAt,
    this.supplierId,
    this.notes = '',
    this.isQuarantined = false,
    required this.createdAt,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String productId;
  final String lotCode;
  final DateTime? manufacturedAt;
  final DateTime? expiresAt;
  final String? supplierId;
  final String notes;
  final bool isQuarantined;
  final DateTime createdAt;
  final int syncSeq;

  factory InventoryLot.fromJson(Map<String, dynamic> json) {
    return InventoryLot(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      productId: json['product_id'] as String,
      lotCode: json['lot_code'] as String,
      manufacturedAt: json['manufactured_at'] != null
          ? DateTime.tryParse(json['manufactured_at'] as String)
          : null,
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'] as String)
          : null,
      supplierId: json['supplier_id'] as String?,
      notes: json['notes'] as String? ?? '',
      isQuarantined: json['is_quarantined'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class LotBalance {
  const LotBalance({
    required this.orgId,
    required this.nodeId,
    required this.lotId,
    required this.productId,
    required this.onHandBase,
    this.syncSeq = 0,
    this.updatedAt,
  });

  final String orgId;
  final String nodeId;
  final String lotId;
  final String productId;
  final int onHandBase;
  final int syncSeq;
  final DateTime? updatedAt;

  factory LotBalance.fromJson(Map<String, dynamic> json) {
    return LotBalance(
      orgId: json['org_id'] as String,
      nodeId: json['node_id'] as String,
      lotId: json['lot_id'] as String,
      productId: json['product_id'] as String,
      onHandBase: (json['on_hand_base'] as num?)?.toInt() ?? 0,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }
}

class LowStockAlert {
  const LowStockAlert({
    required this.nodeId,
    required this.nodeName,
    required this.productId,
    required this.productName,
    required this.sku,
    required this.baseUom,
    required this.onHandBase,
    required this.minStockBase,
    required this.suggestedReorderBase,
  });

  final String nodeId;
  final String nodeName;
  final String productId;
  final String productName;
  final String sku;
  final String baseUom;
  final int onHandBase;
  final int minStockBase;
  final int suggestedReorderBase;

  bool get isOutOfStock => onHandBase <= 0;
}

class ExpiryWatchItem {
  const ExpiryWatchItem({
    required this.lot,
    required this.balance,
    required this.nodeName,
    required this.productName,
    required this.sku,
    required this.baseUom,
    required this.daysUntilExpiry,
  });

  final InventoryLot lot;
  final LotBalance balance;
  final String nodeName;
  final String productName;
  final String sku;
  final String baseUom;
  final int daysUntilExpiry;

  bool get isExpired => daysUntilExpiry < 0;
  bool get isCritical => daysUntilExpiry <= 7;
}
