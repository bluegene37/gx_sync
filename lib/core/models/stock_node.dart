/// All physical and system virtual stock container types in the unified tree.
enum StockNodeType {
  warehouse('warehouse'),
  subWarehouse('sub_warehouse'),
  location('location'),
  department('department'),
  posStation('pos_station'),
  inTransit('in_transit'),
  supplier('supplier'),
  customer('customer'),
  quarantine('quarantine'),
  adjustment('adjustment');

  const StockNodeType(this.wire);

  final String wire;

  bool get isPhysical => switch (this) {
        StockNodeType.warehouse ||
        StockNodeType.subWarehouse ||
        StockNodeType.location ||
        StockNodeType.department ||
        StockNodeType.posStation =>
          true,
        StockNodeType.inTransit ||
        StockNodeType.supplier ||
        StockNodeType.customer ||
        StockNodeType.quarantine ||
        StockNodeType.adjustment =>
          false,
      };

  static StockNodeType fromWire(String value) {
    for (final type in StockNodeType.values) {
      if (type.wire == value) return type;
    }
    throw ArgumentError.value(value, 'value', 'Unknown StockNodeType');
  }
}

class StockNode {
  const StockNode({
    required this.id,
    required this.orgId,
    required this.parentId,
    required this.nodeType,
    required this.code,
    required this.name,
    required this.isSystem,
    required this.allowNegativeStock,
    required this.isActive,
    required this.syncSeq,
  });

  final String id;
  final String orgId;
  final String? parentId;
  final StockNodeType nodeType;
  final String code;
  final String name;
  final bool isSystem;
  final bool allowNegativeStock;
  final bool isActive;
  final int syncSeq;

  factory StockNode.fromJson(Map<String, dynamic> json) {
    return StockNode(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      parentId: json['parent_id'] as String?,
      nodeType: StockNodeType.fromWire(json['node_type'] as String),
      code: json['code'] as String,
      name: json['name'] as String,
      isSystem: json['is_system'] as bool? ?? false,
      allowNegativeStock: json['allow_negative_stock'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class PosTerminal {
  const PosTerminal({
    required this.id,
    required this.orgId,
    required this.locationNodeId,
    required this.stockNodeId,
    required this.code,
    required this.name,
    required this.isActive,
    required this.syncSeq,
  });

  final String id;
  final String orgId;
  final String locationNodeId;
  final String stockNodeId;
  final String code;
  final String name;
  final bool isActive;
  final int syncSeq;

  bool get usesSharedPool => locationNodeId == stockNodeId;

  factory PosTerminal.fromJson(Map<String, dynamic> json) {
    return PosTerminal(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      locationNodeId: json['location_node_id'] as String,
      stockNodeId: json['stock_node_id'] as String,
      code: json['code'] as String,
      name: json['name'] as String,
      isActive: json['is_active'] as bool? ?? true,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}
