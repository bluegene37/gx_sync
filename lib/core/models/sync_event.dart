// Gene - Dec, 25, 2026: import OrgSettings for synced org-level pull pages
import 'package:genexync/core/models/org_settings.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/models/inventory_balance.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/stock_transfer.dart';
// Gene - Dec, 25, 2026: import Milestone 5 warehouse ops and Milestone 6 analytics models
import 'package:genexync/core/models/analytics_models.dart';
import 'package:genexync/core/models/warehouse_ops.dart';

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
  // Gene - Dec, 25, 2026: include commercial POS shift, tax, discount, tender, change, and split payment fields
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
    this.shiftId,
    this.subtotalMinor = 0,
    this.discountMinor = 0,
    this.taxMinor = 0,
    this.taxInclusive = false,
    this.tenderedMinor = 0,
    this.changeMinor = 0,
    this.customerName,
    this.notes,
    this.payments = const [],
  });

  final String saleId;
  final String posTerminalId;
  final String locationNodeId;
  final String stockNodeId;
  final String receiptNo;
  final int totalMinor;
  final List<PosSaleLine> lines;
  final String? shiftId;
  final int subtotalMinor;
  final int discountMinor;
  final int taxMinor;
  final bool taxInclusive;
  final int tenderedMinor;
  final int changeMinor;
  final String? customerName;
  final String? notes;
  final List<PosSalePayment> payments;

  @override
  String get eventType => 'pos_sale';

  @override
  Map<String, dynamic> toPayloadJson() => {
    'sale_id': saleId,
    'pos_terminal_id': posTerminalId,
    'receipt_no': receiptNo,
    'total_minor': totalMinor,
    if (shiftId != null) 'shift_id': shiftId,
    if (subtotalMinor > 0) 'subtotal_minor': subtotalMinor,
    if (discountMinor > 0) 'discount_minor': discountMinor,
    if (taxMinor > 0) 'tax_minor': taxMinor,
    'tax_inclusive': taxInclusive,
    if (tenderedMinor > 0) 'tendered_minor': tenderedMinor,
    if (changeMinor > 0) 'change_minor': changeMinor,
    if (customerName != null && customerName!.trim().isNotEmpty)
      'customer_name': customerName!.trim(),
    if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
    if (payments.isNotEmpty)
      'payments': payments.map((p) => p.toRpcJson()).toList(),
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

// Gene - Dec, 25, 2026: Milestone 5 sync events for stocktake commit, PO goods receipt, and lot quarantine
class StocktakeCommitLinePayload {
  const StocktakeCommitLinePayload({
    required this.productId,
    required this.expectedBase,
    required this.countedBase,
  });

  final String productId;
  final int expectedBase;
  final int countedBase;

  int get varianceBase => countedBase - expectedBase;

  Map<String, dynamic> toRpcJson() => {
    'product_id': productId,
    'expected_base': expectedBase,
    'counted_base': countedBase,
  };
}

class StocktakeCommitEvent extends SyncEvent {
  const StocktakeCommitEvent({
    required super.idempotencyKey,
    required super.orgId,
    required super.deviceId,
    required super.occurredAt,
    required this.sessionId,
    required this.sessionNo,
    required this.nodeId,
    required this.lines,
    this.notes = '',
  });

  final String sessionId;
  final String sessionNo;
  final String nodeId;
  final List<StocktakeCommitLinePayload> lines;
  final String notes;

  @override
  String get eventType => 'stocktake_commit';

  @override
  Map<String, dynamic> toPayloadJson() => {
    'session_id': sessionId,
    'session_no': sessionNo,
    'node_id': nodeId,
    if (notes.trim().isNotEmpty) 'notes': notes.trim(),
    'lines': lines.map((l) => l.toRpcJson()).toList(),
  };

  @override
  List<LocalStockDelta> toLocalDeltas() => [
    for (final line in lines)
      if (line.varianceBase != 0)
        LocalStockDelta(
          nodeId: nodeId,
          productId: line.productId,
          deltaBase: line.varianceBase,
        ),
  ];
}

class PoReceiveLinePayload {
  const PoReceiveLinePayload({
    required this.productId,
    required this.receivedBase,
    this.lotCode,
    this.expiresAt,
  });

  final String productId;
  final int receivedBase;
  final String? lotCode;
  final DateTime? expiresAt;

  Map<String, dynamic> toRpcJson() => {
    'product_id': productId,
    'received_base': receivedBase,
    if (lotCode != null && lotCode!.trim().isNotEmpty)
      'lot_code': lotCode!.trim(),
    if (expiresAt != null) 'expires_at': expiresAt!.toUtc().toIso8601String(),
  };
}

class PoReceiveEvent extends SyncEvent {
  const PoReceiveEvent({
    required super.idempotencyKey,
    required super.orgId,
    required super.deviceId,
    required super.occurredAt,
    required this.poId,
    required this.targetNodeId,
    required this.lines,
  });

  final String poId;
  final String targetNodeId;
  final List<PoReceiveLinePayload> lines;

  @override
  String get eventType => 'po_receive';

  @override
  Map<String, dynamic> toPayloadJson() => {
    'po_id': poId,
    'target_node_id': targetNodeId,
    'lines': lines.map((l) => l.toRpcJson()).toList(),
  };

  @override
  List<LocalStockDelta> toLocalDeltas() => [
    for (final line in lines)
      if (line.receivedBase > 0)
        LocalStockDelta(
          nodeId: targetNodeId,
          productId: line.productId,
          deltaBase: line.receivedBase,
        ),
  ];
}

class LotQuarantineEvent extends SyncEvent {
  const LotQuarantineEvent({
    required super.idempotencyKey,
    required super.orgId,
    required super.deviceId,
    required super.occurredAt,
    required this.nodeId,
    required this.lotId,
    required this.productId,
    required this.qtyBase,
    this.note = '',
  });

  final String nodeId;
  final String lotId;
  final String productId;
  final int qtyBase;
  final String note;

  @override
  String get eventType => 'lot_quarantine';

  @override
  Map<String, dynamic> toPayloadJson() => {
    'node_id': nodeId,
    'lot_id': lotId,
    'product_id': productId,
    if (note.trim().isNotEmpty) 'note': note.trim(),
  };

  @override
  List<LocalStockDelta> toLocalDeltas() => qtyBase > 0
      ? [
          LocalStockDelta(
            nodeId: nodeId,
            productId: productId,
            deltaBase: -qtyBase,
          ),
        ]
      : const [];
}

class SyncPullResponse {
  // Gene - Dec, 25, 2026: include tombstones, orgSettings, productCategories, and Milestone 5 warehouse ops in pull pages
  const SyncPullResponse({
    required this.nextCursor,
    required this.hasMore,
    this.orgSettings = const [],
    this.productCategories = const [],
    this.stockNodes = const [],
    this.posTerminals = const [],
    this.products = const [],
    this.productUoms = const [],
    this.productBarcodes = const [],
    this.stockBalances = const [],
    this.stockTransfers = const [],
    this.stockTransferLines = const [],
    this.stockDiscrepancies = const [],
    this.nodeReorderPolicies = const [],
    this.suppliers = const [],
    this.purchaseOrders = const [],
    this.purchaseOrderLines = const [],
    this.inventoryLots = const [],
    this.lotBalances = const [],
    this.stocktakeSessions = const [],
    this.stocktakeLines = const [],
    this.stockValuations = const [],
    this.tombstones = const [],
  });

  final int nextCursor;
  final bool hasMore;
  final List<OrgSettings> orgSettings;
  final List<ProductCategory> productCategories;
  final List<StockNode> stockNodes;
  final List<PosTerminal> posTerminals;
  final List<Product> products;
  final List<ProductUom> productUoms;
  final List<ProductBarcode> productBarcodes;
  final List<ServerStockBalance> stockBalances;
  final List<StockTransfer> stockTransfers;
  final List<StockTransferLine> stockTransferLines;
  final List<StockDiscrepancy> stockDiscrepancies;
  final List<NodeReorderPolicy> nodeReorderPolicies;
  final List<Supplier> suppliers;
  final List<PurchaseOrder> purchaseOrders;
  final List<PurchaseOrderLine> purchaseOrderLines;
  final List<InventoryLot> inventoryLots;
  final List<LotBalance> lotBalances;
  final List<StocktakeSession> stocktakeSessions;
  final List<StocktakeLine> stocktakeLines;
  final List<StockValuation> stockValuations;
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
      orgSettings: parseList('org_settings', OrgSettings.fromJson),
      productCategories: parseList(
        'product_categories',
        ProductCategory.fromJson,
      ),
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
      nodeReorderPolicies: parseList(
        'node_reorder_policies',
        NodeReorderPolicy.fromJson,
      ),
      suppliers: parseList('suppliers', Supplier.fromJson),
      purchaseOrders: parseList('purchase_orders', PurchaseOrder.fromJson),
      purchaseOrderLines: parseList(
        'purchase_order_lines',
        PurchaseOrderLine.fromJson,
      ),
      inventoryLots: parseList('inventory_lots', InventoryLot.fromJson),
      lotBalances: parseList('lot_balances', LotBalance.fromJson),
      stocktakeSessions: parseList(
        'stocktake_sessions',
        StocktakeSession.fromJson,
      ),
      stocktakeLines: parseList('stocktake_lines', StocktakeLine.fromJson),
      stockValuations: parseList('stock_valuations', StockValuation.fromJson),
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
