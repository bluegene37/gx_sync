// Gene - Dec, 30, 2026: Milestone 9 & 10 Local Demo handlers for serial tracking, BOM/kits, PINs, and audit logs
part of '../local_demo_backend.dart';

extension LocalDemoSerialsKits on LocalDemoBackend {
  String _bomKey(String orgId, String parentId, String componentId) =>
      '$orgId|$parentId|$componentId';

  String _pinKey(String orgId, String userId) => '$orgId|$userId';

  void _recordDemoAudit({
    required String orgId,
    String? actorUserId,
    String? authorizerUserId,
    required String action,
    required String entityType,
    required String entityId,
    required String summary,
    Map<String, dynamic> metadata = const {},
  }) {
    final id = _uuid.v7();
    _auditLogs.add(
      AuditLogEntry(
        id: id,
        orgId: orgId,
        actorUserId: actorUserId,
        authorizerUserId: authorizerUserId,
        action: action,
        entityType: entityType,
        entityId: entityId,
        summary: summary,
        metadata: metadata,
        occurredAt: DateTime.now().toUtc(),
        syncSeq: _nextSeq(),
      ),
    );
  }

  List<String> _extractDemoSerials(dynamic raw) {
    if (raw == null) return const [];
    if (raw is! List) {
      throw StateError('INVALID_PAYLOAD: serial_nos must be a list');
    }
    final result = <String>[];
    final seen = <String>{};
    for (final item in raw) {
      final clean = item.toString().trim();
      if (clean.isEmpty) {
        throw StateError('INVALID_SERIAL: serial number cannot be empty');
      }
      if (!seen.add(clean)) {
        throw StateError(
          'DUPLICATE_SERIAL: duplicate serial $clean in payload',
        );
      }
      result.add(clean);
    }
    return result;
  }

  InventorySerial? _findDemoSerial(
    String orgId,
    String productId,
    String serialNo,
  ) {
    for (final s in _serials.values) {
      if (s.orgId == orgId &&
          s.productId == productId &&
          s.serialNo == serialNo) {
        return s;
      }
    }
    return null;
  }

  void _demoReceiveSerials({
    required String orgId,
    required String productId,
    required String nodeId,
    required List<String> serialNos,
    required int unitCostMinor,
    String? lotId,
  }) {
    final now = DateTime.now().toUtc();
    for (final sn in serialNos) {
      if (_findDemoSerial(orgId, productId, sn) != null) {
        throw StateError(
          'DUPLICATE_SERIAL: serial $sn already exists for product $productId',
        );
      }
      final id = _uuid.v7();
      _serials[id] = InventorySerial(
        id: id,
        orgId: orgId,
        productId: productId,
        serialNo: sn,
        nodeId: nodeId,
        lotId: lotId,
        status: SerialStatus.inStock,
        unitCostMinor: unitCostMinor,
        updatedAt: now,
        syncSeq: _nextSeq(),
      );
    }
  }

  void _demoUpdateSerials({
    required String orgId,
    required String productId,
    required List<String> serialNos,
    required SerialStatus expectedStatus,
    String? expectedNodeId,
    String? expectedSaleId,
    required SerialStatus nextStatus,
    String? nextNodeId,
    String? nextSaleId,
    bool clearSaleId = false,
  }) {
    final now = DateTime.now().toUtc();
    for (final sn in serialNos) {
      final existing = _findDemoSerial(orgId, productId, sn);
      if (existing == null ||
          existing.status != expectedStatus ||
          (expectedNodeId != null && existing.nodeId != expectedNodeId) ||
          (expectedSaleId != null && existing.lastSaleId != expectedSaleId)) {
        throw StateError(
          'SERIAL_NOT_AVAILABLE: serial $sn is not ${expectedStatus.wire}',
        );
      }
      _serials[existing.id] = InventorySerial(
        id: existing.id,
        orgId: existing.orgId,
        productId: existing.productId,
        serialNo: existing.serialNo,
        nodeId: nextNodeId,
        lotId: existing.lotId,
        status: nextStatus,
        unitCostMinor: existing.unitCostMinor,
        lastSaleId: clearSaleId ? null : (nextSaleId ?? existing.lastSaleId),
        warrantyExpiresAt: existing.warrantyExpiresAt,
        notes: existing.notes,
        updatedAt: now,
        syncSeq: _nextSeq(),
      );
    }
  }

  List<ProductBomComponent> _demoBomForParent(
    String orgId,
    String parentProductId,
  ) {
    return _bomComponents.values
        .where((b) => b.orgId == orgId && b.parentProductId == parentProductId)
        .toList()
      ..sort((a, b) => a.componentProductId.compareTo(b.componentProductId));
  }

