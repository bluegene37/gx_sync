// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/models/inventory_balance.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/stock_transfer.dart';

// import 'package:gx_sync/core/models/inventory_balance.dart';
// import 'package:gx_sync/core/models/pos_sale.dart';
// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/models/stock_transfer.dart';

class LocalStockDelta {
  const LocalStockDelta({
    required this.nodeId,
    required this.productId,
    required this.deltaBase,
  });

  final String nodeId;
  final String productId;
  final int deltaBase;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is LocalStockDelta &&
            other.nodeId == nodeId &&
            other.productId == productId &&
            other.deltaBase == deltaBase;
  }

  @override
  int get hashCode => Object.hash(nodeId, productId, deltaBase);

  @override
  String toString() =>
      'LocalStockDelta(nodeId: $nodeId, productId: $productId, deltaBase: $deltaBase)';
}

class MovementLinePayload {
  // Gene - Dec, 20, 2026: carry optional lineId so client and server transfer line UUIDs match
  const MovementLinePayload({
    required this.productId,
    required this.qtyBase,
    this.lineId,
    this.inputUomId,
    this.inputQty,
    this.requestedBase,
  });

  final String? lineId;
  final String productId;
  final String? inputUomId;
  final int? inputQty;
  final int qtyBase;
  final int? requestedBase;

  Map<String, dynamic> toRpcJson() => {
    if (lineId != null) 'line_id': lineId,
    'product_id': productId,
    if (inputUomId != null) 'input_uom_id': inputUomId,
    if (inputQty != null) 'input_qty': inputQty,
    'qty_base': qtyBase,
    if (requestedBase != null) 'requested_base': requestedBase,
  };
}
// class MovementLinePayload {
//   const MovementLinePayload({
//     required this.productId,
//     required this.qtyBase,
//     this.inputUomId,
//     this.inputQty,
//     this.requestedBase,
//   });
//
//   final String productId;
//   final String? inputUomId;
//   final int? inputQty;
//   final int qtyBase;
//   final int? requestedBase;
//
//   Map<String, dynamic> toRpcJson() => {
//         'product_id': productId,
//         if (inputUomId != null) 'input_uom_id': inputUomId,
//         if (inputQty != null) 'input_qty': inputQty,
//         'qty_base': qtyBase,
//         if (requestedBase != null) 'requested_base': requestedBase,
//       };
// }

class TransferReceiveLinePayload {
  const TransferReceiveLinePayload({
    required this.productId,
    required this.receivedBase,
    this.damagedBase = 0,
  });

  final String productId;
  final int receivedBase;
  final int damagedBase;

  Map<String, dynamic> toRpcJson() => {
    'product_id': productId,
    'received_base': receivedBase,
    'damaged_base': damagedBase,
  };
}

class PosReturnLinePayload {
  const PosReturnLinePayload({
    required this.productId,
    required this.qtyBase,
    required this.isDamaged,
    this.productUomId,
    this.inputQty,
  });

  final String productId;
  final String? productUomId;
  final int? inputQty;
  final int qtyBase;
  final bool isDamaged;

  Map<String, dynamic> toRpcJson() => {
    'product_id': productId,
    if (productUomId != null) 'product_uom_id': productUomId,
    if (inputQty != null) 'input_qty': inputQty,
    'qty_base': qtyBase,
    'is_damaged': isDamaged,
  };
}

/// Sealed command union sent to Supabase `sync_push_batch` and queued in Drift.
sealed class SyncEvent {
  const SyncEvent({
    required this.idempotencyKey,
    required this.orgId,
    required this.deviceId,
    required this.occurredAt,
  });

  final String idempotencyKey;
  final String orgId;
  final String deviceId;
  final DateTime occurredAt;

  String get eventType;
  Map<String, dynamic> toPayloadJson();
  List<LocalStockDelta> toLocalDeltas();

