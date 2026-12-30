// Gene - Dec, 30, 2026: Milestone 11 Local Demo handlers for 3-way AP invoices, payments, and voiding
part of '../local_demo_backend.dart';

extension LocalDemoApAudit on LocalDemoBackend {
  void _seedMilestone11Ap() {
    final now = DateTime.now().toUtc();
    // Seed preferred suppliers on demo products for 1-click Auto-Replenishment grouping
    for (final entry in _products.entries.toList()) {
      final p = entry.value;
      if (p.orgId != LocalDemoBackend.demoOrgId) continue;
      final supId = p.id == LocalDemoBackend.prodWaterId
          ? LocalDemoBackend.supAquaId
          : LocalDemoBackend.supRoastId;
      _products[p.id] = Product(
        id: p.id,
        orgId: p.orgId,
        sku: p.sku,
        name: p.name,
        baseUom: p.baseUom,
        costMinor: p.costMinor,
        priceMinor: p.priceMinor,
        isActive: p.isActive,
        syncSeq: p.syncSeq,
        categoryId: p.categoryId,
        taxRateBps: p.taxRateBps,
        trackLots: p.trackLots,
        trackSerials: p.trackSerials,
        kitMode: p.kitMode,
        preferredSupplierId: p.preferredSupplierId ?? supId,
        reorderPointBase: p.reorderPointBase,
        reorderQtyBase: p.reorderQtyBase,
        description: p.description,
      );
    }

    // Seed one open vendor invoice due in 10 days so AP Aging starts populated
    const seedInvId = '00000000-0000-4000-8000-000000000991';
    const seedLineId = '00000000-0000-4000-8000-000000000992';
    _supplierInvoices[seedInvId] = SupplierInvoice(
      id: seedInvId,
      orgId: LocalDemoBackend.demoOrgId,
      supplierId: LocalDemoBackend.supRoastId,
      poId: null,
      invoiceNo: 'BILL-2026-001',
      status: SupplierInvoiceStatus.open,
      subtotalMinor: 12000,
      taxMinor: 960,
      totalMinor: 12960,
      paidMinor: 0,
      matchVarianceMinor: 0,
      issuedAt: now.subtract(const Duration(days: 5)),
      dueAt: now.add(const Duration(days: 10)),
      notes: 'Seeded coffee roastery freight & bags bill',
      createdAt: now.subtract(const Duration(days: 5)),
      syncSeq: _nextSeq(),
    );
    _supplierInvoiceLines[seedLineId] = SupplierInvoiceLine(
      id: seedLineId,
      orgId: LocalDemoBackend.demoOrgId,
      invoiceId: seedInvId,
      productId: LocalDemoBackend.prodCoffeeId,
      billedQtyBase: 30,
      unitCostMinor: 400,
      lineTotalMinor: 12000,
      syncSeq: _nextSeq(),
    );
  }