  int _demoUnitCostAtNode(String orgId, String nodeId, String productId) {
    final val = _valuations['$orgId|$nodeId|$productId'];
    if (val != null) return val.avgUnitCostMinor;
    return _products[productId]?.costMinor ?? 0;
  }

  void _applyKitAssembleEvent({
    required String orgId,
    required String deviceId,
    required Map<String, dynamic> payload,
    required bool disassemble,
  }) {
    final nodeId = payload['node_id'] as String;
    final kitId = payload['kit_product_id'] as String;
    final qtyBase = (payload['qty_base'] as num?)?.toInt() ?? 0;
    final notes = (payload['notes'] as String?)?.trim() ?? '';
    _assertPhysicalNode(orgId, nodeId);
    if (qtyBase <= 0) {
      throw StateError('INVALID_QTY: kit qty_base must be > 0');
    }
    final kit = _products[kitId];
    if (kit == null ||
        kit.orgId != orgId ||
        !kit.isActive ||
        kit.kitMode != KitMode.assembled) {
      throw StateError(
        'INVALID_KIT_PRODUCT: product $kitId must be an active assembled kit',
      );
    }
    final bom = _demoBomForParent(orgId, kitId);
    if (bom.isEmpty) {
      throw StateError(
        'EMPTY_KIT_BOM: assembled kit ${kit.sku} has no BOM components',
      );
    }

    final node = _nodes[nodeId];
    if (!disassemble) {
      var unitCost = 0;
      for (final comp in bom) {
        final needed = comp.qtyBase * qtyBase;
        final available = _getBalance(orgId, nodeId, comp.componentProductId);
        if (node != null && !node.allowNegativeStock && available < needed) {
          throw StateError(
            'INSUFFICIENT_STOCK: component ${comp.componentProductId} has $available, needs $needed',
          );
        }
        unitCost +=
            comp.qtyBase *
            _demoUnitCostAtNode(orgId, nodeId, comp.componentProductId);
      }
      final serials = _extractDemoSerials(payload['serial_nos']);
      if (kit.trackSerials && serials.length != qtyBase) {
        throw StateError(
          'SERIAL_COUNT_MISMATCH: expected $qtyBase serials for ${kit.sku}',
        );
      }

      for (final comp in bom) {
        final needed = comp.qtyBase * qtyBase;
        _adjustBalance(orgId, nodeId, comp.componentProductId, -needed);
        _recordDemoLedger(
          orgId: orgId,
          fromNodeId: nodeId,
          toNodeId: 'SYS_ADJUSTMENT',
          productId: comp.componentProductId,
          qtyBase: needed,
          reason: 'kit_assembly',
          referenceType: 'kit_assemble',
          referenceId: kitId,
          deviceId: deviceId,
          note: notes.isEmpty ? 'Assemble ${kit.sku}' : notes,
        );
      }

      final prevQty = _getBalance(orgId, nodeId, kitId);
      final prevVal = _valuations['$orgId|$nodeId|$kitId'];
      final prevAvg = prevVal?.avgUnitCostMinor ?? kit.costMinor;
      _adjustBalance(orgId, nodeId, kitId, qtyBase);
      _recordDemoLedger(
        orgId: orgId,
        fromNodeId: 'SYS_ADJUSTMENT',
        toNodeId: nodeId,
        productId: kitId,
        qtyBase: qtyBase,
        reason: 'kit_assembly',
        referenceType: 'kit_assemble',
        referenceId: kitId,
        deviceId: deviceId,
        note: notes.isEmpty ? 'Assemble ${kit.sku}' : notes,
      );

      final nextQty = prevQty + qtyBase;
      final newAvg = prevQty <= 0
          ? unitCost
          : ((prevQty * prevAvg) + (qtyBase * unitCost) + (nextQty ~/ 2)) ~/
                nextQty;
      _valuations['$orgId|$nodeId|$kitId'] = StockValuation(
        orgId: orgId,
        nodeId: nodeId,
        productId: kitId,
        avgUnitCostMinor: newAvg,
        totalValueMinor: nextQty * newAvg,
        updatedAt: DateTime.now().toUtc(),
        syncSeq: _nextSeq(),
      );

      if (kit.trackSerials) {
        _demoReceiveSerials(
          orgId: orgId,
          productId: kitId,
          nodeId: nodeId,
          serialNos: serials,
          unitCostMinor: unitCost,
        );
      }

      _recordDemoAudit(
        orgId: orgId,
        actorUserId: _members.values.firstOrNull?.userId,
        action: 'kit_assemble',
        entityType: 'product',
        entityId: kitId,
        summary: 'Assembled ${qtyBase}x ${kit.sku}',
      );
    } else {
      final available = _getBalance(orgId, nodeId, kitId);
      if (node != null && !node.allowNegativeStock && available < qtyBase) {
        throw StateError(
          'INSUFFICIENT_STOCK: kit ${kit.sku} has $available, needs $qtyBase',
        );
      }
      final serials = _extractDemoSerials(payload['serial_nos']);
      if (kit.trackSerials) {
        if (serials.length != qtyBase) {
          throw StateError(
            'SERIAL_COUNT_MISMATCH: expected $qtyBase serials for ${kit.sku}',
          );
        }
        _demoUpdateSerials(
          orgId: orgId,
          productId: kitId,
          serialNos: serials,
          expectedStatus: SerialStatus.inStock,
          expectedNodeId: nodeId,
          nextStatus: SerialStatus.scrapped,
          nextNodeId: null,
        );
      }

      _adjustBalance(orgId, nodeId, kitId, -qtyBase);
      _recordDemoLedger(
        orgId: orgId,
        fromNodeId: nodeId,
        toNodeId: 'SYS_ADJUSTMENT',
        productId: kitId,
        qtyBase: qtyBase,
        reason: 'kit_assembly',
        referenceType: 'kit_disassemble',
        referenceId: kitId,
        deviceId: deviceId,
        note: notes.isEmpty ? 'Disassemble ${kit.sku}' : notes,
      );

      for (final comp in bom) {
        final restored = comp.qtyBase * qtyBase;
        _adjustBalance(orgId, nodeId, comp.componentProductId, restored);
        _recordDemoLedger(
          orgId: orgId,
          fromNodeId: 'SYS_ADJUSTMENT',
          toNodeId: nodeId,
          productId: comp.componentProductId,
          qtyBase: restored,
          reason: 'kit_assembly',
          referenceType: 'kit_disassemble',
          referenceId: kitId,
          deviceId: deviceId,
          note: notes.isEmpty ? 'Disassemble ${kit.sku}' : notes,
        );
      }

      _recordDemoAudit(
        orgId: orgId,
        actorUserId: _members.values.firstOrNull?.userId,
        action: 'kit_disassemble',
        entityType: 'product',
        entityId: kitId,
        summary: 'Disassembled ${qtyBase}x ${kit.sku}',
      );
    }
  }