  Map<String, dynamic> toRpcJson() => {
    'idempotency_key': idempotencyKey,
    'event_type': eventType,
    'occurred_at': occurredAt.toUtc().toIso8601String(),
    'payload': toPayloadJson(),
  };
}

class ReceiveStockEvent extends SyncEvent {
  const ReceiveStockEvent({
    required super.idempotencyKey,
    required super.orgId,
    required super.deviceId,
    required super.occurredAt,
    required this.targetNodeId,
    required this.lines,
    this.referenceId,
  });

  final String targetNodeId;
  final String? referenceId;
  final List<MovementLinePayload> lines;

  @override
  String get eventType => 'receive_stock';

  @override
  Map<String, dynamic> toPayloadJson() => {
    'target_node_id': targetNodeId,
    if (referenceId != null) 'reference_id': referenceId,
    'lines': lines.map((l) => l.toRpcJson()).toList(),
  };

  @override
  List<LocalStockDelta> toLocalDeltas() => [
    for (final line in lines)
      LocalStockDelta(
        nodeId: targetNodeId,
        productId: line.productId,
        deltaBase: line.qtyBase,
      ),
  ];
}

// Gene - Dec, 20, 2026: add transfer request and cancel sync events
class TransferRequestEvent extends SyncEvent {
  const TransferRequestEvent({
    required super.idempotencyKey,
    required super.orgId,
    required super.deviceId,
    required super.occurredAt,
    required this.transferId,
    required this.transferNo,
    required this.fromNodeId,
    required this.toNodeId,
    required this.lines,
    this.notes,
  });

  final String transferId;
  final String transferNo;
  final String fromNodeId;
  final String toNodeId;
  final String? notes;
  final List<MovementLinePayload> lines;

  @override
  String get eventType => 'transfer_request';

  @override
  Map<String, dynamic> toPayloadJson() => {
    'transfer_id': transferId,
    'transfer_no': transferNo,
    'from_node_id': fromNodeId,
    'to_node_id': toNodeId,
    if (notes != null) 'notes': notes,
    'lines': lines.map((l) => l.toRpcJson()).toList(),
  };

  @override
  List<LocalStockDelta> toLocalDeltas() => const [];
}

class TransferCancelEvent extends SyncEvent {
  const TransferCancelEvent({
    required super.idempotencyKey,
    required super.orgId,
    required super.deviceId,
    required super.occurredAt,
    required this.transferId,
    this.reason,
  });

  final String transferId;
  final String? reason;

  @override
  String get eventType => 'transfer_cancel';

  @override
  Map<String, dynamic> toPayloadJson() => {
    'transfer_id': transferId,
    if (reason != null) 'reason': reason,
  };

  @override
  List<LocalStockDelta> toLocalDeltas() => const [];
}

class TransferDispatchEvent extends SyncEvent {
  const TransferDispatchEvent({
    required super.idempotencyKey,
    required super.orgId,
    required super.deviceId,
    required super.occurredAt,
    required this.transferId,
    required this.transferNo,
    required this.fromNodeId,
    required this.toNodeId,
    required this.lines,
    this.notes,
  });

  final String transferId;
  final String transferNo;
  final String fromNodeId;
  final String toNodeId;
  final String? notes;
  final List<MovementLinePayload> lines;

  @override
  String get eventType => 'transfer_dispatch';

  @override
  Map<String, dynamic> toPayloadJson() => {
    'transfer_id': transferId,
    'transfer_no': transferNo,
    'from_node_id': fromNodeId,
    'to_node_id': toNodeId,
    if (notes != null) 'notes': notes,
    'lines': lines.map((l) => l.toRpcJson()).toList(),
  };

  @override
  List<LocalStockDelta> toLocalDeltas() => [
    for (final line in lines)
      LocalStockDelta(
        nodeId: fromNodeId,
        productId: line.productId,
        deltaBase: -line.qtyBase,
      ),
  ];
}