  Future<SupplierInvoice> _demoCreateSupplierInvoice({
    required String orgId,
    required String supplierId,
    required String invoiceNo,
    required List<SupplierInvoiceLineInput> lines,
    String? poId,
    int taxMinor = 0,
    DateTime? issuedAt,
    DateTime? dueAt,
    String notes = '',
    bool autoDisputeOnVariance = true,
  }) async {
    final cleanNo = invoiceNo.trim().toUpperCase();
    if (cleanNo.isEmpty) {
      throw StateError('INVALID_INPUT: invoice_no is required');
    }
    if (_suppliers[supplierId]?.orgId != orgId) {
      throw StateError('SUPPLIER_NOT_FOUND: supplier $supplierId not found');
    }
    if (lines.isEmpty) {
      throw StateError('INVALID_PAYLOAD: invoice requires at least one line');
    }
    if (_supplierInvoices.values.any(
      (i) =>
          i.orgId == orgId &&
          i.supplierId == supplierId &&
          i.invoiceNo == cleanNo,
    )) {
      throw StateError('DUPLICATE_INVOICE: invoice $cleanNo already exists');
    }

    if (poId != null) {
      final po = _purchaseOrders[poId];
      if (po == null || po.orgId != orgId) {
        throw StateError('PO_NOT_FOUND: purchase order $poId not found');
      }
      if (po.supplierId != supplierId) {
        throw StateError(
          'PO_SUPPLIER_MISMATCH: purchase order belongs to another supplier',
        );
      }
    }

    final now = DateTime.now().toUtc();
    final safeTax = taxMinor < 0 ? 0 : taxMinor;
    final invId = _uuid.v7();

    var subtotal = 0;
    var totalVar = 0;
    var hasVariance = false;
    final createdLines = <SupplierInvoiceLine>[];

    for (final input in lines) {
      if (input.billedQtyBase <= 0 || input.unitCostMinor < 0) {
        throw StateError(
          'INVALID_LINE: billedQtyBase must be > 0 and unitCostMinor >= 0',
        );
      }
      final prod = _products[input.productId];
      if (prod == null || prod.orgId != orgId) {
        throw StateError(
          'PRODUCT_NOT_FOUND: product ${input.productId} not found',
        );
      }

      final lineTotal = input.billedQtyBase * input.unitCostMinor;
      subtotal += lineTotal;
      var qtyVar = 0;
      var costVar = 0;

      if (poId != null) {
        var poReceived = 0;
        var poUnitCost = 0;
        for (final pol in _poLines.values) {
          if (pol.orgId == orgId &&
              pol.poId == poId &&
              pol.productId == input.productId) {
            poReceived += pol.receivedBase;
            if (pol.unitCostMinor > poUnitCost) {
              poUnitCost = pol.unitCostMinor;
            }
          }
        }
        qtyVar = input.billedQtyBase - poReceived;
        costVar = (input.unitCostMinor - poUnitCost) * input.billedQtyBase;
        totalVar += lineTotal - (poReceived * poUnitCost);
        if (qtyVar != 0 || costVar != 0) {
          hasVariance = true;
        }
      }

      final lineId = _uuid.v7();
      final line = SupplierInvoiceLine(
        id: lineId,
        orgId: orgId,
        invoiceId: invId,
        productId: input.productId,
        billedQtyBase: input.billedQtyBase,
        unitCostMinor: input.unitCostMinor,
        lineTotalMinor: lineTotal,
        qtyVarianceBase: qtyVar,
        costVarianceMinor: costVar,
        syncSeq: _nextSeq(),
      );
      createdLines.add(line);
      _supplierInvoiceLines[lineId] = line;
    }

    final status = (poId != null && autoDisputeOnVariance && hasVariance)
        ? SupplierInvoiceStatus.disputed
        : SupplierInvoiceStatus.open;

    final inv = SupplierInvoice(
      id: invId,
      orgId: orgId,
      supplierId: supplierId,
      poId: poId,
      invoiceNo: cleanNo,
      status: status,
      subtotalMinor: subtotal,
      taxMinor: safeTax,
      totalMinor: subtotal + safeTax,
      paidMinor: 0,
      matchVarianceMinor: totalVar,
      issuedAt: (issuedAt ?? now).toUtc(),
      dueAt: dueAt?.toUtc(),
      notes: notes.trim(),
      createdAt: now,
      syncSeq: _nextSeq(),
    );
    _supplierInvoices[invId] = inv;

    _recordDemoAudit(
      orgId: orgId,
      actorUserId: _members.values.firstOrNull?.userId,
      action: 'supplier_invoice_created',
      entityType: 'supplier_invoice',
      entityId: invId,
      summary: 'Created vendor invoice ${inv.invoiceNo} (${inv.status.wire})',
    );

    return inv;
  }

