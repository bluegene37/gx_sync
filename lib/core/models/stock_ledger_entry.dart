/// Read-only audit entry from Postgres `stock_ledger` or local demo history.
class StockLedgerEntry {
  const StockLedgerEntry({
    required this.id,
    required this.orgId,
    required this.movementGroupId,
    required this.nodeId,
    required this.counterpartyNodeId,
    required this.productId,
    required this.deltaBase,
    required this.reason,
    required this.occurredAt,
    required this.recordedAt,
    this.inputUomId,
    this.inputQty,
    this.referenceType,
    this.referenceId,
    this.createdBy,
    this.deviceId,
    this.note,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String movementGroupId;
  final String nodeId;
  final String counterpartyNodeId;
  final String productId;
  final int deltaBase;
  final String? inputUomId;
  final int? inputQty;
  final String reason;
  final String? referenceType;
  final String? referenceId;
  final String? createdBy;
  final String? deviceId;
  final String? note;
  final DateTime occurredAt;
  final DateTime recordedAt;
  final int syncSeq;

  factory StockLedgerEntry.fromJson(Map<String, dynamic> json) {
    return StockLedgerEntry(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      movementGroupId: json['movement_group_id'] as String,
      nodeId: json['node_id'] as String,
      counterpartyNodeId: json['counterparty_node_id'] as String,
      productId: json['product_id'] as String,
      deltaBase: (json['delta_base'] as num).toInt(),
      inputUomId: json['input_uom_id'] as String?,
      inputQty: (json['input_qty'] as num?)?.toInt(),
      reason: json['reason'] as String,
      referenceType: json['reference_type'] as String?,
      referenceId: json['reference_id'] as String?,
      createdBy: json['created_by'] as String?,
      deviceId: json['device_id'] as String?,
      note: json['note'] as String?,
      occurredAt: DateTime.parse(json['occurred_at'] as String),
      recordedAt: DateTime.parse(json['recorded_at'] as String),
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}
