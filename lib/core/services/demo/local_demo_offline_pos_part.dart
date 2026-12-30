// Gene - Dec, 30, 2026: Milestone 7 Local Demo handlers for offline POS shifts, cash movements, partial returns, and voids
part of '../local_demo_backend.dart';

extension LocalDemoOfflinePos on LocalDemoBackend {
  void _applyPosShiftOpenEvent({
    required String orgId,
    required Map<String, dynamic> payload,
  }) {
    final terminalId = payload['pos_terminal_id'] as String;
    final terminal = _terminals[terminalId];
    if (terminal == null || terminal.orgId != orgId || !terminal.isActive) {
      throw StateError('POS_NOT_FOUND: active POS terminal not found');
    }
    final floatMinor = (payload['opening_float_minor'] as num?)?.toInt() ?? 0;
    if (floatMinor < 0) {
      throw StateError('INVALID_INPUT: opening_float_minor must be >= 0');
    }
    final alreadyOpen = _shifts.values.any(
      (s) => s.orgId == orgId && s.posTerminalId == terminalId && s.isOpen,
    );
    if (alreadyOpen) {
      throw StateError(
        'SHIFT_ALREADY_OPEN: an open shift already exists on terminal $terminalId',
      );
    }
    final shiftId = (payload['shift_id'] as String?) ?? _uuid.v7();
    _shifts[shiftId] = PosShift(
      id: shiftId,
      orgId: orgId,
      posTerminalId: terminalId,
      status: PosShiftStatus.open,
      openingFloatMinor: floatMinor,
      expectedCashMinor: floatMinor,
      openedAt: DateTime.now().toUtc(),
      notes: (payload['notes'] as String? ?? '').trim(),
      syncSeq: _nextSeq(),
    );
  }

  void _applyPosCashMovementEvent({
    required String orgId,
    required Map<String, dynamic> payload,
  }) {
    final shiftId = payload['shift_id'] as String;
    final existing = _shifts[shiftId];
    if (existing == null || existing.orgId != orgId || !existing.isOpen) {
      throw StateError('SHIFT_NOT_FOUND: open POS shift $shiftId not found');
    }
    final amountMinor = (payload['amount_minor'] as num?)?.toInt() ?? 0;
    if (amountMinor <= 0) {
      throw StateError('INVALID_INPUT: amount_minor must be > 0');
    }
    final rawType = payload['movement_type'] as String? ?? '';
    if (rawType != 'paid_in' &&
        rawType != 'paid_out' &&
        rawType != 'safe_drop') {
      throw StateError('INVALID_INPUT: unsupported movement_type $rawType');
    }
    final moveType = CashMovementType.fromWire(rawType);
    final move = PosShiftCashMovement(
      id: (payload['movement_id'] as String?) ?? _uuid.v7(),
      orgId: orgId,
      shiftId: shiftId,
      movementType: moveType,
      amountMinor: amountMinor,
      reason: (payload['reason'] as String? ?? '').trim(),
      occurredAt: DateTime.now().toUtc(),
      syncSeq: _nextSeq(),
    );
    _shifts[shiftId] = PosShift(
      id: existing.id,
      orgId: existing.orgId,
      posTerminalId: existing.posTerminalId,
      cashierUserId: existing.cashierUserId,
      status: existing.status,
      openingFloatMinor: existing.openingFloatMinor,
      expectedCashMinor: existing.expectedCashMinor + move.signedCashDeltaMinor,
      openedAt: existing.openedAt,
      notes: existing.notes,
      syncSeq: _nextSeq(),
      cashMovements: [...existing.cashMovements, move],
    );
  }