class TransferReceiveEvent extends SyncEvent {
  const TransferReceiveEvent({
    required super.idempotencyKey,
    required super.orgId,
    required super.deviceId,
    required super.occurredAt,
    required this.transferId,
    required this.toNodeId,
    required this.lines,
  });

  final String transferId;
  final String toNodeId;
  final List<TransferReceiveLinePayload> lines;

  @override
  String get eventType => 'transfer_receive';

  @override
  Map<String, dynamic> toPayloadJson() => {
    'transfer_id': transferId,
    'lines': lines.map((l) => l.toRpcJson()).toList(),
  };

  @override
  List<LocalStockDelta> toLocalDeltas() => [
    for (final line in lines)
      if (line.receivedBase > 0)
        LocalStockDelta(
          nodeId: toNodeId,
          productId: line.productId,
          deltaBase: line.receivedBase,
        ),
  ];
}

class DirectTransferEvent extends SyncEvent {
  const DirectTransferEvent({
    required super.idempotencyKey,
    required super.orgId,
    required super.deviceId,
    required super.occurredAt,
    required this.transferId,
    required this.fromNodeId,
    required this.toNodeId,
    required this.lines,
  });

  final String transferId;
  final String fromNodeId;
  final String toNodeId;
  final List<MovementLinePayload> lines;

  @override
  String get eventType => 'direct_transfer';

  @override
  Map<String, dynamic> toPayloadJson() => {
    'transfer_id': transferId,
    'from_node_id': fromNodeId,
    'to_node_id': toNodeId,
    'lines': lines.map((l) => l.toRpcJson()).toList(),
  };

  @override
  List<LocalStockDelta> toLocalDeltas() => [
    for (final line in lines) ...[
      LocalStockDelta(
        nodeId: fromNodeId,
        productId: line.productId,
        deltaBase: -line.qtyBase,
      ),
      LocalStockDelta(
        nodeId: toNodeId,
        productId: line.productId,
        deltaBase: line.qtyBase,
      ),
    ],
  ];
}

class PosSaleEvent extends SyncEvent {
  const PosSaleEvent({
    required super.idempotencyKey,
    required super.orgId,
    required super.deviceId,
    required super.occurredAt,
    required this.saleId,
    required this.posTerminalId,
    required this.locationNodeId,
    required this.stockNodeId,
    required this.receiptNo,
    required this.totalMinor,
    required this.lines,
  });

  final String saleId;
  final String posTerminalId;
  final String locationNodeId;
  final String stockNodeId;
  final String receiptNo;
  final int totalMinor;
  final List<PosSaleLine> lines;

  @override
  String get eventType => 'pos_sale';

  @override
  Map<String, dynamic> toPayloadJson() => {
    'sale_id': saleId,
    'pos_terminal_id': posTerminalId,
    'receipt_no': receiptNo,
    'total_minor': totalMinor,
    'lines': lines.map((l) => l.toRpcJson()).toList(),
  };

  @override
  List<LocalStockDelta> toLocalDeltas() => [
    for (final line in lines)
      LocalStockDelta(
        nodeId: stockNodeId,
        productId: line.productId,
        deltaBase: -line.qtyBase,
      ),
  ];
}

class PosReturnEvent extends SyncEvent {
  // Gene - Dec, 20, 2026: add markRefunded flag so returns can update original sale status
  const PosReturnEvent({
    required super.idempotencyKey,
    required super.orgId,
    required super.deviceId,
    required super.occurredAt,
    required this.posTerminalId,
    required this.stockNodeId,
    required this.lines,
    this.originalSaleId,
    this.markRefunded = false,
  });

  final String posTerminalId;
  final String stockNodeId;
  final String? originalSaleId;
  final List<PosReturnLinePayload> lines;
  final bool markRefunded;

  @override
  String get eventType => 'pos_return';

