// Gene - Dec, 25, 2026: Milestone 5 Local Demo parity for reorder policies, stocktakes, suppliers, POs, and lot/expiry tracking
part of '../local_demo_backend.dart';

extension LocalDemoWarehouseOps on LocalDemoBackend {
  void _seedMilestone5WarehouseOps() {
    final now = DateTime.now().toUtc();

    // Seed 2 realistic suppliers
    _suppliers[LocalDemoBackend.supAquaId] = Supplier(
      id: LocalDemoBackend.supAquaId,
      orgId: LocalDemoBackend.demoOrgId,
      code: 'SUP-AQUA',
      name: 'Pacific Beverage Supply',
      contactName: 'Elena Cruz',
      email: 'orders@pacificbev.example.com',
      phone: '+1-555-0142',
      address: '410 Harbor Freight Way',
      leadTimeDays: 2,
      isActive: true,
      syncSeq: _nextSeq(),
    );
    _suppliers[LocalDemoBackend.supRoastId] = Supplier(
      id: LocalDemoBackend.supRoastId,
      orgId: LocalDemoBackend.demoOrgId,
      code: 'SUP-ROAST',
      name: 'Alpine Roasters & Snacks',
      contactName: 'Marcus Chen',
      email: 'supply@alpineroasters.example.com',
      phone: '+1-555-0198',
      address: '88 Highland Roastery Rd',
      leadTimeDays: 5,
      isActive: true,
      syncSeq: _nextSeq(),
    );

    // Seed per-node reorder policies (BRANCH-01 Water has 36 on hand vs min 48 -> active alert!)
    _reorderPolicies['${LocalDemoBackend.demoOrgId}|${LocalDemoBackend.branch1Id}|${LocalDemoBackend.prodWaterId}'] =
        NodeReorderPolicy(
          orgId: LocalDemoBackend.demoOrgId,
          nodeId: LocalDemoBackend.branch1Id,
          productId: LocalDemoBackend.prodWaterId,
          minStockBase: 48,
          reorderQtyBase: 96,
          updatedAt: now,
          syncSeq: _nextSeq(),
        );
    _reorderPolicies['${LocalDemoBackend.demoOrgId}|${LocalDemoBackend.outlet2Id}|${LocalDemoBackend.prodCoffeeId}'] =
        NodeReorderPolicy(
          orgId: LocalDemoBackend.demoOrgId,
          nodeId: LocalDemoBackend.outlet2Id,
          productId: LocalDemoBackend.prodCoffeeId,
          minStockBase: 24,
          reorderQtyBase: 48,
          updatedAt: now,
          syncSeq: _nextSeq(),
        );
    _reorderPolicies['${LocalDemoBackend.demoOrgId}|${LocalDemoBackend.whMainId}|${LocalDemoBackend.prodChipsId}'] =
        NodeReorderPolicy(
          orgId: LocalDemoBackend.demoOrgId,
          nodeId: LocalDemoBackend.whMainId,
          productId: LocalDemoBackend.prodChipsId,
          minStockBase: 250,
          reorderQtyBase: 400,
          updatedAt: now,
          syncSeq: _nextSeq(),
        );

    // Seed 1 open Purchase Order ready for GRN receiving
    _purchaseOrders[LocalDemoBackend.samplePoId] = PurchaseOrder(
      id: LocalDemoBackend.samplePoId,
      orgId: LocalDemoBackend.demoOrgId,
      supplierId: LocalDemoBackend.supAquaId,
      targetNodeId: LocalDemoBackend.whMainId,
      poNo: 'PO-2026-001',
      status: PurchaseOrderStatus.ordered,
      expectedAt: now.add(const Duration(days: 2)),
      shippingCostMinor: 4500,
      otherCostMinor: 500,
      notes: 'Weekly beverage restock with pallet freight',
      createdAt: now.subtract(const Duration(days: 1)),
      orderedAt: now.subtract(const Duration(hours: 20)),
      syncSeq: _nextSeq(),
    );
    const poLine1Id = '00000000-0000-4000-8000-000000000951';
    const poLine2Id = '00000000-0000-4000-8000-000000000952';
    _poLines[poLine1Id] = PurchaseOrderLine(
      id: poLine1Id,
      orgId: LocalDemoBackend.demoOrgId,
      poId: LocalDemoBackend.samplePoId,
      productId: LocalDemoBackend.prodWaterId,
      inputUomId: LocalDemoBackend.uomWaterCase24Id,
      orderedBase: 240,
      receivedBase: 0,
      unitCostMinor: 60,
      syncSeq: _nextSeq(),
    );
    _poLines[poLine2Id] = PurchaseOrderLine(
      id: poLine2Id,
      orgId: LocalDemoBackend.demoOrgId,
      poId: LocalDemoBackend.samplePoId,
      productId: LocalDemoBackend.prodChipsId,
      inputUomId: LocalDemoBackend.uomChipsBox20Id,
      orderedBase: 100,
      receivedBase: 0,
      unitCostMinor: 110,
      syncSeq: _nextSeq(),
    );

    // Seed opt-in inventory lots with FEFO expiry alerts (5 days & 18 days)
    const lot1Id = '00000000-0000-4000-8000-000000000961';
    const lot2Id = '00000000-0000-4000-8000-000000000962';
    const lot3Id = '00000000-0000-4000-8000-000000000963';
    _lots[lot1Id] = InventoryLot(
      id: lot1Id,
      orgId: LocalDemoBackend.demoOrgId,
      productId: LocalDemoBackend.prodWaterId,
      lotCode: 'LOT-WTR-26A',
      manufacturedAt: now.subtract(const Duration(days: 175)),
      expiresAt: now.add(const Duration(days: 5)),
      supplierId: LocalDemoBackend.supAquaId,
      notes: 'Front-shelf FEFO priority batch',
      createdAt: now.subtract(const Duration(days: 30)),
      syncSeq: _nextSeq(),
    );
    _lots[lot2Id] = InventoryLot(
      id: lot2Id,
      orgId: LocalDemoBackend.demoOrgId,
      productId: LocalDemoBackend.prodCoffeeId,
      lotCode: 'LOT-COF-26B',
      manufacturedAt: now.subtract(const Duration(days: 70)),
      expiresAt: now.add(const Duration(days: 18)),
      supplierId: LocalDemoBackend.supRoastId,
      notes: 'Roast batch #42',
      createdAt: now.subtract(const Duration(days: 20)),
      syncSeq: _nextSeq(),
    );
    _lots[lot3Id] = InventoryLot(
      id: lot3Id,
      orgId: LocalDemoBackend.demoOrgId,
      productId: LocalDemoBackend.prodWaterId,
      lotCode: 'LOT-WTR-26C',
      manufacturedAt: now.subtract(const Duration(days: 10)),
      expiresAt: now.add(const Duration(days: 150)),
      supplierId: LocalDemoBackend.supAquaId,
      createdAt: now.subtract(const Duration(days: 5)),
      syncSeq: _nextSeq(),
    );

    _lotBalances['${LocalDemoBackend.demoOrgId}|${LocalDemoBackend.branch1Id}|$lot1Id'] =
        LotBalance(
          orgId: LocalDemoBackend.demoOrgId,
          nodeId: LocalDemoBackend.branch1Id,
          lotId: lot1Id,
          productId: LocalDemoBackend.prodWaterId,
          onHandBase: 18,
          updatedAt: now,
          syncSeq: _nextSeq(),
        );
    _lotBalances['${LocalDemoBackend.demoOrgId}|${LocalDemoBackend.whMainId}|$lot2Id'] =
        LotBalance(
          orgId: LocalDemoBackend.demoOrgId,
          nodeId: LocalDemoBackend.whMainId,
          lotId: lot2Id,
          productId: LocalDemoBackend.prodCoffeeId,
          onHandBase: 48,
          updatedAt: now,
          syncSeq: _nextSeq(),
        );
    _lotBalances['${LocalDemoBackend.demoOrgId}|${LocalDemoBackend.whMainId}|$lot3Id'] =
        LotBalance(
          orgId: LocalDemoBackend.demoOrgId,
          nodeId: LocalDemoBackend.whMainId,
          lotId: lot3Id,
          productId: LocalDemoBackend.prodWaterId,
          onHandBase: 480,
          updatedAt: now,
          syncSeq: _nextSeq(),
        );
  }