  void _applyPosShiftCloseEvent({
    required String orgId,
    required Map<String, dynamic> payload,
  }) {
    final shiftId = payload['shift_id'] as String;
    final existing = _shifts[shiftId];
    if (existing == null || existing.orgId != orgId || !existing.isOpen) {
      throw StateError('SHIFT_NOT_FOUND: open POS shift $shiftId not found');
    }
    final counted = (payload['counted_cash_minor'] as num?)?.toInt();
    if (counted == null || counted < 0) {
      throw StateError('INVALID_INPUT: counted_cash_minor must be >= 0');
    }
    final note = (payload['notes'] as String? ?? '').trim();
    final variance = counted - existing.expectedCashMinor;
    _shifts[shiftId] = PosShift(
      id: existing.id,
      orgId: existing.orgId,
      posTerminalId: existing.posTerminalId,
      cashierUserId: existing.cashierUserId,
      status: PosShiftStatus.closed,
      openingFloatMinor: existing.openingFloatMinor,
      expectedCashMinor: existing.expectedCashMinor,
      countedCashMinor: counted,
      cashVarianceMinor: variance,
      openedAt: existing.openedAt,
      closedAt: DateTime.now().toUtc(),
      notes: note.isNotEmpty ? note : existing.notes,
      syncSeq: _nextSeq(),
      cashMovements: existing.cashMovements,
    );
    // Gene - Dec, 30, 2026: log audit entry when a shift closes with variance or manager override
    final authId = payload['authorizer_user_id'] as String?;
    if (variance != 0 || authId != null) {
      _recordDemoAudit(
        orgId: orgId,
        actorUserId:
            existing.cashierUserId ?? _members.values.firstOrNull?.userId,
        authorizerUserId: authId,
        action: 'pos_shift_variance',
        entityType: 'pos_shift',
        entityId: shiftId,
        summary: 'Closed shift with cash variance $variance minor',
        metadata: {
          'expected_cash_minor': existing.expectedCashMinor,
          'counted_cash_minor': counted,
          'variance_minor': variance,
        },
      );
    }
  }

