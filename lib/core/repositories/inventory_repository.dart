// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/pos_sale.dart';
// Gene - Dec, 25, 2026: import PosSalePayment for commercial POS split-tender checkout
import 'package:genexync/core/models/pos_shift.dart';
// Gene - Dec, 30, 2026: import serial/kit models for virtual kit explosion and serial tracking
import 'package:genexync/core/models/serial_kit_models.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/stock_transfer.dart';
import 'package:genexync/core/models/sync_event.dart';
// Gene - Dec, 6, 2026: support direct online push when device Offline Mode is off
import 'package:genexync/core/services/connectivity_service.dart';
import 'package:genexync/core/services/supabase_sync_service.dart';
import 'package:uuid/uuid.dart';

// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/models/pos_sale.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/models/stock_transfer.dart';
// import 'package:gx_sync/core/models/sync_event.dart';
// import 'package:gx_sync/core/services/connectivity_service.dart';
// import 'package:gx_sync/core/services/supabase_sync_service.dart';

class OfflineModeDisabledException implements Exception {
  const OfflineModeDisabledException(this.message);
  final String message;

  @override
  String toString() => 'OfflineModeDisabledException: $message';
}

class RemoteWriteRejectedException implements Exception {
  const RemoteWriteRejectedException(this.message, {this.errorCode});
  final String message;
  final String? errorCode;

  @override
  String toString() => errorCode == null
      ? 'RemoteWriteRejectedException: $message'
      : 'RemoteWriteRejectedException($errorCode): $message';
}

class MovementLineInput {
  // Gene - Dec, 30, 2026: carry optional serialNos for serialized receive and transfers
  const MovementLineInput({
    required this.productId,
    required this.inputQty,
    this.uomId,
    this.serialNos = const [],
  });

  final String productId;
  final String? uomId;
  final int inputQty;
  final List<String> serialNos;
}

class TransferReceiveLineInput {
  const TransferReceiveLineInput({
    required this.productId,
    required this.receivedBase,
    this.damagedBase = 0,
    this.serialNos = const [],
    this.damagedSerialNos = const [],
  });

  final String productId;
  final int receivedBase;
  final int damagedBase;
  final List<String> serialNos;
  final List<String> damagedSerialNos;
}

class PosSaleLineInput {
  const PosSaleLineInput({
    required this.productId,
    required this.inputQty,
    this.productUomId,
    this.unitPriceMinorOverride,
    this.discountMinor = 0,
    this.taxMinor = 0,
    this.serialNos = const [],
  });

  final String productId;
  final String? productUomId;
  final int inputQty;
  final int? unitPriceMinorOverride;
  final int discountMinor;
  final int taxMinor;
  final List<String> serialNos;
}

class PosReturnLineInput {
  const PosReturnLineInput({
    required this.productId,
    required this.inputQty,
    this.productUomId,
    this.isDamaged = false,
    this.serialNos = const [],
  });

  final String productId;
  final String? productUomId;
  final int inputQty;
  final bool isDamaged;
  final List<String> serialNos;
}

// Gene - Dec, 6, 2026: route writes through Drift outbox when Offline Mode is on, or directly to Supabase when off
class InventoryRepository {
  // Gene - Dec, 6, 2026: drop redundant type annotation on initializing formal
  InventoryRepository(
    this._db, {
    Uuid? uuid,
    this.onLocalMutation,
    this.remote,
    this.connectivity,
    this._isOfflineModeEnabled,
    this.onOnlineWriteCommitted,
  }) : _uuid = uuid ?? const Uuid();

  // InventoryRepository(
  //   this._db, {
  //   Uuid? uuid,
  //   this.onLocalMutation,
  //   this.remote,
  //   this.connectivity,
  //   Future<bool> Function()? this._isOfflineModeEnabled,
  //   this.onOnlineWriteCommitted,
  // }) : _uuid = uuid ?? const Uuid();

  // InventoryRepository(
  //   this._db, {
  //   Uuid? uuid,
  //   this.onLocalMutation,
  //   this.remote,
  //   this.connectivity,
  //   Future<bool> Function()? isOfflineModeEnabled,
  //   this.onOnlineWriteCommitted,
  // })  : _uuid = uuid ?? const Uuid(),
  //       _isOfflineModeEnabled = isOfflineModeEnabled;

  // Gene - Dec, 25, 2026: cap input and base quantities so JS/int math never overflows
  static const int maxInputQty = 1000000000;
  static const int maxBaseQty = 1000000000000;

  final AppDatabase _db;
  final Uuid _uuid;
  final void Function()? onLocalMutation;
  final SyncRemoteService? remote;
  final ConnectivityMonitor? connectivity;
  final Future<bool> Function()? _isOfflineModeEnabled;
  final Future<void> Function()? onOnlineWriteCommitted;

  Future<void> _dispatchEvent(
    SyncEvent event, {
    Future<void> Function()? extraLocalWrites,
  }) async {
    final offlineEnabled =
        await (_isOfflineModeEnabled?.call() ??
            _db.settingsDao.getOfflineModeEnabled());

    if (offlineEnabled) {
      await _db.syncOutboxDao.enqueueEvent(
        event,
        extraLocalWrites: extraLocalWrites,
      );
      onLocalMutation?.call();
      return;
    }

    // Online-only mode: require network + remote service and wait for server ack
    final remoteService = remote;
    if (remoteService == null) {
      throw const OfflineModeDisabledException(
        'Offline Mode is off and no Supabase remote service is configured.',
      );
    }

    if (connectivity != null && !(await connectivity!.isOnline())) {
      throw const OfflineModeDisabledException(
        'Internet connection is required while Offline Mode is turned off.',
      );
    }

    final acks = await remoteService.pushBatch(
      orgId: event.orgId,
      deviceId: event.deviceId,
      events: [event.toRpcJson()],
    );

    if (acks.isEmpty) {
      throw const RemoteWriteRejectedException(
        'Server returned no acknowledgement for event.',
      );
    }

    final ack = acks.first;
    if (ack.status == SyncAckStatus.rejected) {
      throw RemoteWriteRejectedException(
        ack.errorMessage ?? 'Server rejected inventory event.',
        errorCode: ack.errorCode,
      );
    }

    if (extraLocalWrites != null) {
      await extraLocalWrites();
    }
    if (onOnlineWriteCommitted != null) {
      await onOnlineWriteCommitted!();
    }
  }

  // /// Offline-first write layer for inventory movements, transfers, and POS checkouts.
  // class InventoryRepository {
  //   InventoryRepository(
  //     this._db, {
  //     Uuid? uuid,
  //     this.onLocalMutation,
  //   }) : _uuid = uuid ?? const Uuid();
  //
  //   // Gene - Dec, 25, 2026: cap input and base quantities so JS/int math never overflows
  //   final AppDatabase _db;
  //   final Uuid _uuid;
  //   final void Function()? onLocalMutation;