  Future<SupplierInvoice> _demoRecordSupplierPayment({
    required String orgId,
    required String invoiceId,
    required int amountMinor,
    String paymentMethod = 'bank_transfer',
    String referenceNo = '',
    DateTime? paidAt,
    String notes = '',
  }) async {
    if (amountMinor <= 0) {
      throw StateError('INVALID_AMOUNT: payment amount must be > 0');
    }
    final existing = _supplierInvoices[invoiceId];
    if (existing == null || existing.orgId != orgId) {
      throw StateError(
        'INVOICE_NOT_FOUND: supplier invoice $invoiceId not found',
      );
    }
    if (existing.status == SupplierInvoiceStatus.voided ||
        existing.status == SupplierInvoiceStatus.paid) {
      throw StateError(
        'INVALID_STATE: cannot pay invoice in status ${existing.status.wire}',
      );
    }
    final nextPaid = existing.paidMinor + amountMinor;
    if (nextPaid > existing.totalMinor) {
      throw StateError(
        'OVERPAYMENT_REJECTED: payment $amountMinor exceeds balance ${existing.balanceDueMinor}',
      );
    }
    final nextStatus = nextPaid >= existing.totalMinor
        ? SupplierInvoiceStatus.paid
        : SupplierInvoiceStatus.partiallyPaid;

    final payId = _uuid.v7();
    _supplierPayments[payId] = SupplierPayment(
      id: payId,
      orgId: orgId,
      invoiceId: invoiceId,
      amountMinor: amountMinor,
      paymentMethod: paymentMethod.trim().isEmpty
          ? 'bank_transfer'
          : paymentMethod.trim(),
      referenceNo: referenceNo.trim(),
      paidAt: (paidAt ?? DateTime.now()).toUtc(),
      notes: notes.trim(),
      createdBy: _members.values.firstOrNull?.userId,
      syncSeq: _nextSeq(),
    );

    final updated = SupplierInvoice(
      id: existing.id,
      orgId: existing.orgId,
      supplierId: existing.supplierId,
      poId: existing.poId,
      invoiceNo: existing.invoiceNo,
      status: nextStatus,
      subtotalMinor: existing.subtotalMinor,
      taxMinor: existing.taxMinor,
      totalMinor: existing.totalMinor,
      paidMinor: nextPaid,
      matchVarianceMinor: existing.matchVarianceMinor,
      issuedAt: existing.issuedAt,
      dueAt: existing.dueAt,
      notes: existing.notes,
      createdAt: existing.createdAt,
      syncSeq: _nextSeq(),
    );
    _supplierInvoices[invoiceId] = updated;

    _recordDemoAudit(
      orgId: orgId,
      actorUserId: _members.values.firstOrNull?.userId,
      action: 'supplier_payment_recorded',
      entityType: 'supplier_invoice',
      entityId: invoiceId,
      summary:
          'Recorded payment $amountMinor on ${existing.invoiceNo} (${nextStatus.wire})',
    );

    return updated;
  }

  Future<SupplierInvoice> _demoVoidSupplierInvoice({
    required String orgId,
    required String invoiceId,
    String reason = '',
  }) async {
    final existing = _supplierInvoices[invoiceId];
    if (existing == null || existing.orgId != orgId) {
      throw StateError(
        'INVOICE_NOT_FOUND: supplier invoice $invoiceId not found',
      );
    }
    if (existing.status == SupplierInvoiceStatus.voided) {
      throw StateError('INVALID_STATE: invoice is already voided');
    }
    if (existing.paidMinor > 0) {
      throw StateError(
        'CANNOT_VOID_PAID_INVOICE: invoice has recorded payments',
      );
    }
    final cleanReason = reason.trim();
    final nextNotes = cleanReason.isEmpty
        ? existing.notes
        : (existing.notes.isEmpty
              ? 'Voided: $cleanReason'
              : '${existing.notes}\nVoided: $cleanReason');
    final updated = SupplierInvoice(
      id: existing.id,
      orgId: existing.orgId,
      supplierId: existing.supplierId,
      poId: existing.poId,
      invoiceNo: existing.invoiceNo,
      status: SupplierInvoiceStatus.voided,
      subtotalMinor: existing.subtotalMinor,
      taxMinor: existing.taxMinor,
      totalMinor: existing.totalMinor,
      paidMinor: existing.paidMinor,
      matchVarianceMinor: existing.matchVarianceMinor,
      issuedAt: existing.issuedAt,
      dueAt: existing.dueAt,
      notes: nextNotes,
      createdAt: existing.createdAt,
      syncSeq: _nextSeq(),
    );
    _supplierInvoices[invoiceId] = updated;

    _recordDemoAudit(
      orgId: orgId,
      actorUserId: _members.values.firstOrNull?.userId,
      action: 'supplier_invoice_voided',
      entityType: 'supplier_invoice',
      entityId: invoiceId,
      summary: 'Voided supplier invoice ${existing.invoiceNo}',
    );
    return updated;
  }
}
