// Gene - Dec, 30, 2026: import serial parser helper for StockTransferLine
import 'package:genexync/core/models/serial_kit_models.dart';

enum TransferStatus {
  draft('draft'),
  requested('requested'),
  dispatched('dispatched'),
  received('received'),
  partiallyReceived('partially_received'),
  cancelled('cancelled');

  const TransferStatus(this.wire);
  final String wire;

  static TransferStatus fromWire(String value) {
    for (final status in TransferStatus.values) {
      if (status.wire == value) return status;
    }
    throw ArgumentError.value(value, 'value', 'Unknown TransferStatus');
  }
}

class StockTransfer {
  const StockTransfer({
    required this.id,
    required this.orgId,
    required this.transferNo,
    required this.fromNodeId,
    required this.toNodeId,
    required this.status,
    this.notes,
    this.dispatchedAt,
    this.receivedAt,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String transferNo;
  final String fromNodeId;
  final String toNodeId;
  final TransferStatus status;
  final String? notes;
  final DateTime? dispatchedAt;
  final DateTime? receivedAt;
  final int syncSeq;

  factory StockTransfer.fromJson(Map<String, dynamic> json) {
    return StockTransfer(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      transferNo: json['transfer_no'] as String,
      fromNodeId: json['from_node_id'] as String,
      toNodeId: json['to_node_id'] as String,
      status: TransferStatus.fromWire(json['status'] as String),
      notes: json['notes'] as String?,
      dispatchedAt: json['dispatched_at'] != null
          ? DateTime.parse(json['dispatched_at'] as String)
          : null,
      receivedAt: json['received_at'] != null
          ? DateTime.parse(json['received_at'] as String)
          : null,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class StockTransferLine {
  const StockTransferLine({
    required this.id,
    required this.orgId,
    required this.transferId,
    required this.productId,
    required this.requestedBase,
    required this.dispatchedBase,
    required this.receivedBase,
    required this.damagedBase,
    this.inputUomId,
    // Gene - Dec, 30, 2026: store dispatched serial numbers on transfer lines
    this.serialNos = const [],
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String transferId;
  final String productId;
  final String? inputUomId;
  final int requestedBase;
  final int dispatchedBase;
  final int receivedBase;
  final int damagedBase;
  final List<String> serialNos;
  final int syncSeq;

  int get shortageBase => dispatchedBase - receivedBase - damagedBase;

  factory StockTransferLine.fromJson(Map<String, dynamic> json) {
    return StockTransferLine(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      transferId: json['transfer_id'] as String,
      productId: json['product_id'] as String,
      inputUomId: json['input_uom_id'] as String?,
      requestedBase: (json['requested_base'] as num?)?.toInt() ?? 0,
      dispatchedBase: (json['dispatched_base'] as num?)?.toInt() ?? 0,
      receivedBase: (json['received_base'] as num?)?.toInt() ?? 0,
      damagedBase: (json['damaged_base'] as num?)?.toInt() ?? 0,
      serialNos: parseSerialNosJson(json['serial_nos']),
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}