  void _applyPosVoidEvent({
    required String orgId,
    required String deviceId,
    required Map<String, dynamic> payload,
  }) {
    final saleId = payload['sale_id'] as String;
    final sale = _sales[saleId];
    if (sale == null || sale.orgId != orgId) {
      throw StateError('SALE_NOT_FOUND: POS sale $saleId not found');
    }
    if (sale.status != PosSaleStatus.completed) {
      throw StateError(
        'SALE_CANNOT_VOID: sale $saleId has status ${sale.status.wire}',
      );
    }
    if (sale.lines.any((l) => l.returnedBase > 0)) {
      throw StateError(
        'SALE_HAS_RETURNS: sale $saleId already has returned items',
      );
    }
    final reason = (payload['reason'] as String? ?? '').trim();
    for (final line in sale.lines) {
      final prod = _products[line.productId];
      if (prod?.kitMode == KitMode.virtual) {
        for (final comp in _demoBomForParent(orgId, line.productId)) {
          final compQty = comp.qtyBase * line.qtyBase;
          _adjustBalance(
            orgId,
            sale.stockNodeId,
            comp.componentProductId,
            compQty,
          );
          _recordDemoLedger(
            orgId: orgId,
            fromNodeId: 'SYS_CUSTOMER',
            toNodeId: sale.stockNodeId,
            productId: comp.componentProductId,
            qtyBase: compQty,
            reason: 'pos_void',
            referenceType: 'pos_sale',
            referenceId: saleId,
            deviceId: deviceId,
            note: reason.isEmpty ? 'Void virtual kit ${prod!.sku}' : reason,
          );
        }
      } else {
        if (line.serialNos.isNotEmpty) {
          _demoUpdateSerials(
            orgId: orgId,
            productId: line.productId,
            serialNos: line.serialNos,
            expectedStatus: SerialStatus.sold,
            expectedSaleId: saleId,
            nextStatus: SerialStatus.inStock,
            nextNodeId: sale.stockNodeId,
            clearSaleId: true,
          );
        }
        _adjustBalance(orgId, sale.stockNodeId, line.productId, line.qtyBase);
        _recordDemoLedger(
          orgId: orgId,
          fromNodeId: 'SYS_CUSTOMER',
          toNodeId: sale.stockNodeId,
          productId: line.productId,
          qtyBase: line.qtyBase,
          inputUomId: line.productUomId,
          inputQty: line.inputQty,
          reason: 'pos_void',
          referenceType: 'pos_sale',
          referenceId: saleId,
          deviceId: deviceId,
          note: reason.isEmpty ? null : reason,
        );
      }
    }
    if (sale.shiftId != null && _shifts[sale.shiftId!]?.isOpen == true) {
      final sh = _shifts[sale.shiftId!]!;
      final cashNet = sale.payments.isNotEmpty
          ? (sale.payments
                        .where((p) => p.method == PosPaymentMethod.cash)
                        .fold<int>(0, (s, p) => s + p.amountMinor) -
                    sale.changeMinor)
                .clamp(0, 1 << 50)
          : sale.totalMinor;
      if (cashNet > 0) {
        _shifts[sh.id] = PosShift(
          id: sh.id,
          orgId: sh.orgId,
          posTerminalId: sh.posTerminalId,
          cashierUserId: sh.cashierUserId,
          status: sh.status,
          openingFloatMinor: sh.openingFloatMinor,
          expectedCashMinor: sh.expectedCashMinor - cashNet,
          openedAt: sh.openedAt,
          notes: sh.notes,
          syncSeq: _nextSeq(),
          cashMovements: sh.cashMovements,
        );
      }
    }
    final nowUtc = DateTime.now().toUtc();
    if (sale.customerId != null) {
      final cust = _customers[sale.customerId!];
      if (cust != null && cust.orgId == orgId) {
        final scRefund = sale.payments
            .where((p) => p.method == PosPaymentMethod.storeCredit)
            .fold<int>(0, (s, p) => s + p.amountMinor);
        var nextCredit = cust.storeCreditMinor;
        if (scRefund > 0) {
          nextCredit += scRefund;
          _creditLedger.add(
            CustomerCreditEntry(
              id: _uuid.v7(),
              orgId: orgId,
              customerId: cust.id,
              entryType: CreditLedgerEntryType.returnRefund,
              deltaMinor: scRefund,
              balanceAfterMinor: nextCredit,
              referenceSaleId: saleId,
              note: reason.isEmpty ? 'Void ${sale.receiptNo}' : reason,
              occurredAt: nowUtc,
              syncSeq: _nextSeq(),
            ),
          );
        }
        var nextPoints = cust.loyaltyPoints;
        if (sale.loyaltyPointsRedeemed > 0) {
          nextPoints += sale.loyaltyPointsRedeemed;
          _loyaltyLedger.add(
            CustomerLoyaltyEntry(
              id: _uuid.v7(),
              orgId: orgId,
              customerId: cust.id,
              entryType: LoyaltyLedgerEntryType.adjustment,
              deltaPoints: sale.loyaltyPointsRedeemed,
              pointsAfter: nextPoints,
              referenceSaleId: saleId,
              note: 'Restore redeemed points on void ${sale.receiptNo}',
              occurredAt: nowUtc,
              syncSeq: _nextSeq(),
            ),
          );
        }
        if (sale.loyaltyPointsEarned > 0) {
          final clawback = sale.loyaltyPointsEarned < nextPoints
              ? sale.loyaltyPointsEarned
              : nextPoints;
          if (clawback > 0) {
            nextPoints -= clawback;
            _loyaltyLedger.add(
              CustomerLoyaltyEntry(
                id: _uuid.v7(),
                orgId: orgId,
                customerId: cust.id,
                entryType: LoyaltyLedgerEntryType.returnClawback,
                deltaPoints: -clawback,
                pointsAfter: nextPoints,
                referenceSaleId: saleId,
                note: 'Clawback earned points on void ${sale.receiptNo}',
                occurredAt: nowUtc,
                syncSeq: _nextSeq(),
              ),
            );
          }
        }
        if (nextCredit != cust.storeCreditMinor ||
            nextPoints != cust.loyaltyPoints) {
          _customers[cust.id] = cust.copyWith(
            storeCreditMinor: nextCredit,
            loyaltyPoints: nextPoints,
            updatedAt: nowUtc,
            syncSeq: _nextSeq(),
          );
        }
      }
    }
    _sales[saleId] = PosSale(
      id: sale.id,
      orgId: sale.orgId,
      posTerminalId: sale.posTerminalId,
      locationNodeId: sale.locationNodeId,
      stockNodeId: sale.stockNodeId,
      receiptNo: sale.receiptNo,
      totalMinor: sale.totalMinor,
      status: PosSaleStatus.voided,
      idempotencyKey: sale.idempotencyKey,
      soldAt: sale.soldAt,
      lines: sale.lines,
      shiftId: sale.shiftId,
      subtotalMinor: sale.subtotalMinor,
      discountMinor: sale.discountMinor,
      taxMinor: sale.taxMinor,
      taxInclusive: sale.taxInclusive,
      tenderedMinor: sale.tenderedMinor,
      changeMinor: sale.changeMinor,
      customerId: sale.customerId,
      customerName: sale.customerName,
      promoCode: sale.promoCode,
      loyaltyPointsEarned: sale.loyaltyPointsEarned,
      loyaltyPointsRedeemed: sale.loyaltyPointsRedeemed,
      notes: sale.notes,
      voidReason: reason.isEmpty ? null : reason,
      voidedAt: nowUtc,
      syncSeq: _nextSeq(),
      payments: sale.payments,
    );
    _recordDemoAudit(
      orgId: orgId,
      actorUserId: _members.values.firstOrNull?.userId,
      authorizerUserId:
          (payload['authorizer_user_id'] as String?) ??
          _members.values.firstOrNull?.userId,
      action: 'pos_void',
      entityType: 'pos_sale',
      entityId: saleId,
      summary:
          'Voided receipt ${sale.receiptNo}${reason.isEmpty ? '' : ': $reason'}',
    );
  }