  @override
  Map<String, dynamic> toPayloadJson() => {
    'pos_terminal_id': posTerminalId,
    if (originalSaleId != null) 'original_sale_id': originalSaleId,
    'mark_refunded': markRefunded,
    'lines': lines.map((l) => l.toRpcJson()).toList(),
  };

  @override
  List<LocalStockDelta> toLocalDeltas() => [
    for (final line in lines)
      if (!line.isDamaged)
        LocalStockDelta(
          nodeId: stockNodeId,
          productId: line.productId,
          deltaBase: line.qtyBase,
        ),
  ];
}
// class PosReturnEvent extends SyncEvent {
//   const PosReturnEvent({
//     required super.idempotencyKey,
//     required super.orgId,
//     required super.deviceId,
//     required super.occurredAt,
//     required this.posTerminalId,
//     required this.stockNodeId,
//     required this.lines,
//     this.originalSaleId,
//   });
//
//   final String posTerminalId;
//   final String stockNodeId;
//   final String? originalSaleId;
//   final List<PosReturnLinePayload> lines;
//
//   @override
//   String get eventType => 'pos_return';
//
//   @override
//   Map<String, dynamic> toPayloadJson() => {
//         'pos_terminal_id': posTerminalId,
//         if (originalSaleId != null) 'original_sale_id': originalSaleId,
//         'lines': lines.map((l) => l.toRpcJson()).toList(),
//       };
//
//   @override
//   List<LocalStockDelta> toLocalDeltas() => [
//         for (final line in lines)
//           if (!line.isDamaged)
//             LocalStockDelta(
//               nodeId: stockNodeId,
//               productId: line.productId,
//               deltaBase: line.qtyBase,
//             ),
//       ];
// }

class StockAdjustmentEvent extends SyncEvent {
  const StockAdjustmentEvent({
    required super.idempotencyKey,
    required super.orgId,
    required super.deviceId,
    required super.occurredAt,
    required this.targetNodeId,
    required this.productId,
    required this.deltaBase,
    this.reason = 'adjustment',
    this.note,
  });

  final String targetNodeId;
  final String productId;
  final int deltaBase;
  final String reason;
  final String? note;

  @override
  String get eventType => 'stock_adjustment';

  @override
  Map<String, dynamic> toPayloadJson() => {
    'target_node_id': targetNodeId,
    'product_id': productId,
    'delta_base': deltaBase,
    'reason': reason,
    if (note != null) 'note': note,
  };

  @override
  List<LocalStockDelta> toLocalDeltas() => [
    LocalStockDelta(
      nodeId: targetNodeId,
      productId: productId,
      deltaBase: deltaBase,
    ),
  ];
}

enum SyncAckStatus {
  applied('applied'),
  duplicate('duplicate'),
  rejected('rejected');

  const SyncAckStatus(this.wire);
  final String wire;

  static SyncAckStatus fromWire(String value) {
    for (final s in SyncAckStatus.values) {
      if (s.wire == value) return s;
    }
    throw ArgumentError.value(value, 'value', 'Unknown SyncAckStatus');
  }
}

class SyncEventAck {
  const SyncEventAck({
    required this.idempotencyKey,
    required this.status,
    this.errorCode,
    this.errorMessage,
    this.serverSyncSeq,
  });

  final String idempotencyKey;
  final SyncAckStatus status;
  final String? errorCode;
  final String? errorMessage;
  final int? serverSyncSeq;

  factory SyncEventAck.fromJson(Map<String, dynamic> json) {
    return SyncEventAck(
      idempotencyKey: json['idempotency_key'] as String,
      status: SyncAckStatus.fromWire(json['status'] as String),
      errorCode: json['error_code'] as String?,
      errorMessage: json['error_message'] as String?,
      serverSyncSeq: (json['server_sync_seq'] as num?)?.toInt(),
    );
  }
}

class ServerStockBalance {
  const ServerStockBalance({
    required this.orgId,
    required this.nodeId,
    required this.productId,
    required this.onHandBase,
    required this.syncSeq,
    this.updatedAt,
  });