  Future<String> receiveStock({
    required String orgId,
    required String targetNodeId,
    required List<MovementLineInput> lines,
    required String deviceId,
    String? referenceId,
    DateTime? occurredAt,
  }) async {
    final resolvedLines = await _resolveMovementLines(orgId, lines);
    final now = (occurredAt ?? DateTime.now()).toUtc();
    final idemKey = _uuid.v7();

    // Gene - Dec, 6, 2026: send through shared _dispatchEvent so Online-Only and Offline modes behave consistently
    await _dispatchEvent(
      ReceiveStockEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: now,
        targetNodeId: targetNodeId,
        referenceId: referenceId,
        lines: resolvedLines,
      ),
      extraLocalWrites: () async {
        for (final l in resolvedLines) {
          if (l.serialNos.isNotEmpty) {
            final prod = await _db.catalogDao.getProductById(
              orgId,
              l.productId,
            );
            await _db.serialKitDao.applyLocalSerialReceive(
              orgId: orgId,
              productId: l.productId,
              nodeId: targetNodeId,
              serialNos: l.serialNos,
              unitCostMinor: prod?.costMinor ?? 0,
              now: now,
            );
          }
        }
      },
    );
    return idemKey;
  }

  Future<StockTransfer> dispatchTransfer({
    required String orgId,
    required String fromNodeId,
    required String toNodeId,
    required List<MovementLineInput> lines,
    required String deviceId,
    String? transferId,
    String? transferNo,
    String? notes,
    DateTime? occurredAt,
  }) async {
    if (fromNodeId == toNodeId) {
      throw ArgumentError('fromNodeId and toNodeId must be different');
    }

    final resolvedLines = await _resolveMovementLines(orgId, lines);
    final now = (occurredAt ?? DateTime.now()).toUtc();
    final id = transferId ?? _uuid.v7();
    final code = transferNo ?? 'TRF-${id.substring(0, 8).toUpperCase()}';
    final idemKey = _uuid.v7();

    // Gene - Dec, 20, 2026: reuse client line UUIDs across optimistic rows and server RPC
    final linesWithIds = [
      for (final line in resolvedLines)
        MovementLinePayload(
          lineId: line.lineId ?? _uuid.v7(),
          productId: line.productId,
          inputUomId: line.inputUomId,
          inputQty: line.inputQty,
          qtyBase: line.qtyBase,
          requestedBase: line.requestedBase ?? line.qtyBase,
          serialNos: line.serialNos,
        ),
    ];

    final transfer = StockTransfer(
      id: id,
      orgId: orgId,
      transferNo: code,
      fromNodeId: fromNodeId,
      toNodeId: toNodeId,
      status: TransferStatus.dispatched,
      notes: notes,
      dispatchedAt: now,
    );

    final optimisticLines = [
      for (final line in linesWithIds)
        StockTransferLine(
          id: line.lineId!,
          orgId: orgId,
          transferId: id,
          productId: line.productId,
          inputUomId: line.inputUomId,
          requestedBase: line.requestedBase ?? line.qtyBase,
          dispatchedBase: line.qtyBase,
          receivedBase: 0,
          damagedBase: 0,
          serialNos: line.serialNos,
        ),
    ];

    // Gene - Dec, 20, 2026: store pendingOutboxKey so rejected dispatches roll back locally
    await _dispatchEvent(
      TransferDispatchEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: now,
        transferId: id,
        transferNo: code,
        fromNodeId: fromNodeId,
        toNodeId: toNodeId,
        notes: notes,
        lines: linesWithIds,
      ),
      extraLocalWrites: () async {
        await _db.transferDao.upsertOptimisticTransfer(
          transfer,
          optimisticLines,
          pendingOutboxKey: idemKey,
        );
        for (final l in linesWithIds) {
          if (l.serialNos.isNotEmpty) {
            await _db.serialKitDao.applyLocalSerialStatus(
              orgId: orgId,
              productId: l.productId,
              serialNos: l.serialNos,
              status: SerialStatus.inTransit,
              nodeId: null,
              now: now,
            );
          }
        }
      },
    );
    // // Gene - Dec, 6, 2026: route transfer dispatch through _dispatchEvent
    // await _dispatchEvent(
    //   TransferDispatchEvent(
    //     idempotencyKey: idemKey,
    //     orgId: orgId,
    //     deviceId: deviceId,
    //     occurredAt: now,
    //     transferId: id,
    //     transferNo: code,
    //     fromNodeId: fromNodeId,
    //     toNodeId: toNodeId,
    //     notes: notes,
    //     lines: resolvedLines,
    //   ),
    //   extraLocalWrites: () =>
    //       _db.transferDao.upsertOptimisticTransfer(transfer, optimisticLines),
    // );
    return transfer;
  }

  // Gene - Dec, 20, 2026: support requesting and cancelling transfers before dispatch
  Future<StockTransfer> requestTransfer({
    required String orgId,
    required String fromNodeId,
    required String toNodeId,
    required List<MovementLineInput> lines,
    required String deviceId,
    String? transferId,
    String? transferNo,
    String? notes,
    DateTime? occurredAt,
  }) async {
    if (fromNodeId == toNodeId) {
      throw ArgumentError('fromNodeId and toNodeId must be different');
    }

    final resolvedLines = await _resolveMovementLines(orgId, lines);
    final now = (occurredAt ?? DateTime.now()).toUtc();
    final id = transferId ?? _uuid.v7();
    final code = transferNo ?? 'REQ-${id.substring(0, 8).toUpperCase()}';
    final idemKey = _uuid.v7();

    final linesWithIds = [
      for (final line in resolvedLines)
        MovementLinePayload(
          lineId: line.lineId ?? _uuid.v7(),
          productId: line.productId,
          inputUomId: line.inputUomId,
          inputQty: line.inputQty,
          qtyBase: line.qtyBase,
          requestedBase: line.qtyBase,
        ),
    ];

    final transfer = StockTransfer(
      id: id,
      orgId: orgId,
      transferNo: code,
      fromNodeId: fromNodeId,
      toNodeId: toNodeId,
      status: TransferStatus.requested,
      notes: notes,
    );

    final optimisticLines = [
      for (final line in linesWithIds)
        StockTransferLine(
          id: line.lineId!,
          orgId: orgId,
          transferId: id,
          productId: line.productId,
          inputUomId: line.inputUomId,
          requestedBase: line.qtyBase,
          dispatchedBase: 0,
          receivedBase: 0,
          damagedBase: 0,
        ),
    ];

    await _dispatchEvent(
      TransferRequestEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: now,
        transferId: id,
        transferNo: code,
        fromNodeId: fromNodeId,
        toNodeId: toNodeId,
        notes: notes,
        lines: linesWithIds,
      ),
      extraLocalWrites: () => _db.transferDao.upsertOptimisticTransfer(
        transfer,
        optimisticLines,
        pendingOutboxKey: idemKey,
      ),
    );
    return transfer;
  }

  Future<String> cancelTransfer({
    required String orgId,
    required String transferId,
    required String deviceId,
    String? reason,
    DateTime? occurredAt,
  }) async {
    final idemKey = _uuid.v7();
    await _dispatchEvent(
      TransferCancelEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: (occurredAt ?? DateTime.now()).toUtc(),
        transferId: transferId,
        reason: reason,
      ),
      extraLocalWrites: () => _db.transferDao.markOptimisticTransferCancelled(
        orgId: orgId,
        transferId: transferId,
        outboxKey: idemKey,
        reason: reason,
      ),
    );
    return idemKey;
  }

  Future<String> receiveTransfer({
    required String orgId,
    required String transferId,
    required String toNodeId,
    required List<TransferReceiveLineInput> lines,
    required String deviceId,
    DateTime? occurredAt,
  }) async {
    if (lines.isEmpty) {
      throw ArgumentError.value(
        lines,
        'lines',
        'At least one line is required',
      );
    }
    // Gene - Dec, 25, 2026: reject overflow quantities on transfer receive
    for (final line in lines) {
      if (line.receivedBase < 0 || line.damagedBase < 0) {
        throw ArgumentError('receivedBase and damagedBase must be >= 0');
      }
      if (line.receivedBase > maxBaseQty ||
          line.damagedBase > maxBaseQty ||
          line.receivedBase + line.damagedBase > maxBaseQty) {
        throw ArgumentError('receivedBase + damagedBase exceeds max limit');
      }
    }
    // for (final line in lines) {
    //   if (line.receivedBase < 0 || line.damagedBase < 0) {
    //     throw ArgumentError('receivedBase and damagedBase must be >= 0');
    //   }
    // }

    final existingLines = await _db.transferDao.getTransferLines(
      orgId,
      transferId,
    );
    final byProduct = {for (final l in existingLines) l.productId: l};
    var hasVariance = false;
    for (final input in lines) {
      final orig = byProduct[input.productId];
      if (orig != null) {
        final shortage =
            orig.dispatchedBase - input.receivedBase - input.damagedBase;
        if (input.damagedBase > 0 || shortage > 0) {
          hasVariance = true;
        }
      }
    }
    final optimisticStatus = hasVariance
        ? TransferStatus.partiallyReceived
        : TransferStatus.received;
    final now = (occurredAt ?? DateTime.now()).toUtc();
    final idemKey = _uuid.v7();

    // Gene - Dec, 20, 2026: mark local transfer received so offline users cannot double-receive it
    await _dispatchEvent(
      TransferReceiveEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: now,
        transferId: transferId,
        toNodeId: toNodeId,
        lines: [
          for (final l in lines)
            TransferReceiveLinePayload(
              productId: l.productId,
              receivedBase: l.receivedBase,
              damagedBase: l.damagedBase,
              serialNos: l.serialNos,
              damagedSerialNos: l.damagedSerialNos,
            ),
        ],
      ),
      extraLocalWrites: () async {
        await _db.transferDao.markOptimisticTransferReceived(
          orgId: orgId,
          transferId: transferId,
          outboxKey: idemKey,
          optimisticStatus: optimisticStatus,
          receivedAt: now,
          lines: [
            for (final l in lines)
              (
                productId: l.productId,
                receivedBase: l.receivedBase,
                damagedBase: l.damagedBase,
              ),
          ],
        );
        for (final l in lines) {
          if (l.serialNos.isNotEmpty) {
            await _db.serialKitDao.applyLocalSerialStatus(
              orgId: orgId,
              productId: l.productId,
              serialNos: l.serialNos,
              status: SerialStatus.inStock,
              nodeId: toNodeId,
              now: now,
            );
          }
          if (l.damagedSerialNos.isNotEmpty) {
            await _db.serialKitDao.applyLocalSerialStatus(
              orgId: orgId,
              productId: l.productId,
              serialNos: l.damagedSerialNos,
              status: SerialStatus.quarantined,
              nodeId: null,
              now: now,
            );
          }
        }
      },
    );
    // // Gene - Dec, 6, 2026: route transfer receive through _dispatchEvent
    // await _dispatchEvent(
    //   TransferReceiveEvent(
    //     idempotencyKey: idemKey,
    //     orgId: orgId,
    //     deviceId: deviceId,
    //     occurredAt: (occurredAt ?? DateTime.now()).toUtc(),
    //     transferId: transferId,
    //     toNodeId: toNodeId,
    //     lines: [
    //       for (final l in lines)
    //         TransferReceiveLinePayload(
    //           productId: l.productId,
    //           receivedBase: l.receivedBase,
    //           damagedBase: l.damagedBase,
    //         ),
    //     ],
    //   ),
    // );
    return idemKey;
  }

  /// Single-step transfer for fast in-building moves (e.g. Dept <-> POS Station).
  Future<String> directTransfer({
    required String orgId,
    required String fromNodeId,
    required String toNodeId,
    required List<MovementLineInput> lines,
    required String deviceId,
    DateTime? occurredAt,
  }) async {
    if (fromNodeId == toNodeId) {
      throw ArgumentError('fromNodeId and toNodeId must be different');
    }

    final resolvedLines = await _resolveMovementLines(orgId, lines);
    final now = (occurredAt ?? DateTime.now()).toUtc();
    final idemKey = _uuid.v7();
    final transferId = _uuid.v7();

    // Gene - Dec, 6, 2026: route direct transfer through _dispatchEvent
    await _dispatchEvent(
      DirectTransferEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: now,
        transferId: transferId,
        fromNodeId: fromNodeId,
        toNodeId: toNodeId,
        lines: resolvedLines,
      ),
      extraLocalWrites: () async {
        for (final l in resolvedLines) {
          if (l.serialNos.isNotEmpty) {
            await _db.serialKitDao.applyLocalSerialStatus(
              orgId: orgId,
              productId: l.productId,
              serialNos: l.serialNos,
              status: SerialStatus.inStock,
              nodeId: toNodeId,
              now: now,
            );
          }
        }
      },
    );
    // await _db.syncOutboxDao.enqueueEvent(
    //   DirectTransferEvent(
    //     idempotencyKey: idemKey,
    //     orgId: orgId,
    //     deviceId: deviceId,
    //     occurredAt: (occurredAt ?? DateTime.now()).toUtc(),
    //     transferId: transferId,
    //     fromNodeId: fromNodeId,
    //     toNodeId: toNodeId,
    //     lines: resolvedLines,
    //   ),
    // );
    // onLocalMutation?.call();
    return idemKey;
  }

  /// Records a completed POS sale offline against the terminal's configured stockNodeId.
  // Gene - Dec, 25, 2026: support commercial POS shift, discounts, tax, split tender payments, customer, and COGS snapshot
  Future<PosSale> recordPosSale({
    required String orgId,
    required PosTerminal terminal,
    required List<PosSaleLineInput> lines,
    required String deviceId,
    String? receiptNo,
    DateTime? soldAt,
    String? shiftId,
    int discountMinor = 0,
    int taxMinor = 0,
    bool taxInclusive = false,
    List<PosSalePayment> payments = const [],
    // Gene - Dec, 30, 2026: support customerId, promoCode, loyalty points, and authorizerUserId on POS sales
    String? customerId,
    String? customerName,
    String? promoCode,
    int loyaltyPointsRedeemed = 0,
    int? loyaltyPointsEarned,
    String? authorizerUserId,
    String? notes,
  }) async {
    if (lines.isEmpty) {
      throw ArgumentError.value(
        lines,
        'lines',
        'Sale must have at least one line',
      );
    }

    final resolvedLines = <PosSaleLine>[];
    final localStockDeltas = <LocalStockDelta>[];
    final serialSoldLines = <({String productId, List<String> serialNos})>[];
    var subtotalMinor = 0;

    for (final input in lines) {
      if (input.inputQty <= 0) {
        throw ArgumentError.value(input.inputQty, 'inputQty', 'Must be > 0');
      }

      final product = await _db.catalogDao.getProductById(
        orgId,
        input.productId,
      );
      if (product == null) {
        throw StateError(
          'Product ${input.productId} not found in local catalog',
        );
      }

      var multiplier = 1;
      int? uomPriceMinor;
      if (input.productUomId != null) {
        final uom = await _db.catalogDao.getUomById(orgId, input.productUomId!);
        if (uom == null || uom.productId != input.productId) {
          throw StateError(
            'UOM ${input.productUomId} is invalid for product ${input.productId}',
          );
        }
        multiplier = uom.multiplierToBase;
        uomPriceMinor = uom.sellPriceMinor;
      }

      // Gene - Dec, 25, 2026: validate quantity and line-total bounds before building POS sale
      final qtyBase = _validatePositiveQty(input.inputQty, multiplier);
      final unitPriceMinor =
          input.unitPriceMinorOverride ??
          uomPriceMinor ??
          (product.priceMinor * multiplier);
      if (unitPriceMinor < 0) {
        throw ArgumentError.value(
          unitPriceMinor,
          'unitPriceMinor',
          'Must be >= 0',
        );
      }
      if (unitPriceMinor > 0 && input.inputQty > maxBaseQty ~/ unitPriceMinor) {
        throw ArgumentError('Sale line total exceeds safe limit');
      }
      final lineTotalMinor = unitPriceMinor * input.inputQty;
      if (subtotalMinor > maxBaseQty - lineTotalMinor) {
        throw ArgumentError('Sale total exceeds safe limit');
      }
      subtotalMinor += lineTotalMinor;

      var unitCostMinor = product.costMinor;
      var lineSerials = const <String>[];

      if (product.kitMode == KitMode.virtual) {
        final bom = await _db.serialKitDao.getBomForParent(orgId, product.id);
        if (bom.isEmpty) {
          throw StateError(
            'EMPTY_KIT_BOM: virtual kit ${product.sku} has no BOM components.',
          );
        }
        var rolledCost = 0;
        for (final comp in bom) {
          final compCost = await _db.serialKitDao.getUnitCostMinorAtNode(
            orgId,
            terminal.stockNodeId,
            comp.componentProductId,
          );
          rolledCost += comp.qtyBase * compCost;
          localStockDeltas.add(
            LocalStockDelta(
              nodeId: terminal.stockNodeId,
              productId: comp.componentProductId,
              deltaBase: -(comp.qtyBase * qtyBase),
            ),
          );
        }
        unitCostMinor = rolledCost;
      } else {
        unitCostMinor = await _db.serialKitDao.getUnitCostMinorAtNode(
          orgId,
          terminal.stockNodeId,
          product.id,
        );
        if (product.trackSerials) {
          lineSerials = input.serialNos
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList();
          if (lineSerials.length != qtyBase ||
              lineSerials.toSet().length != lineSerials.length) {
            throw StateError(
              'SERIAL_COUNT_MISMATCH: expected $qtyBase unique serial(s) for ${product.sku}.',
            );
          }
          serialSoldLines.add((productId: product.id, serialNos: lineSerials));
        }
        localStockDeltas.add(
          LocalStockDelta(
            nodeId: terminal.stockNodeId,
            productId: input.productId,
            deltaBase: -qtyBase,
          ),
        );
      }

      resolvedLines.add(
        PosSaleLine(
          productId: input.productId,
          productUomId: input.productUomId,
          inputQty: input.inputQty,
          qtyBase: qtyBase,
          unitPriceMinor: unitPriceMinor,
          lineTotalMinor: lineTotalMinor,
          discountMinor: input.discountMinor.clamp(0, lineTotalMinor),
          taxMinor: input.taxMinor < 0 ? 0 : input.taxMinor,
          unitCostMinor: unitCostMinor,
          serialNos: lineSerials,
        ),
      );
    }

    final clampedDiscount = discountMinor.clamp(0, subtotalMinor);
    final safeTax = taxMinor < 0 ? 0 : taxMinor;
    final totalMinor = taxInclusive
        ? (subtotalMinor - clampedDiscount)
        : (subtotalMinor - clampedDiscount + safeTax);

    // Gene - Dec, 30, 2026: validate store credit and loyalty limits before queuing or posting POS sale
    final cleanCustomerId = customerId?.trim().isNotEmpty == true
        ? customerId!.trim()
        : null;
    final cleanPromoCode = promoCode?.trim().isNotEmpty == true
        ? promoCode!.trim().toUpperCase()
        : null;
    final safeLoyaltyRedeemed = loyaltyPointsRedeemed < 0
        ? 0
        : loyaltyPointsRedeemed;
    final storeCreditUsed = payments
        .where((p) => p.method == PosPaymentMethod.storeCredit)
        .fold<int>(0, (s, p) => s + p.amountMinor);

    if (storeCreditUsed > 0 && cleanCustomerId == null) {
      throw StateError(
        'STORE_CREDIT_REQUIRES_CUSTOMER: store credit tender requires a selected customer.',
      );
    }
    if (safeLoyaltyRedeemed > 0 && cleanCustomerId == null) {
      throw StateError(
        'LOYALTY_REQUIRES_CUSTOMER: redeeming loyalty points requires a selected customer.',
      );
    }

    String? resolvedCustomerName = customerName?.trim().isEmpty ?? true
        ? null
        : customerName!.trim();
    var resolvedLoyaltyEarned = loyaltyPointsEarned ?? 0;

    if (cleanCustomerId != null) {
      final customer = await _db.crmDao.getCustomerById(orgId, cleanCustomerId);
      if (customer != null) {
        resolvedCustomerName ??= customer.name;
        if (!customer.isActive) {
          throw StateError(
            'CUSTOMER_INACTIVE: customer ${customer.name} is inactive.',
          );
        }
        if (storeCreditUsed > customer.availableCreditMinor) {
          throw StateError(
            'INSUFFICIENT_STORE_CREDIT: available credit is ${customer.availableCreditMinor}, requested $storeCreditUsed.',
          );
        }
        if (safeLoyaltyRedeemed > customer.loyaltyPoints) {
          throw StateError(
            'INSUFFICIENT_LOYALTY_POINTS: available points ${customer.loyaltyPoints}, requested $safeLoyaltyRedeemed.',
          );
        }
      }
      if (loyaltyPointsEarned == null) {
        final orgCfg = await _db.catalogDao.getOrgSettings(orgId);
        resolvedLoyaltyEarned = totalMinor > 0
            ? (totalMinor ~/ 100) * orgCfg.loyaltyEarnPtsPerMajor
            : 0;
      }
    }

    final effectivePayments = payments.isNotEmpty
        ? payments
        : (totalMinor > 0
              ? [
                  PosSalePayment(
                    method: PosPaymentMethod.cash,
                    amountMinor: totalMinor,
                  ),
                ]
              : const <PosSalePayment>[]);
    final tenderedMinor = effectivePayments.fold<int>(
      0,
      (sum, p) => sum + p.amountMinor,
    );
    if (tenderedMinor < totalMinor) {
      throw ArgumentError(
        'Tendered amount ($tenderedMinor) is less than total ($totalMinor).',
      );
    }
    final changeMinor = tenderedMinor - totalMinor;

    final now = (soldAt ?? DateTime.now()).toUtc();
    final saleId = _uuid.v7();
    final idemKey = _uuid.v7();
    final rcp = receiptNo ?? 'RCP-${saleId.substring(0, 8).toUpperCase()}';

    final sale = PosSale(
      id: saleId,
      orgId: orgId,
      posTerminalId: terminal.id,
      locationNodeId: terminal.locationNodeId,
      stockNodeId: terminal.stockNodeId,
      receiptNo: rcp,
      totalMinor: totalMinor,
      status: PosSaleStatus.completed,
      idempotencyKey: idemKey,
      soldAt: now,
      lines: resolvedLines,
      shiftId: shiftId,
      subtotalMinor: subtotalMinor,
      discountMinor: clampedDiscount,
      taxMinor: safeTax,
      taxInclusive: taxInclusive,
      tenderedMinor: tenderedMinor,
      changeMinor: changeMinor,
      customerId: cleanCustomerId,
      customerName: resolvedCustomerName,
      promoCode: cleanPromoCode,
      loyaltyPointsEarned: resolvedLoyaltyEarned,
      loyaltyPointsRedeemed: safeLoyaltyRedeemed,
      authorizerUserId: authorizerUserId,
      notes: notes?.trim().isEmpty ?? true ? null : notes!.trim(),
      payments: effectivePayments,
    );

    // Gene - Dec, 6, 2026: route POS sale through _dispatchEvent
    await _dispatchEvent(
      PosSaleEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: now,
        saleId: saleId,
        posTerminalId: terminal.id,
        locationNodeId: terminal.locationNodeId,
        stockNodeId: terminal.stockNodeId,
        receiptNo: rcp,
        totalMinor: totalMinor,
        lines: resolvedLines,
        shiftId: shiftId,
        subtotalMinor: subtotalMinor,
        discountMinor: clampedDiscount,
        taxMinor: safeTax,
        taxInclusive: taxInclusive,
        tenderedMinor: tenderedMinor,
        changeMinor: changeMinor,
        customerId: cleanCustomerId,
        customerName: sale.customerName,
        promoCode: cleanPromoCode,
        loyaltyPointsEarned: resolvedLoyaltyEarned,
        loyaltyPointsRedeemed: safeLoyaltyRedeemed,
        authorizerUserId: authorizerUserId,
        localDeltasOverride: localStockDeltas,
        notes: sale.notes,
        payments: effectivePayments,
      ),
      extraLocalWrites: () async {
        await _db.transferDao.saveLocalPosSale(sale);
        for (final sLine in serialSoldLines) {
          await _db.serialKitDao.applyLocalSerialStatus(
            orgId: orgId,
            productId: sLine.productId,
            serialNos: sLine.serialNos,
            status: SerialStatus.sold,
            nodeId: null,
            lastSaleId: saleId,
            now: now,
          );
        }
        if (cleanCustomerId != null) {
          await _db.crmDao.applyLocalSaleCrmUpdates(
            orgId: orgId,
            saleId: saleId,
            customerId: cleanCustomerId,
            occurredAt: now,
            receiptNo: rcp,
            storeCreditUsedMinor: storeCreditUsed,
            loyaltyRedeemed: safeLoyaltyRedeemed,
            loyaltyEarned: resolvedLoyaltyEarned,
          );
        }
        // Gene - Dec, 30, 2026: update open local shift expected cash on POS sale
        if (shiftId != null) {
          final cashNet = effectivePayments.isNotEmpty
              ? effectivePayments
                        .where((p) => p.method == PosPaymentMethod.cash)
                        .fold<int>(0, (s, p) => s + p.amountMinor) -
                    changeMinor
              : totalMinor;
          if (cashNet != 0) {
            await _db.transferDao.adjustOpenShiftExpectedCash(
              orgId,
              shiftId,
              cashNet,
            );
          }
        }
      },
    );
    return sale;
  }

  // Gene - Dec, 30, 2026: offline-capable POS shift lifecycle and receipt void commands
  Future<PosShift> openPosShift({
    required String orgId,
    required String terminalId,
    required String deviceId,
    required int openingFloatMinor,
    String notes = '',
    String? cashierUserId,
    DateTime? occurredAt,
  }) async {
    if (openingFloatMinor < 0 || openingFloatMinor > maxBaseQty) {
      throw ArgumentError.value(
        openingFloatMinor,
        'openingFloatMinor',
        'Opening float must be >= 0',
      );
    }
    final existing = await _db.transferDao.getOpenShift(orgId, terminalId);
    if (existing != null) {
      throw StateError('A shift is already open on this terminal.');
    }

    final now = (occurredAt ?? DateTime.now()).toUtc();
    final shiftId = _uuid.v7();
    final idemKey = _uuid.v7();
    final shift = PosShift(
      id: shiftId,
      orgId: orgId,
      posTerminalId: terminalId,
      cashierUserId: cashierUserId,
      status: PosShiftStatus.open,
      openingFloatMinor: openingFloatMinor,
      expectedCashMinor: openingFloatMinor,
      openedAt: now,
      notes: notes.trim(),
    );

    await _dispatchEvent(
      PosShiftOpenEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: now,
        shiftId: shiftId,
        posTerminalId: terminalId,
        openingFloatMinor: openingFloatMinor,
        notes: notes.trim(),
      ),
      extraLocalWrites: () => _db.transferDao.saveLocalShift(shift),
    );
    return shift;
  }

  Future<PosShiftCashMovement> recordPosCashMovement({
    required String orgId,
    required String shiftId,
    required String deviceId,
    required CashMovementType movementType,
    required int amountMinor,
    String reason = '',
    DateTime? occurredAt,
  }) async {
    if (amountMinor <= 0 || amountMinor > maxBaseQty) {
      throw ArgumentError.value(
        amountMinor,
        'amountMinor',
        'Cash movement amount must be > 0',
      );
    }
    final shift = await _db.transferDao.getShiftById(orgId, shiftId);
    if (shift == null || !shift.isOpen) {
      throw StateError('Open shift not found.');
    }

    final now = (occurredAt ?? DateTime.now()).toUtc();
    final moveId = _uuid.v7();
    final idemKey = _uuid.v7();
    final move = PosShiftCashMovement(
      id: moveId,
      orgId: orgId,
      shiftId: shiftId,
      movementType: movementType,
      amountMinor: amountMinor,
      reason: reason.trim(),
      occurredAt: now,
    );

    await _dispatchEvent(
      PosCashMovementEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: now,
        movementId: moveId,
        shiftId: shiftId,
        movementType: movementType,
        amountMinor: amountMinor,
        reason: reason.trim(),
      ),
      extraLocalWrites: () => _db.transferDao.recordLocalCashMovement(move),
    );
    return move;
  }

  // Gene - Dec, 30, 2026: support optional authorizerUserId on closePosShift
  Future<PosShift> closePosShift({
    required String orgId,
    required String shiftId,
    required String deviceId,
    required int countedCashMinor,
    String notes = '',
    String? authorizerUserId,
    DateTime? occurredAt,
  }) async {
    if (countedCashMinor < 0 || countedCashMinor > maxBaseQty) {
      throw ArgumentError.value(
        countedCashMinor,
        'countedCashMinor',
        'Counted cash must be >= 0',
      );
    }
    final shift = await _db.transferDao.getShiftById(orgId, shiftId);
    if (shift == null || !shift.isOpen) {
      throw StateError('Open shift not found.');
    }

    final now = (occurredAt ?? DateTime.now()).toUtc();
    final idemKey = _uuid.v7();
    PosShift? closed;

    await _dispatchEvent(
      PosShiftCloseEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: now,
        shiftId: shiftId,
        countedCashMinor: countedCashMinor,
        notes: notes.trim(),
        authorizerUserId: authorizerUserId,
      ),
      extraLocalWrites: () async {
        closed = await _db.transferDao.closeLocalShift(
          orgId: orgId,
          shiftId: shiftId,
          countedCashMinor: countedCashMinor,
          notes: notes.trim(),
          closedAt: now,
        );
      },
    );

    return closed ??
        PosShift(
          id: shift.id,
          orgId: shift.orgId,
          posTerminalId: shift.posTerminalId,
          cashierUserId: shift.cashierUserId,
          status: PosShiftStatus.closed,
          openingFloatMinor: shift.openingFloatMinor,
          expectedCashMinor: shift.expectedCashMinor,
          countedCashMinor: countedCashMinor,
          cashVarianceMinor: countedCashMinor - shift.expectedCashMinor,
          openedAt: shift.openedAt,
          closedAt: now,
          notes: notes.trim().isNotEmpty ? notes.trim() : shift.notes,
          cashMovements: shift.cashMovements,
        );
  }

  Future<String> voidPosSale({
    required String orgId,
    required PosSale sale,
    required String deviceId,
    String reason = '',
    String? authorizerUserId,
    DateTime? occurredAt,
  }) async {
    if (sale.status != PosSaleStatus.completed) {
      throw StateError(
        'SALE_CANNOT_VOID: sale ${sale.receiptNo} has status ${sale.status.wire}',
      );
    }
    if (sale.lines.any((l) => l.returnedBase > 0)) {
      throw StateError(
        'SALE_HAS_RETURNS: cannot void a sale that already has returned items',
      );
    }
    final localSale = await _db.transferDao.getLocalPosSale(orgId, sale.id);
    if (localSale != null &&
        (localSale.status != PosSaleStatus.completed ||
            localSale.lines.any((l) => l.returnedBase > 0))) {
      throw StateError(
        'SALE_CANNOT_VOID: local sale ${sale.receiptNo} cannot be voided',
      );
    }

    final localDeltas = <LocalStockDelta>[];
    for (final line in sale.lines) {
      final prod = await _db.catalogDao.getProductById(orgId, line.productId);
      if (prod?.kitMode == KitMode.virtual) {
        final bom = await _db.serialKitDao.getBomForParent(
          orgId,
          line.productId,
        );
        for (final comp in bom) {
          localDeltas.add(
            LocalStockDelta(
              nodeId: sale.stockNodeId,
              productId: comp.componentProductId,
              deltaBase: comp.qtyBase * line.qtyBase,
            ),
          );
        }
      } else {
        localDeltas.add(
          LocalStockDelta(
            nodeId: sale.stockNodeId,
            productId: line.productId,
            deltaBase: line.qtyBase,
          ),
        );
      }
    }

    final now = (occurredAt ?? DateTime.now()).toUtc();
    final idemKey = _uuid.v7();

    await _dispatchEvent(
      PosVoidEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: now,
        saleId: sale.id,
        stockNodeId: sale.stockNodeId,
        reason: reason.trim(),
        authorizerUserId: authorizerUserId,
        lines: sale.lines,
        localDeltasOverride: localDeltas,
      ),
      extraLocalWrites: () async {
        await _db.transferDao.markLocalSaleVoided(
          orgId: orgId,
          saleId: sale.id,
          reason: reason.trim(),
          voidedAt: now,
        );
        for (final line in sale.lines) {
          if (line.serialNos.isNotEmpty) {
            await _db.serialKitDao.applyLocalSerialStatus(
              orgId: orgId,
              productId: line.productId,
              serialNos: line.serialNos,
              status: SerialStatus.inStock,
              nodeId: sale.stockNodeId,
              clearSaleId: true,
              now: now,
            );
          }
        }
        if (sale.shiftId != null) {
          final cashNet = sale.payments.isNotEmpty
              ? (sale.payments
                            .where((p) => p.method == PosPaymentMethod.cash)
                            .fold<int>(0, (s, p) => s + p.amountMinor) -
                        sale.changeMinor)
                    .clamp(0, 1 << 50)
              : sale.totalMinor;
          if (cashNet > 0) {
            await _db.transferDao.adjustOpenShiftExpectedCash(
              orgId,
              sale.shiftId!,
              -cashNet,
            );
          }
        }
        // Gene - Dec, 30, 2026: restore store credit and reverse loyalty points on offline void
        if (sale.customerId != null) {
          final scRefund = sale.payments
              .where((p) => p.method == PosPaymentMethod.storeCredit)
              .fold<int>(0, (s, p) => s + p.amountMinor);
          await _db.crmDao.applyLocalVoidCrmUpdates(
            orgId: orgId,
            saleId: sale.id,
            customerId: sale.customerId!,
            occurredAt: now,
            storeCreditRefundMinor: scRefund,
            loyaltyRedeemedRestore: sale.loyaltyPointsRedeemed,
            loyaltyEarnedClawback: sale.loyaltyPointsEarned,
            note: reason.trim().isEmpty
                ? 'Void ${sale.receiptNo}'
                : reason.trim(),
          );
        }
      },
    );
    return idemKey;
  }

  Future<String> recordPosReturn({
    required String orgId,
    required PosTerminal terminal,
    required List<PosReturnLineInput> lines,
    required String deviceId,
    String? originalSaleId,
    // Gene - Dec, 20, 2026: optional flag to mark original local sale refunded
    bool markRefunded = false,
    // Gene - Dec, 30, 2026: support refundMethod, shiftId, and customerId on offline returns
    String refundMethod = 'original',
    String? shiftId,
    String? customerId,
    DateTime? occurredAt,
  }) async {
    if (lines.isEmpty) {
      throw ArgumentError.value(
        lines,
        'lines',
        'Return must have at least one line',
      );
    }
    if (refundMethod != 'cash' &&
        refundMethod != 'original' &&
        refundMethod != 'store_credit') {
      throw ArgumentError.value(
        refundMethod,
        'refundMethod',
        'Must be cash, original, or store_credit',
      );
    }

    final payloads = <PosReturnLinePayload>[];
    final localDeltas = <LocalStockDelta>[];
    for (final input in lines) {
      // Gene - Dec, 25, 2026: enforce max quantity bounds on POS returns
      final multiplier = await _resolveMultiplier(
        orgId,
        input.productId,
        input.productUomId,
      );
      final qtyBase = _validatePositiveQty(input.inputQty, multiplier);
      final prod = await _db.catalogDao.getProductById(orgId, input.productId);
      final cleanSerials = input.serialNos
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      if (prod?.trackSerials == true &&
          (cleanSerials.length != qtyBase ||
              cleanSerials.toSet().length != cleanSerials.length)) {
        throw StateError(
          'SERIAL_COUNT_MISMATCH: expected $qtyBase unique serial(s) for returned ${prod?.sku ?? input.productId}.',
        );
      }
      payloads.add(
        PosReturnLinePayload(
          productId: input.productId,
          productUomId: input.productUomId,
          inputQty: input.inputQty,
          qtyBase: qtyBase,
          isDamaged: input.isDamaged,
          serialNos: cleanSerials,
        ),
      );
      if (!input.isDamaged) {
        if (prod?.kitMode == KitMode.virtual) {
          final bom = await _db.serialKitDao.getBomForParent(
            orgId,
            input.productId,
          );
          for (final comp in bom) {
            localDeltas.add(
              LocalStockDelta(
                nodeId: terminal.stockNodeId,
                productId: comp.componentProductId,
                deltaBase: comp.qtyBase * qtyBase,
              ),
            );
          }
        } else {
          localDeltas.add(
            LocalStockDelta(
              nodeId: terminal.stockNodeId,
              productId: input.productId,
              deltaBase: qtyBase,
            ),
          );
        }
      }
    }

    final localSale = originalSaleId == null
        ? null
        : await _db.transferDao.getLocalPosSale(orgId, originalSaleId);
    if (localSale != null) {
      if (localSale.status == PosSaleStatus.refunded ||
          localSale.status == PosSaleStatus.voided) {
        throw StateError(
          'SALE_ALREADY_REFUNDED: sale ${localSale.receiptNo} has status ${localSale.status.wire}',
        );
      }
      final requestedByProduct = <String, int>{};
      for (final p in payloads) {
        requestedByProduct[p.productId] =
            (requestedByProduct[p.productId] ?? 0) + p.qtyBase;
      }
      for (final entry in requestedByProduct.entries) {
        final remaining = localSale.lines
            .where((l) => l.productId == entry.key)
            .fold<int>(0, (s, l) => s + l.remainingReturnableBase);
        if (entry.value > remaining) {
          throw StateError(
            'RETURN_EXCEEDS_SOLD: return (${entry.value}) exceeds remaining returnable qty ($remaining)',
          );
        }
      }
    }

    final returnCustomerId = localSale?.customerId ?? customerId;
    if (refundMethod == 'store_credit' && returnCustomerId == null) {
      throw StateError(
        'STORE_CREDIT_REQUIRES_CUSTOMER: store credit refund requires a customer.',
      );
    }

    final now = (occurredAt ?? DateTime.now()).toUtc();
    final idemKey = _uuid.v7();
    await _dispatchEvent(
      PosReturnEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: now,
        posTerminalId: terminal.id,
        stockNodeId: terminal.stockNodeId,
        originalSaleId: originalSaleId,
        markRefunded: markRefunded,
        refundMethod: refundMethod,
        shiftId: shiftId,
        customerId: returnCustomerId,
        lines: payloads,
        localDeltasOverride: localDeltas,
      ),
      extraLocalWrites: () async {
        for (final p in payloads) {
          if (p.serialNos.isNotEmpty) {
            await _db.serialKitDao.applyLocalSerialStatus(
              orgId: orgId,
              productId: p.productId,
              serialNos: p.serialNos,
              status: p.isDamaged
                  ? SerialStatus.quarantined
                  : SerialStatus.inStock,
              nodeId: p.isDamaged ? null : terminal.stockNodeId,
              now: now,
            );
          }
        }
        if (originalSaleId != null && localSale != null) {
          await _db.transferDao.applyLocalPosReturn(
            orgId: orgId,
            saleId: originalSaleId,
            lines: payloads,
          );
          final totalSoldBase = localSale.lines.fold<int>(
            0,
            (s, l) => s + l.qtyBase,
          );
          final eventReturnedBase = payloads.fold<int>(
            0,
            (s, p) => s + p.qtyBase,
          );
          final refundMinor = (totalSoldBase > 0 && eventReturnedBase > 0)
              ? ((localSale.totalMinor * eventReturnedBase) +
                        (totalSoldBase ~/ 2)) ~/
                    totalSoldBase
              : 0;
          if ((refundMethod == 'cash' || refundMethod == 'original') &&
              refundMinor > 0) {
            var cashRefundMinor = 0;
            if (refundMethod == 'cash') {
              cashRefundMinor = refundMinor;
            } else {
              final origCashNet = localSale.payments.isNotEmpty
                  ? (localSale.payments
                                .where((p) => p.method == PosPaymentMethod.cash)
                                .fold<int>(0, (s, p) => s + p.amountMinor) -
                            localSale.changeMinor)
                        .clamp(0, 1 << 50)
                  : localSale.totalMinor;
              if (origCashNet > 0 && localSale.totalMinor > 0) {
                cashRefundMinor =
                    ((refundMinor * origCashNet) +
                        (localSale.totalMinor ~/ 2)) ~/
                    localSale.totalMinor;
                if (cashRefundMinor > origCashNet) {
                  cashRefundMinor = origCashNet;
                }
              }
            }
            if (cashRefundMinor > 0) {
              final targetShiftId =
                  shiftId ??
                  localSale.shiftId ??
                  (await _db.transferDao.getOpenShift(orgId, terminal.id))?.id;
              if (targetShiftId != null) {
                await _db.transferDao.adjustOpenShiftExpectedCash(
                  orgId,
                  targetShiftId,
                  -cashRefundMinor,
                );
              }
            }
          } else if (refundMethod == 'store_credit' &&
              refundMinor > 0 &&
              returnCustomerId != null) {
            await _db.crmDao.applyLocalReturnCrmUpdates(
              orgId: orgId,
              returnEventKey: idemKey,
              customerId: returnCustomerId,
              occurredAt: now,
              referenceSaleId: originalSaleId,
              storeCreditRefundMinor: refundMinor,
              note: 'Return refund ${localSale.receiptNo}',
            );
          }

          if (localSale.customerId != null &&
              localSale.loyaltyPointsEarned > 0 &&
              totalSoldBase > 0 &&
              eventReturnedBase > 0) {
            final propPts =
                ((localSale.loyaltyPointsEarned * eventReturnedBase) +
                    (totalSoldBase ~/ 2)) ~/
                totalSoldBase;
            if (propPts > 0) {
              await _db.crmDao.applyLocalReturnCrmUpdates(
                orgId: orgId,
                returnEventKey: '$idemKey-ly',
                customerId: localSale.customerId!,
                occurredAt: now,
                referenceSaleId: originalSaleId,
                loyaltyClawbackPoints: propPts,
                note: 'Return clawback ${localSale.receiptNo}',
              );
            }
          }
        } else if (markRefunded && originalSaleId != null) {
          await _db.transferDao.markLocalSaleRefunded(originalSaleId);
        }
      },
    );
    return idemKey;
  }

  Future<String> adjustStock({
    required String orgId,
    required String targetNodeId,
    required String productId,
    required int deltaBase,
    required String deviceId,
    String reason = 'adjustment',
    String? note,
    DateTime? occurredAt,
  }) async {
    // Gene - Dec, 25, 2026: cap adjustment delta to stay within safe integer bounds
    if (deltaBase == 0 || deltaBase.abs() > maxBaseQty) {
      throw ArgumentError.value(
        deltaBase,
        'deltaBase',
        'Must be non-zero and within safe limits',
      );
    }
    // if (deltaBase == 0) {
    //   throw ArgumentError.value(deltaBase, 'deltaBase', 'Must be non-zero');
    // }

    final idemKey = _uuid.v7();
    // Gene - Dec, 6, 2026: route stock adjustment through _dispatchEvent
    await _dispatchEvent(
      StockAdjustmentEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: (occurredAt ?? DateTime.now()).toUtc(),
        targetNodeId: targetNodeId,
        productId: productId,
        deltaBase: deltaBase,
        reason: reason,
        note: note,
      ),
    );
    // await _db.syncOutboxDao.enqueueEvent(
    //   StockAdjustmentEvent(
    //     idempotencyKey: idemKey,
    //     orgId: orgId,
    //     deviceId: deviceId,
    //     occurredAt: (occurredAt ?? DateTime.now()).toUtc(),
    //     targetNodeId: targetNodeId,
    //     productId: productId,
    //     deltaBase: deltaBase,
    //     reason: reason,
    //     note: note,
    //   ),
    // );
    // onLocalMutation?.call();
    return idemKey;
  }

  // Gene - Dec, 25, 2026: Milestone 5 offline-capable stocktake commit, PO goods receipt, and lot quarantine
  Future<String> commitStocktake({
    required String orgId,
    required String nodeId,
    required String deviceId,
    required List<StocktakeCommitLinePayload> lines,
    String notes = '',
    DateTime? occurredAt,
  }) async {
    if (lines.isEmpty) {
      throw ArgumentError.value(lines, 'lines', 'Count at least one item.');
    }
    final idemKey = _uuid.v7();
    final sessionId = _uuid.v7();
    final now = (occurredAt ?? DateTime.now()).toUtc();
    final sessionNo =
        'STK-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${sessionId.replaceAll('-', '').substring(0, 6).toUpperCase()}';

    await _dispatchEvent(
      StocktakeCommitEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: now,
        sessionId: sessionId,
        sessionNo: sessionNo,
        nodeId: nodeId,
        lines: lines,
        notes: notes,
      ),
    );
    return sessionNo;
  }

  Future<String> receivePurchaseOrder({
    required String orgId,
    required String poId,
    required String targetNodeId,
    required String deviceId,
    required List<PoReceiveLinePayload> lines,
    DateTime? occurredAt,
  }) async {
    final validLines = lines.where((l) => l.receivedBase > 0).toList();
    if (validLines.isEmpty) {
      throw ArgumentError.value(
        lines,
        'lines',
        'Enter a positive received quantity on at least one line.',
      );
    }
    final now = (occurredAt ?? DateTime.now()).toUtc();
    final idemKey = _uuid.v7();
    await _dispatchEvent(
      PoReceiveEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: now,
        poId: poId,
        targetNodeId: targetNodeId,
        lines: validLines,
      ),
      extraLocalWrites: () async {
        for (final l in validLines) {
          if (l.serialNos.isNotEmpty) {
            final prod = await _db.catalogDao.getProductById(
              orgId,
              l.productId,
            );
            await _db.serialKitDao.applyLocalSerialReceive(
              orgId: orgId,
              productId: l.productId,
              nodeId: targetNodeId,
              serialNos: l.serialNos,
              unitCostMinor: prod?.costMinor ?? 0,
              now: now,
            );
          }
        }
      },
    );
    return idemKey;
  }

  // Gene - Dec, 30, 2026: offline-capable assembled kit build and teardown events
  Future<String> assembleKit({
    required String orgId,
    required String nodeId,
    required String kitProductId,
    required int qtyBase,
    required String deviceId,
    List<String> serialNos = const [],
    String notes = '',
    DateTime? occurredAt,
  }) async {
    if (qtyBase <= 0 || qtyBase > maxInputQty) {
      throw ArgumentError.value(qtyBase, 'qtyBase', 'Must be > 0');
    }
    final kit = await _db.catalogDao.getProductById(orgId, kitProductId);
    if (kit == null || kit.kitMode != KitMode.assembled) {
      throw StateError(
        'INVALID_KIT_PRODUCT: select an active assembled kit product.',
      );
    }
    final components = await _db.serialKitDao.getBomForParent(
      orgId,
      kitProductId,
    );
    if (components.isEmpty) {
      throw StateError(
        'EMPTY_KIT_BOM: ${kit.sku} has no BOM components configured.',
      );
    }
    final cleanSerials = serialNos
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (kit.trackSerials &&
        (cleanSerials.length != qtyBase ||
            cleanSerials.toSet().length != cleanSerials.length)) {
      throw StateError(
        'SERIAL_COUNT_MISMATCH: expected $qtyBase unique serial(s) for ${kit.sku}.',
      );
    }

    final now = (occurredAt ?? DateTime.now()).toUtc();
    final idemKey = _uuid.v7();
    await _dispatchEvent(
      KitAssembleEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: now,
        nodeId: nodeId,
        kitProductId: kitProductId,
        qtyBase: qtyBase,
        serialNos: cleanSerials,
        notes: notes,
        components: components,
      ),
      extraLocalWrites: cleanSerials.isEmpty
          ? null
          : () => _db.serialKitDao.applyLocalSerialReceive(
              orgId: orgId,
              productId: kitProductId,
              nodeId: nodeId,
              serialNos: cleanSerials,
              unitCostMinor: kit.costMinor,
              now: now,
            ),
    );
    return idemKey;
  }

  Future<String> disassembleKit({
    required String orgId,
    required String nodeId,
    required String kitProductId,
    required int qtyBase,
    required String deviceId,
    List<String> serialNos = const [],
    String notes = '',
    DateTime? occurredAt,
  }) async {
    if (qtyBase <= 0 || qtyBase > maxInputQty) {
      throw ArgumentError.value(qtyBase, 'qtyBase', 'Must be > 0');
    }
    final kit = await _db.catalogDao.getProductById(orgId, kitProductId);
    if (kit == null || kit.kitMode != KitMode.assembled) {
      throw StateError(
        'INVALID_KIT_PRODUCT: select an active assembled kit product.',
      );
    }
    final components = await _db.serialKitDao.getBomForParent(
      orgId,
      kitProductId,
    );
    if (components.isEmpty) {
      throw StateError(
        'EMPTY_KIT_BOM: ${kit.sku} has no BOM components configured.',
      );
    }
    final cleanSerials = serialNos
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (kit.trackSerials &&
        (cleanSerials.length != qtyBase ||
            cleanSerials.toSet().length != cleanSerials.length)) {
      throw StateError(
        'SERIAL_COUNT_MISMATCH: expected $qtyBase unique serial(s) for ${kit.sku}.',
      );
    }

    final now = (occurredAt ?? DateTime.now()).toUtc();
    final idemKey = _uuid.v7();
    await _dispatchEvent(
      KitDisassembleEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: now,
        nodeId: nodeId,
        kitProductId: kitProductId,
        qtyBase: qtyBase,
        serialNos: cleanSerials,
        notes: notes,
        components: components,
      ),
      extraLocalWrites: cleanSerials.isEmpty
          ? null
          : () => _db.serialKitDao.applyLocalSerialStatus(
              orgId: orgId,
              productId: kitProductId,
              serialNos: cleanSerials,
              status: SerialStatus.scrapped,
              nodeId: null,
              now: now,
            ),
    );
    return idemKey;
  }

  Future<String> quarantineLot({
    required String orgId,
    required String nodeId,
    required String lotId,
    required String productId,
    required int qtyBase,
    required String deviceId,
    String note = '',
    DateTime? occurredAt,
  }) async {
    final idemKey = _uuid.v7();
    await _dispatchEvent(
      LotQuarantineEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: (occurredAt ?? DateTime.now()).toUtc(),
        nodeId: nodeId,
        lotId: lotId,
        productId: productId,
        qtyBase: qtyBase,
        note: note,
      ),
    );
    return idemKey;
  }

  Future<List<MovementLinePayload>> _resolveMovementLines(
    String orgId,
    List<MovementLineInput> inputs,
  ) async {
    if (inputs.isEmpty) {
      throw ArgumentError.value(
        inputs,
        'lines',
        'At least one line is required',
      );
    }

    final result = <MovementLinePayload>[];
    for (final input in inputs) {
      // Gene - Dec, 25, 2026: enforce safe upper bounds on movement quantities
      final multiplier = await _resolveMultiplier(
        orgId,
        input.productId,
        input.uomId,
      );
      final qtyBase = _validatePositiveQty(input.inputQty, multiplier);
      final cleanSerials = input.serialNos
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      final prod = await _db.catalogDao.getProductById(orgId, input.productId);
      if (prod?.trackSerials == true &&
          (cleanSerials.length != qtyBase ||
              cleanSerials.toSet().length != cleanSerials.length)) {
        throw StateError(
          'SERIAL_COUNT_MISMATCH: expected $qtyBase unique serial(s) for ${prod?.sku ?? input.productId}.',
        );
      }
      result.add(
        MovementLinePayload(
          productId: input.productId,
          inputUomId: input.uomId,
          inputQty: input.inputQty,
          qtyBase: qtyBase,
          serialNos: cleanSerials,
        ),
      );
      // if (input.inputQty <= 0) {
      //   throw ArgumentError.value(input.inputQty, 'inputQty', 'Must be > 0');
      // }
      // final multiplier = await _resolveMultiplier(
      //   orgId,
      //   input.productId,
      //   input.uomId,
      // );
      // result.add(
      //   MovementLinePayload(
      //     productId: input.productId,
      //     inputUomId: input.uomId,
      //     inputQty: input.inputQty,
      //     qtyBase: input.inputQty * multiplier,
      //   ),
      // );
    }
    return result;
  }

  int _validatePositiveQty(int inputQty, int multiplier) {
    if (inputQty <= 0 || inputQty > maxInputQty) {
      throw ArgumentError.value(
        inputQty,
        'inputQty',
        'Must be between 1 and $maxInputQty',
      );
    }
    if (multiplier <= 0 || inputQty > maxBaseQty ~/ multiplier) {
      throw ArgumentError.value(
        inputQty,
        'inputQty',
        'Base quantity exceeds safe limit of $maxBaseQty',
      );
    }
    return inputQty * multiplier;
  }

  Future<int> _resolveMultiplier(
    String orgId,
    String productId,
    String? uomId,
  ) async {
    if (uomId == null) return 1;
    final uom = await _db.catalogDao.getUomById(orgId, uomId);
    if (uom == null || uom.productId != productId) {
      throw StateError('UOM $uomId is invalid for product $productId');
    }
    return uom.multiplierToBase;
  }
}
