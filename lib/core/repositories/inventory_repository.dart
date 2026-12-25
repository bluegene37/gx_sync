// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/pos_sale.dart';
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
  const MovementLineInput({
    required this.productId,
    required this.inputQty,
    this.uomId,
  });

  final String productId;
  final String? uomId;
  final int inputQty;
}

class TransferReceiveLineInput {
  const TransferReceiveLineInput({
    required this.productId,
    required this.receivedBase,
    this.damagedBase = 0,
  });

  final String productId;
  final int receivedBase;
  final int damagedBase;
}

class PosSaleLineInput {
  const PosSaleLineInput({
    required this.productId,
    required this.inputQty,
    this.productUomId,
    this.unitPriceMinorOverride,
  });

  final String productId;
  final String? productUomId;
  final int inputQty;
  final int? unitPriceMinorOverride;
}

class PosReturnLineInput {
  const PosReturnLineInput({
    required this.productId,
    required this.inputQty,
    this.productUomId,
    this.isDamaged = false,
  });

  final String productId;
  final String? productUomId;
  final int inputQty;
  final bool isDamaged;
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
    final idemKey = _uuid.v7();

    // Gene - Dec, 6, 2026: send through shared _dispatchEvent so Online-Only and Offline modes behave consistently
    await _dispatchEvent(
      ReceiveStockEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: (occurredAt ?? DateTime.now()).toUtc(),
        targetNodeId: targetNodeId,
        referenceId: referenceId,
        lines: resolvedLines,
      ),
    );
    // await _db.syncOutboxDao.enqueueEvent(
    //   ReceiveStockEvent(
    //     idempotencyKey: idemKey,
    //     orgId: orgId,
    //     deviceId: deviceId,
    //     occurredAt: (occurredAt ?? DateTime.now()).toUtc(),
    //     targetNodeId: targetNodeId,
    //     referenceId: referenceId,
    //     lines: resolvedLines,
    //   ),
    // );
    // onLocalMutation?.call();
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
      extraLocalWrites: () => _db.transferDao.upsertOptimisticTransfer(
        transfer,
        optimisticLines,
        pendingOutboxKey: idemKey,
      ),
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
            ),
        ],
      ),
      extraLocalWrites: () => _db.transferDao.markOptimisticTransferReceived(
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
      ),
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
    final idemKey = _uuid.v7();
    final transferId = _uuid.v7();

    // Gene - Dec, 6, 2026: route direct transfer through _dispatchEvent
    await _dispatchEvent(
      DirectTransferEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: (occurredAt ?? DateTime.now()).toUtc(),
        transferId: transferId,
        fromNodeId: fromNodeId,
        toNodeId: toNodeId,
        lines: resolvedLines,
      ),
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
  Future<PosSale> recordPosSale({
    required String orgId,
    required PosTerminal terminal,
    required List<PosSaleLineInput> lines,
    required String deviceId,
    String? receiptNo,
    DateTime? soldAt,
  }) async {
    if (lines.isEmpty) {
      throw ArgumentError.value(
        lines,
        'lines',
        'Sale must have at least one line',
      );
    }

    final resolvedLines = <PosSaleLine>[];
    var totalMinor = 0;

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
      if (totalMinor > maxBaseQty - lineTotalMinor) {
        throw ArgumentError('Sale total exceeds safe limit');
      }
      totalMinor += lineTotalMinor;
      // final qtyBase = input.inputQty * multiplier;
      // final unitPriceMinor =
      //     input.unitPriceMinorOverride ??
      //     uomPriceMinor ??
      //     (product.priceMinor * multiplier);
      // final lineTotalMinor = unitPriceMinor * input.inputQty;
      // totalMinor += lineTotalMinor;

      resolvedLines.add(
        PosSaleLine(
          productId: input.productId,
          productUomId: input.productUomId,
          inputQty: input.inputQty,
          qtyBase: qtyBase,
          unitPriceMinor: unitPriceMinor,
          lineTotalMinor: lineTotalMinor,
        ),
      );
    }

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
      ),
      extraLocalWrites: () => _db.transferDao.saveLocalPosSale(sale),
    );
    // await _db.syncOutboxDao.enqueueEvent(
    //   PosSaleEvent(
    //     idempotencyKey: idemKey,
    //     orgId: orgId,
    //     deviceId: deviceId,
    //     occurredAt: now,
    //     saleId: saleId,
    //     posTerminalId: terminal.id,
    //     locationNodeId: terminal.locationNodeId,
    //     stockNodeId: terminal.stockNodeId,
    //     receiptNo: rcp,
    //     totalMinor: totalMinor,
    //     lines: resolvedLines,
    //   ),
    //   extraLocalWrites: () => _db.transferDao.saveLocalPosSale(sale),
    // );
    // onLocalMutation?.call();
    return sale;
  }

  Future<String> recordPosReturn({
    required String orgId,
    required PosTerminal terminal,
    required List<PosReturnLineInput> lines,
    required String deviceId,
    String? originalSaleId,
    // Gene - Dec, 20, 2026: optional flag to mark original local sale refunded
    bool markRefunded = false,
    DateTime? occurredAt,
  }) async {
    if (lines.isEmpty) {
      throw ArgumentError.value(
        lines,
        'lines',
        'Return must have at least one line',
      );
    }

    final payloads = <PosReturnLinePayload>[];
    for (final input in lines) {
      // Gene - Dec, 25, 2026: enforce max quantity bounds on POS returns
      final multiplier = await _resolveMultiplier(
        orgId,
        input.productId,
        input.productUomId,
      );
      final qtyBase = _validatePositiveQty(input.inputQty, multiplier);
      payloads.add(
        PosReturnLinePayload(
          productId: input.productId,
          productUomId: input.productUomId,
          inputQty: input.inputQty,
          qtyBase: qtyBase,
          isDamaged: input.isDamaged,
        ),
      );
      // if (input.inputQty <= 0) {
      //   throw ArgumentError.value(input.inputQty, 'inputQty', 'Must be > 0');
      // }
      // final multiplier = await _resolveMultiplier(
      //   orgId,
      //   input.productId,
      //   input.productUomId,
      // );
      // payloads.add(
      //   PosReturnLinePayload(
      //     productId: input.productId,
      //     productUomId: input.productUomId,
      //     inputQty: input.inputQty,
      //     qtyBase: input.inputQty * multiplier,
      //     isDamaged: input.isDamaged,
      //   ),
      // );
    }

    final idemKey = _uuid.v7();
    await _dispatchEvent(
      PosReturnEvent(
        idempotencyKey: idemKey,
        orgId: orgId,
        deviceId: deviceId,
        occurredAt: (occurredAt ?? DateTime.now()).toUtc(),
        posTerminalId: terminal.id,
        stockNodeId: terminal.stockNodeId,
        originalSaleId: originalSaleId,
        markRefunded: markRefunded,
        lines: payloads,
      ),
      extraLocalWrites: (markRefunded && originalSaleId != null)
          ? () => _db.transferDao.markLocalSaleRefunded(originalSaleId)
          : null,
    );
    // // Gene - Dec, 6, 2026: route POS return through _dispatchEvent
    // await _dispatchEvent(
    //   PosReturnEvent(
    //     idempotencyKey: idemKey,
    //     orgId: orgId,
    //     deviceId: deviceId,
    //     occurredAt: (occurredAt ?? DateTime.now()).toUtc(),
    //     posTerminalId: terminal.id,
    //     stockNodeId: terminal.stockNodeId,
    //     originalSaleId: originalSaleId,
    //     lines: payloads,
    //   ),
    // );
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
      result.add(
        MovementLinePayload(
          productId: input.productId,
          inputUomId: input.uomId,
          inputQty: input.inputQty,
          qtyBase: qtyBase,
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
