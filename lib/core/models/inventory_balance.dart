class EffectiveBalance {
  const EffectiveBalance({
    required this.orgId,
    required this.nodeId,
    required this.productId,
    required this.serverOnHandBase,
    required this.pendingDeltaBase,
    this.syncSeq = 0,
  });

  final String orgId;
  final String nodeId;
  final String productId;
  final int serverOnHandBase;
  final int pendingDeltaBase;
  final int syncSeq;

  int get effectiveOnHandBase => serverOnHandBase + pendingDeltaBase;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is EffectiveBalance &&
            other.orgId == orgId &&
            other.nodeId == nodeId &&
            other.productId == productId &&
            other.serverOnHandBase == serverOnHandBase &&
            other.pendingDeltaBase == pendingDeltaBase &&
            other.syncSeq == syncSeq;
  }

  @override
  int get hashCode => Object.hash(
    orgId,
    nodeId,
    productId,
    serverOnHandBase,
    pendingDeltaBase,
    syncSeq,
  );
}

enum DiscrepancyType {
  negativeStock('negative_stock'),
  transferShortage('transfer_shortage'),
  transferDamage('transfer_damage'),
  // Gene - Dec, 25, 2026: support cycle-count stocktake variance discrepancies
  stocktakeVariance('stocktake_variance');

  const DiscrepancyType(this.wire);
  final String wire;

  static DiscrepancyType fromWire(String value) {
    for (final type in DiscrepancyType.values) {
      if (type.wire == value) return type;
    }
    throw ArgumentError.value(value, 'value', 'Unknown DiscrepancyType');
  }
}

class StockDiscrepancy {
  const StockDiscrepancy({
    required this.id,
    required this.orgId,
    required this.nodeId,
    required this.productId,
    required this.discrepancyType,
    required this.expectedBase,
    required this.actualBase,
    required this.varianceBase,
    required this.status,
    this.referenceType,
    this.referenceId,
    this.resolutionNote,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String nodeId;
  final String productId;
  final DiscrepancyType discrepancyType;
  final int expectedBase;
  final int actualBase;
  final int varianceBase;
  final String status;
  final String? referenceType;
  final String? referenceId;
  final String? resolutionNote;
  final int syncSeq;

  bool get isOpen => status == 'open';

  factory StockDiscrepancy.fromJson(Map<String, dynamic> json) {
    return StockDiscrepancy(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      nodeId: json['node_id'] as String,
      productId: json['product_id'] as String,
      discrepancyType: DiscrepancyType.fromWire(
        json['discrepancy_type'] as String,
      ),
      expectedBase: (json['expected_base'] as num).toInt(),
      actualBase: (json['actual_base'] as num).toInt(),
      varianceBase: (json['variance_base'] as num).toInt(),
      status: json['status'] as String? ?? 'open',
      referenceType: json['reference_type'] as String?,
      referenceId: json['reference_id'] as String?,
      resolutionNote: json['resolution_note'] as String?,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}