  void _applyStocktakeCommitEvent({
    required String orgId,
    required String deviceId,
    required Map<String, dynamic> payload,
  }) {
    final nodeId = payload['node_id'] as String;
    _assertPhysicalNode(orgId, nodeId);
    final sessionId = (payload['session_id'] as String?) ?? _uuid.v7();
    final sessionNo =
        (payload['session_no'] as String?) ??
        'STK-${sessionId.replaceAll('-', '').substring(0, 8).toUpperCase()}';
    final notes = (payload['notes'] as String?)?.trim() ?? '';
    final rawLines = payload['lines'] as List<dynamic>? ?? const [];
    if (rawLines.isEmpty) {
      throw StateError('INVALID_PAYLOAD: stocktake_commit requires lines');
    }

    final now = DateTime.now().toUtc();
    _stocktakes[sessionId] = StocktakeSession(
      id: sessionId,
      orgId: orgId,
      nodeId: nodeId,
      sessionNo: sessionNo,
      status: StocktakeStatus.committed,
      notes: notes,
      startedAt: now,
      committedAt: now,
      syncSeq: _nextSeq(),
    );

    for (final raw in rawLines) {
      final line = Map<String, dynamic>.from(raw as Map);
      final prodId = line['product_id'] as String;
      final counted = (line['counted_base'] as num).toInt();
      if (counted < 0) {
        throw StateError('INVALID_COUNT: counted_base must be >= 0');
      }
      final expected = _getBalance(orgId, nodeId, prodId);
      final variance = counted - expected;
      final unitCost = _products[prodId]?.costMinor ?? 0;

      final lineId = _uuid.v7();
      _stocktakeLines[lineId] = StocktakeLine(
        id: lineId,
        orgId: orgId,
        sessionId: sessionId,
        productId: prodId,
        expectedBase: expected,
        countedBase: counted,
        varianceBase: variance,
        unitCostMinor: unitCost,
        syncSeq: _nextSeq(),
      );

      if (variance != 0) {
        _adjustBalance(orgId, nodeId, prodId, variance);
        _recordDemoLedger(
          orgId: orgId,
          fromNodeId: variance > 0 ? 'SYS_ADJUSTMENT' : nodeId,
          toNodeId: variance > 0 ? nodeId : 'SYS_ADJUSTMENT',
          productId: prodId,
          qtyBase: variance.abs(),
          reason: 'adjustment',
          referenceType: 'stocktake',
          referenceId: sessionId,
          deviceId: deviceId,
          note: 'Stocktake $sessionNo',
        );
        final discId = _uuid.v7();
        _discrepancies[discId] = StockDiscrepancy(
          id: discId,
          orgId: orgId,
          nodeId: nodeId,
          productId: prodId,
          discrepancyType: DiscrepancyType.stocktakeVariance,
          expectedBase: expected,
          actualBase: counted,
          varianceBase: variance,
          referenceType: 'stocktake',
          referenceId: sessionId,
          status: 'open',
          syncSeq: _nextSeq(),
        );
      }
    }
  }