  final String orgId;
  final String nodeId;
  final String productId;
  final int onHandBase;
  final int syncSeq;
  final DateTime? updatedAt;

  factory ServerStockBalance.fromJson(Map<String, dynamic> json) {
    return ServerStockBalance(
      orgId: json['org_id'] as String,
      nodeId: json['node_id'] as String,
      productId: json['product_id'] as String,
      onHandBase: (json['on_hand_base'] as num).toInt(),
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }
}

// Gene - Dec, 25, 2026: model deleted master rows emitted by sync_pull_changes
class SyncTombstone {
  const SyncTombstone({
    required this.tableName,
    required this.recordId,
    required this.syncSeq,
  });

  final String tableName;
  final String recordId;
  final int syncSeq;

  factory SyncTombstone.fromJson(Map<String, dynamic> json) {
    return SyncTombstone(
      tableName: json['table_name'] as String,
      recordId: json['record_id'] as String,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class SyncPullResponse {
  // Gene - Dec, 25, 2026: include tombstones list so offline Drift caches drop deleted rows
  const SyncPullResponse({
    required this.nextCursor,
    required this.hasMore,
    this.stockNodes = const [],
    this.posTerminals = const [],
    this.products = const [],
    this.productUoms = const [],
    this.productBarcodes = const [],
    this.stockBalances = const [],
    this.stockTransfers = const [],
    this.stockTransferLines = const [],
    this.stockDiscrepancies = const [],
    this.tombstones = const [],
  });

  final int nextCursor;
  final bool hasMore;
  final List<StockNode> stockNodes;
  final List<PosTerminal> posTerminals;
  final List<Product> products;
  final List<ProductUom> productUoms;
  final List<ProductBarcode> productBarcodes;
  final List<ServerStockBalance> stockBalances;
  final List<StockTransfer> stockTransfers;
  final List<StockTransferLine> stockTransferLines;
  final List<StockDiscrepancy> stockDiscrepancies;
  final List<SyncTombstone> tombstones;

  factory SyncPullResponse.fromJson(Map<String, dynamic> json) {
    final changes = (json['changes'] as Map<String, dynamic>?) ?? const {};
    List<T> parseList<T>(
      String key,
      T Function(Map<String, dynamic>) fromJson,
    ) {
      final raw = changes[key] as List<dynamic>? ?? const [];
      return raw
          .map((e) => fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }

    return SyncPullResponse(
      nextCursor: (json['next_cursor'] as num).toInt(),
      hasMore: json['has_more'] as bool? ?? false,
      stockNodes: parseList('stock_nodes', StockNode.fromJson),
      posTerminals: parseList('pos_terminals', PosTerminal.fromJson),
      products: parseList('products', Product.fromJson),
      productUoms: parseList('product_uoms', ProductUom.fromJson),
      productBarcodes: parseList('product_barcodes', ProductBarcode.fromJson),
      stockBalances: parseList('stock_balances', ServerStockBalance.fromJson),
      stockTransfers: parseList('stock_transfers', StockTransfer.fromJson),
      stockTransferLines: parseList(
        'stock_transfer_lines',
        StockTransferLine.fromJson,
      ),
      stockDiscrepancies: parseList(
        'stock_discrepancies',
        StockDiscrepancy.fromJson,
      ),
      tombstones: parseList('tombstones', SyncTombstone.fromJson),
    );
  }
}
// class SyncPullResponse {
//   const SyncPullResponse({
//     required this.nextCursor,
//     required this.hasMore,
//     this.stockNodes = const [],
//     this.posTerminals = const [],
//     this.products = const [],
//     this.productUoms = const [],
//     this.productBarcodes = const [],
//     this.stockBalances = const [],
//     this.stockTransfers = const [],
//     this.stockTransferLines = const [],
//     this.stockDiscrepancies = const [],
//   });
//   ...
// }