  Future<List<ProductBomComponent>> _demoUpsertProductBom({
    required String orgId,
    required String parentProductId,
    required List<BomComponentInput> components,
  }) async {
    final parent = _products[parentProductId];
    if (parent == null || parent.orgId != orgId) {
      throw StateError('PRODUCT_NOT_FOUND: parent product not found');
    }
    if (components.isNotEmpty && parent.kitMode == KitMode.none) {
      throw StateError(
        'INVALID_KIT_MODE: product ${parent.sku} must be virtual or assembled',
      );
    }

    final seen = <String>{};
    for (final c in components) {
      if (c.componentProductId == parentProductId) {
        throw StateError('BOM_CYCLE_DETECTED: product cannot contain itself');
      }
      if (c.qtyBase <= 0) {
        throw StateError('INVALID_QTY: BOM qty_base must be > 0');
      }
      if (!seen.add(c.componentProductId)) {
        throw StateError(
          'DUPLICATE_BOM_COMPONENT: duplicate component ${c.componentProductId}',
        );
      }
      final compProd = _products[c.componentProductId];
      if (compProd == null || compProd.orgId != orgId) {
        throw StateError('PRODUCT_NOT_FOUND: component not found');
      }
    }

    // BFS cycle detection against existing BOM edges
    final queue = List<String>.of(seen);
    final visited = <String>{};
    while (queue.isNotEmpty) {
      final curr = queue.removeAt(0);
      if (!visited.add(curr)) continue;
      for (final edge in _bomComponents.values) {
        if (edge.orgId == orgId && edge.parentProductId == curr) {
          if (edge.componentProductId == parentProductId) {
            throw StateError(
              'BOM_CYCLE_DETECTED: circular BOM dependency detected',
            );
          }
          queue.add(edge.componentProductId);
        }
      }
    }

    final keysToRemove = _bomComponents.entries
        .where(
          (e) =>
              e.value.orgId == orgId &&
              e.value.parentProductId == parentProductId &&
              !seen.contains(e.value.componentProductId),
        )
        .map((e) => e.key)
        .toList();
    for (final key in keysToRemove) {
      final removed = _bomComponents.remove(key);
      if (removed != null) {
        _tombstones.add(
          SyncTombstone(
            tableName: 'product_bom_components',
            recordId:
                '${removed.parentProductId}:${removed.componentProductId}',
            syncSeq: _nextSeq(),
          ),
        );
      }
    }

    for (final c in components) {
      _bomComponents[_bomKey(
        orgId,
        parentProductId,
        c.componentProductId,
      )] = ProductBomComponent(
        orgId: orgId,
        parentProductId: parentProductId,
        componentProductId: c.componentProductId,
        qtyBase: c.qtyBase,
        syncSeq: _nextSeq(),
      );
    }

    _recordDemoAudit(
      orgId: orgId,
      actorUserId: _members.values.firstOrNull?.userId,
      action: 'bom_updated',
      entityType: 'product',
      entityId: parentProductId,
      summary: 'Updated BOM for ${parent.sku} (${components.length} items)',
    );

    return _demoBomForParent(orgId, parentProductId);
  }