  void _applyPoReceiveEvent({
    required String orgId,
    required String deviceId,
    required Map<String, dynamic> payload,
  }) {
    final poId = payload['po_id'] as String;
    final po = _purchaseOrders[poId];
    if (po == null || po.orgId != orgId) {
      throw StateError('PO_NOT_FOUND: purchase order $poId not found');
    }
    if (!po.canReceive) {
      throw StateError('INVALID_PO_STATE: PO ${po.poNo} cannot be received');
    }
    final rawLines = payload['lines'] as List<dynamic>? ?? const [];
    if (rawLines.isEmpty) {
      throw StateError('INVALID_PAYLOAD: po_receive requires lines');
    }

    final now = DateTime.now().toUtc();
    for (final raw in rawLines) {
      final line = Map<String, dynamic>.from(raw as Map);
      final prodId = line['product_id'] as String;
      final recvBase = (line['received_base'] as num?)?.toInt() ?? 0;
      if (recvBase <= 0) continue;

      final existingLine = _poLines.values
          .where((l) => l.poId == poId && l.productId == prodId)
          .firstOrNull;
      if (existingLine == null) {
        throw StateError('PO_LINE_NOT_FOUND: product $prodId not on PO');
      }

      _adjustBalance(orgId, po.targetNodeId, prodId, recvBase);
      _recordDemoLedger(
        orgId: orgId,
        fromNodeId: 'SYS_SUPPLIER',
        toNodeId: po.targetNodeId,
        productId: prodId,
        qtyBase: recvBase,
        reason: 'receive',
        referenceType: 'purchase_order',
        referenceId: poId,
        deviceId: deviceId,
        note: 'GRN ${po.poNo}',
      );

      _poLines[existingLine.id] = PurchaseOrderLine(
        id: existingLine.id,
        orgId: existingLine.orgId,
        poId: existingLine.poId,
        productId: existingLine.productId,
        inputUomId: existingLine.inputUomId,
        orderedBase: existingLine.orderedBase,
        receivedBase: existingLine.receivedBase + recvBase,
        unitCostMinor: existingLine.unitCostMinor,
        syncSeq: _nextSeq(),
      );

      final lotCode = (line['lot_code'] as String?)?.trim().toUpperCase();
      final expiresAt = line['expires_at'] != null
          ? DateTime.tryParse(line['expires_at'] as String)
          : null;
      String? lotId;
      if (lotCode != null && lotCode.isNotEmpty) {
        var lot = _lots.values
            .where(
              (l) =>
                  l.orgId == orgId &&
                  l.productId == prodId &&
                  l.lotCode == lotCode,
            )
            .firstOrNull;
        if (lot == null) {
          lot = InventoryLot(
            id: _uuid.v7(),
            orgId: orgId,
            productId: prodId,
            lotCode: lotCode,
            expiresAt: expiresAt,
            supplierId: po.supplierId,
            createdAt: now,
            syncSeq: _nextSeq(),
          );
          _lots[lot.id] = lot;
        }
        lotId = lot.id;
        final lbKey = '$orgId|${po.targetNodeId}|${lot.id}';
        final prevLb = _lotBalances[lbKey];
        _lotBalances[lbKey] = LotBalance(
          orgId: orgId,
          nodeId: po.targetNodeId,
          lotId: lot.id,
          productId: prodId,
          onHandBase: (prevLb?.onHandBase ?? 0) + recvBase,
          updatedAt: now,
          syncSeq: _nextSeq(),
        );
      }

      final prod = _products[prodId];
      if (prod?.trackSerials == true) {
        final serials = _extractDemoSerials(line['serial_nos']);
        if (serials.length != recvBase) {
          throw StateError(
            'SERIAL_COUNT_MISMATCH: expected $recvBase serials for product $prodId',
          );
        }
        _demoReceiveSerials(
          orgId: orgId,
          productId: prodId,
          nodeId: po.targetNodeId,
          serialNos: serials,
          unitCostMinor: existingLine.unitCostMinor,
          lotId: lotId,
        );
      }
    }

    final allLines = _poLines.values.where((l) => l.poId == poId).toList();
    final allDone = allLines.every((l) => l.receivedBase >= l.orderedBase);
    _purchaseOrders[poId] = PurchaseOrder(
      id: po.id,
      orgId: po.orgId,
      supplierId: po.supplierId,
      targetNodeId: po.targetNodeId,
      poNo: po.poNo,
      status: allDone
          ? PurchaseOrderStatus.received
          : PurchaseOrderStatus.partiallyReceived,
      expectedAt: po.expectedAt,
      shippingCostMinor: po.shippingCostMinor,
      otherCostMinor: po.otherCostMinor,
      notes: po.notes,
      createdAt: po.createdAt,
      orderedAt: po.orderedAt,
      receivedAt: allDone ? now : po.receivedAt,
      syncSeq: _nextSeq(),
    );
  }