  void _applyPosReturnEvent({
    required String orgId,
    required String deviceId,
    required Map<String, dynamic> payload,
  }) {
    final termId = payload['pos_terminal_id'] as String;
    final terminal = _terminals[termId];
    if (terminal == null) throw StateError('POS_NOT_FOUND');
    final lines = _requireLines(payload);
    final refundMethod =
        (payload['refund_method'] as String?)?.trim().isNotEmpty == true
        ? (payload['refund_method'] as String).trim()
        : 'original';
    if (refundMethod != 'cash' &&
        refundMethod != 'original' &&
        refundMethod != 'store_credit') {
      throw StateError(
        'INVALID_INPUT: unsupported refund_method $refundMethod',
      );
    }
    final shiftId = payload['shift_id'] as String?;
    final origSaleId = payload['original_sale_id'] as String?;

    PosSale? origSale;
    if (origSaleId != null) {
      origSale = _sales[origSaleId];
      if (origSale == null || origSale.orgId != orgId) {
        throw StateError('SALE_NOT_FOUND: original sale $origSaleId not found');
      }
      if (origSale.status != PosSaleStatus.completed &&
          origSale.status != PosSaleStatus.partiallyRefunded) {
        throw StateError(
          'SALE_ALREADY_REFUNDED: sale $origSaleId has status ${origSale.status.wire}',
        );
      }
      final requestedByProduct = <String, int>{};
      for (final m in lines) {
        final prodId = m['product_id'] as String;
        final qty = (m['qty_base'] as num).toInt();
        if (qty <= 0) {
          throw StateError('INVALID_QTY: qty_base must be > 0');
        }
        requestedByProduct[prodId] = (requestedByProduct[prodId] ?? 0) + qty;
      }
      for (final entry in requestedByProduct.entries) {
        final remaining = origSale.lines
            .where((l) => l.productId == entry.key)
            .fold<int>(0, (sum, l) => sum + l.remainingReturnableBase);
        if (entry.value > remaining) {
          throw StateError(
            'RETURN_EXCEEDS_SOLD: return exceeds remaining returnable qty ($remaining)',
          );
        }
      }
    }

    final returnCustomerId =
        origSale?.customerId ?? (payload['customer_id'] as String?);
    if (refundMethod == 'store_credit' && returnCustomerId == null) {
      throw StateError(
        'STORE_CREDIT_REQUIRES_CUSTOMER: store_credit refund requires a customer',
      );
    }

    var eventReturnedBase = 0;
    final updatedLines = origSale == null
        ? const <PosSaleLine>[]
        : List<PosSaleLine>.of(origSale.lines);

    for (final m in lines) {
      final isDamaged = m['is_damaged'] as bool? ?? false;
      final prodId = m['product_id'] as String;
      final qty = (m['qty_base'] as num).toInt();
      final prod = _products[prodId];
      eventReturnedBase += qty;
      if (prod?.kitMode == KitMode.virtual) {
        for (final comp in _demoBomForParent(orgId, prodId)) {
          final compQty = comp.qtyBase * qty;
          if (!isDamaged) {
            _adjustBalance(
              orgId,
              terminal.stockNodeId,
              comp.componentProductId,
              compQty,
            );
          }
          _recordDemoLedger(
            orgId: orgId,
            fromNodeId: 'SYS_CUSTOMER',
            toNodeId: isDamaged ? 'SYS_QUARANTINE' : terminal.stockNodeId,
            productId: comp.componentProductId,
            qtyBase: compQty,
            reason: 'pos_return',
            referenceType: 'pos_sale',
            referenceId: origSaleId,
            deviceId: deviceId,
            note: 'Return virtual kit ${prod!.sku}',
          );
        }
      } else {
        if (prod?.trackSerials == true) {
          final serials = _extractDemoSerials(m['serial_nos']);
          if (serials.length != qty) {
            throw StateError(
              'SERIAL_COUNT_MISMATCH: expected $qty serials for returned $prodId',
            );
          }
          _demoUpdateSerials(
            orgId: orgId,
            productId: prodId,
            serialNos: serials,
            expectedStatus: SerialStatus.sold,
            expectedSaleId: origSaleId,
            nextStatus: isDamaged
                ? SerialStatus.quarantined
                : SerialStatus.inStock,
            nextNodeId: isDamaged ? null : terminal.stockNodeId,
          );
        }
        if (!isDamaged) {
          _adjustBalance(orgId, terminal.stockNodeId, prodId, qty);
        }
        _recordDemoLedger(
          orgId: orgId,
          fromNodeId: 'SYS_CUSTOMER',
          toNodeId: isDamaged ? 'SYS_QUARANTINE' : terminal.stockNodeId,
          productId: prodId,
          qtyBase: qty,
          inputUomId: m['product_uom_id'] as String?,
          inputQty: (m['input_qty'] as num?)?.toInt(),
          reason: 'pos_return',
          referenceType: 'pos_sale',
          referenceId: origSaleId,
          deviceId: deviceId,
        );
      }

      if (origSale != null) {
        var toAllocate = qty;
        for (var i = 0; i < updatedLines.length && toAllocate > 0; i++) {
          final sl = updatedLines[i];
          if (sl.productId != prodId || sl.remainingReturnableBase <= 0) {
            continue;
          }
          final take = toAllocate < sl.remainingReturnableBase
              ? toAllocate
              : sl.remainingReturnableBase;
          updatedLines[i] = PosSaleLine(
            productId: sl.productId,
            productUomId: sl.productUomId,
            inputQty: sl.inputQty,
            qtyBase: sl.qtyBase,
            unitPriceMinor: sl.unitPriceMinor,
            lineTotalMinor: sl.lineTotalMinor,
            discountMinor: sl.discountMinor,
            taxMinor: sl.taxMinor,
            unitCostMinor: sl.unitCostMinor,
            returnedBase: sl.returnedBase + take,
          );
          toAllocate -= take;
        }
      }
    }

    if (origSaleId != null && origSale != null) {
      final totalSoldBase = updatedLines.fold<int>(0, (s, l) => s + l.qtyBase);
      final totalReturnedBase = updatedLines.fold<int>(
        0,
        (s, l) => s + l.returnedBase,
      );
      final nextStatus =
          (totalSoldBase > 0 && totalReturnedBase >= totalSoldBase)
          ? PosSaleStatus.refunded
          : PosSaleStatus.partiallyRefunded;

      _sales[origSaleId] = PosSale(
        id: origSale.id,
        orgId: origSale.orgId,
        posTerminalId: origSale.posTerminalId,
        locationNodeId: origSale.locationNodeId,
        stockNodeId: origSale.stockNodeId,
        receiptNo: origSale.receiptNo,
        totalMinor: origSale.totalMinor,
        status: nextStatus,
        idempotencyKey: origSale.idempotencyKey,
        soldAt: origSale.soldAt,
        lines: updatedLines,
        shiftId: origSale.shiftId,
        subtotalMinor: origSale.subtotalMinor,
        discountMinor: origSale.discountMinor,
        taxMinor: origSale.taxMinor,
        taxInclusive: origSale.taxInclusive,
        tenderedMinor: origSale.tenderedMinor,
        changeMinor: origSale.changeMinor,
        customerId: origSale.customerId,
        customerName: origSale.customerName,
        promoCode: origSale.promoCode,
        loyaltyPointsEarned: origSale.loyaltyPointsEarned,
        loyaltyPointsRedeemed: origSale.loyaltyPointsRedeemed,
        notes: origSale.notes,
        voidReason: origSale.voidReason,
        voidedAt: origSale.voidedAt,
        syncSeq: _nextSeq(),
        payments: origSale.payments,
      );

      final refundMinor = (totalSoldBase > 0 && eventReturnedBase > 0)
          ? ((origSale.totalMinor * eventReturnedBase) +
                    (totalSoldBase ~/ 2)) ~/
                totalSoldBase
          : 0;
      if ((refundMethod == 'cash' || refundMethod == 'original') &&
          refundMinor > 0) {
        var cashRefundMinor = 0;
        if (refundMethod == 'cash') {
          cashRefundMinor = refundMinor;
        } else {
          final origCashNet = origSale.payments.isNotEmpty
              ? (origSale.payments
                            .where((p) => p.method == PosPaymentMethod.cash)
                            .fold<int>(0, (s, p) => s + p.amountMinor) -
                        origSale.changeMinor)
                    .clamp(0, 1 << 50)
              : origSale.totalMinor;
          if (origCashNet > 0 && origSale.totalMinor > 0) {
            cashRefundMinor =
                ((refundMinor * origCashNet) + (origSale.totalMinor ~/ 2)) ~/
                origSale.totalMinor;
            if (cashRefundMinor > origCashNet) {
              cashRefundMinor = origCashNet;
            }
          }
        }
        if (cashRefundMinor > 0) {
          final candidateId = shiftId ?? origSale.shiftId;
          final targetShift = candidateId != null
              ? _shifts[candidateId]
              : _shifts.values
                    .where(
                      (s) =>
                          s.orgId == orgId &&
                          s.posTerminalId == terminal.id &&
                          s.isOpen,
                    )
                    .firstOrNull;
          if (targetShift != null && targetShift.isOpen) {
            _shifts[targetShift.id] = PosShift(
              id: targetShift.id,
              orgId: targetShift.orgId,
              posTerminalId: targetShift.posTerminalId,
              cashierUserId: targetShift.cashierUserId,
              status: targetShift.status,
              openingFloatMinor: targetShift.openingFloatMinor,
              expectedCashMinor:
                  targetShift.expectedCashMinor - cashRefundMinor,
              openedAt: targetShift.openedAt,
              notes: targetShift.notes,
              syncSeq: _nextSeq(),
              cashMovements: targetShift.cashMovements,
            );
          }
        }
      } else if (refundMethod == 'store_credit' &&
          refundMinor > 0 &&
          returnCustomerId != null) {
        final cust = _customers[returnCustomerId];
        if (cust == null || cust.orgId != orgId) {
          throw StateError(
            'CUSTOMER_NOT_FOUND: customer $returnCustomerId not found',
          );
        }
        final nowUtc = DateTime.now().toUtc();
        final nextCredit = cust.storeCreditMinor + refundMinor;
        _customers[cust.id] = cust.copyWith(
          storeCreditMinor: nextCredit,
          updatedAt: nowUtc,
          syncSeq: _nextSeq(),
        );
        _creditLedger.add(
          CustomerCreditEntry(
            id: _uuid.v7(),
            orgId: orgId,
            customerId: cust.id,
            entryType: CreditLedgerEntryType.returnRefund,
            deltaMinor: refundMinor,
            balanceAfterMinor: nextCredit,
            referenceSaleId: origSaleId,
            note: 'Return refund ${origSale.receiptNo}',
            occurredAt: nowUtc,
            syncSeq: _nextSeq(),
          ),
        );
      }

      if (origSale.customerId != null &&
          origSale.loyaltyPointsEarned > 0 &&
          totalSoldBase > 0 &&
          eventReturnedBase > 0) {
        final cust = _customers[origSale.customerId!];
        if (cust != null && cust.orgId == orgId) {
          final propPts =
              ((origSale.loyaltyPointsEarned * eventReturnedBase) +
                  (totalSoldBase ~/ 2)) ~/
              totalSoldBase;
          final clawback = propPts < cust.loyaltyPoints
              ? propPts
              : cust.loyaltyPoints;
          if (clawback > 0) {
            final nowUtc = DateTime.now().toUtc();
            final nextPoints = cust.loyaltyPoints - clawback;
            _customers[cust.id] = cust.copyWith(
              loyaltyPoints: nextPoints,
              updatedAt: nowUtc,
              syncSeq: _nextSeq(),
            );
            _loyaltyLedger.add(
              CustomerLoyaltyEntry(
                id: _uuid.v7(),
                orgId: orgId,
                customerId: cust.id,
                entryType: LoyaltyLedgerEntryType.returnClawback,
                deltaPoints: -clawback,
                pointsAfter: nextPoints,
                referenceSaleId: origSaleId,
                note: 'Return clawback ${origSale.receiptNo}',
                occurredAt: nowUtc,
                syncSeq: _nextSeq(),
              ),
            );
          }
        }
      }
    }
  }
}