  Future<InventorySerial> _demoUpdateInventorySerial({
    required String orgId,
    required String serialId,
    SerialStatus? status,
    DateTime? warrantyExpiresAt,
    bool clearWarranty = false,
    String? notes,
  }) async {
    final existing = _serials[serialId];
    if (existing == null || existing.orgId != orgId) {
      throw StateError('SERIAL_NOT_FOUND: serial $serialId not found');
    }
    final nextStatus = status ?? existing.status;
    final nextNodeId =
        (nextStatus != existing.status &&
            (nextStatus == SerialStatus.quarantined ||
                nextStatus == SerialStatus.scrapped ||
                nextStatus == SerialStatus.inTransit ||
                nextStatus == SerialStatus.sold))
        ? null
        : existing.nodeId;
    final updated = InventorySerial(
      id: existing.id,
      orgId: existing.orgId,
      productId: existing.productId,
      serialNo: existing.serialNo,
      nodeId: nextNodeId,
      lotId: existing.lotId,
      status: nextStatus,
      unitCostMinor: existing.unitCostMinor,
      lastSaleId: existing.lastSaleId,
      warrantyExpiresAt: clearWarranty
          ? null
          : (warrantyExpiresAt ?? existing.warrantyExpiresAt),
      notes: notes ?? existing.notes,
      updatedAt: DateTime.now().toUtc(),
      syncSeq: _nextSeq(),
    );
    _serials[serialId] = updated;
    if (nextStatus != existing.status) {
      _recordDemoAudit(
        orgId: orgId,
        actorUserId: _members.values.firstOrNull?.userId,
        action: 'serial_status_updated',
        entityType: 'inventory_serial',
        entityId: serialId,
        summary:
            'Updated serial ${existing.serialNo} from ${existing.status.wire} to ${nextStatus.wire}',
      );
    }
    return updated;
  }

  Future<OrgMemberPin> _demoSetOrgMemberPin({
    required String orgId,
    required String targetUserId,
    required String pinSalt,
    required String pinHashSha256,
  }) async {
    final member = _members.values
        .where((m) => m.orgId == orgId && m.userId == targetUserId)
        .firstOrNull;
    final role = member?.role ?? 'owner';
    final pin = OrgMemberPin(
      orgId: orgId,
      userId: targetUserId,
      role: role,
      pinSalt: pinSalt.trim(),
      pinHashSha256: pinHashSha256.trim().toLowerCase(),
      updatedAt: DateTime.now().toUtc(),
      syncSeq: _nextSeq(),
    );
    _memberPins[_pinKey(orgId, targetUserId)] = pin;
    _recordDemoAudit(
      orgId: orgId,
      actorUserId: targetUserId,
      action: 'pin_set',
      entityType: 'org_member',
      entityId: targetUserId,
      summary: 'Updated floor PIN for member role $role',
    );
    return pin;
  }

  Future<void> _demoClearOrgMemberPin({
    required String orgId,
    required String targetUserId,
  }) async {
    final removed = _memberPins.remove(_pinKey(orgId, targetUserId));
    if (removed != null) {
      _tombstones.add(
        SyncTombstone(
          tableName: 'org_member_pins',
          recordId: targetUserId,
          syncSeq: _nextSeq(),
        ),
      );
    }
    _recordDemoAudit(
      orgId: orgId,
      actorUserId: targetUserId,
      action: 'pin_cleared',
      entityType: 'org_member',
      entityId: targetUserId,
      summary: 'Cleared floor PIN',
    );
  }
}