  void _applyLotQuarantineEvent({
    required String orgId,
    required String deviceId,
    required Map<String, dynamic> payload,
  }) {
    final nodeId = payload['node_id'] as String;
    final lotId = payload['lot_id'] as String;
    final lot = _lots[lotId];
    if (lot == null || lot.orgId != orgId) {
      throw StateError('LOT_NOT_FOUND: lot $lotId not found');
    }
    final lbKey = '$orgId|$nodeId|$lotId';
    final lb = _lotBalances[lbKey];
    if (lb != null && lb.onHandBase > 0) {
      _adjustBalance(orgId, nodeId, lot.productId, -lb.onHandBase);
      _recordDemoLedger(
        orgId: orgId,
        fromNodeId: nodeId,
        toNodeId: 'SYS_QUARANTINE',
        productId: lot.productId,
        qtyBase: lb.onHandBase,
        reason: 'adjustment',
        referenceType: 'lot_quarantine',
        referenceId: lotId,
        deviceId: deviceId,
        note: (payload['note'] as String?) ?? 'Quarantined lot ${lot.lotCode}',
      );
      _lotBalances[lbKey] = LotBalance(
        orgId: lb.orgId,
        nodeId: lb.nodeId,
        lotId: lb.lotId,
        productId: lb.productId,
        onHandBase: 0,
        updatedAt: DateTime.now().toUtc(),
        syncSeq: _nextSeq(),
      );
    }
    _lots[lotId] = InventoryLot(
      id: lot.id,
      orgId: lot.orgId,
      productId: lot.productId,
      lotCode: lot.lotCode,
      manufacturedAt: lot.manufacturedAt,
      expiresAt: lot.expiresAt,
      supplierId: lot.supplierId,
      notes: lot.notes,
      isQuarantined: true,
      createdAt: lot.createdAt,
      syncSeq: _nextSeq(),
    );
  }
}
