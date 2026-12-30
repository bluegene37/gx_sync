// Gene - Dec, 30, 2026: Milestone 11 Accounts Payable 3-way match invoices, payments, and AP aging tab
import 'package:flutter/services.dart';
import 'package:genexync/core/models/ap_audit_models.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/warehouse_ops.dart';
import 'package:genexync/core/services/report_export_service.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/kpi_card.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:signals_flutter/signals_flutter.dart';

class ApInvoicesTab extends StatefulWidget {
  // Gene - Dec, 30, 2026: support highlighting and scrolling to a deep-linked invoiceId
  const ApInvoicesTab({
    super.key,
    required this.workspace,
    this.highlightedInvoiceId,
  });

  final ActiveWorkspace workspace;
  final String? highlightedInvoiceId;

  @override
  State<ApInvoicesTab> createState() => _ApInvoicesTabState();
}

class _ApInvoicesTabState extends State<ApInvoicesTab> {
  final GlobalKey _highlightedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _scrollToHighlighted();
  }

  @override
  void didUpdateWidget(covariant ApInvoicesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.highlightedInvoiceId != widget.highlightedInvoiceId) {
      _scrollToHighlighted();
    }
  }

  void _scrollToHighlighted() {
    if (widget.highlightedInvoiceId == null ||
        widget.highlightedInvoiceId!.isEmpty) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _highlightedKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 220),
        );
      }
    });
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _copyAgingCsv(
    List<SupplierInvoice> invoices,
    Map<String, Supplier> supplierById,
    String symbol,
  ) async {
    final csv = ReportExportService.exportApAgingCsv(
      invoices,
      supplierById,
      currencySymbol: symbol,
    );
    await Clipboard.setData(ClipboardData(text: csv));
    _showSnack('AP Aging CSV copied to clipboard.');
  }

  Future<void> _exportAgingPdf(
    ApAgingSummary aging,
    List<SupplierInvoice> invoices,
    Map<String, Supplier> supplierById,
    String symbol,
  ) async {
    final bytes = await ReportExportService.buildApAgingPdf(
      orgName: widget.workspace.org.name,
      currencySymbol: symbol,
      aging: aging,
      invoices: invoices,
      supplierById: supplierById,
    );
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  Future<void> _openNewInvoiceDialog(
    List<Supplier> suppliers,
    List<PurchaseOrder> pos,
    Map<String, List<PurchaseOrderLine>> poLinesByPo,
    List<Product> products,
  ) async {
    if (suppliers.isEmpty || products.isEmpty) {
      _showSnack('Need at least one supplier and product.');
      return;
    }

    var supplierId = suppliers.first.id;
    String? poId;
    var invoiceNo =
        'BILL-${DateTime.now().toUtc().millisecondsSinceEpoch.toString().substring(7)}';
    var dueDaysText = '30';
    var taxText = '0.00';
    var notesText = '';
    var autoDispute = true;

    final draftLines = <({String productId, String qtyText, String costText})>[
      (
        productId: products.first.id,
        qtyText: '10',
        costText: (products.first.costMinor / 100).toStringAsFixed(2),
      ),
    ];

    void prefillFromPo(String? selectedPoId) {
      poId = selectedPoId;
      if (selectedPoId == null) return;
      final poLines = poLinesByPo[selectedPoId] ?? const <PurchaseOrderLine>[];
      if (poLines.isEmpty) return;
      draftLines
        ..clear()
        ..addAll([
          for (final l in poLines)
            (
              productId: l.productId,
              qtyText: '${l.receivedBase > 0 ? l.receivedBase : l.orderedBase}',
              costText: (l.unitCostMinor / 100).toStringAsFixed(2),
            ),
        ]);
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final supplierPos = pos
              .where((p) => p.supplierId == supplierId)
              .toList();
          return AlertDialog(
            title: const Text('New Vendor Bill (3-Way Match)'),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520, maxHeight: 540),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: supplierId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Supplier'),
                      items: [
                        for (final s in suppliers)
                          DropdownMenuItem(
                            value: s.id,
                            child: Text('${s.name} (${s.code})'),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setDialogState(() {
                            supplierId = v;
                            poId = null;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String?>(
                      initialValue: poId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Match Purchase Order (optional)',
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Direct Bill (No PO)'),
                        ),
                        for (final p in supplierPos)
                          DropdownMenuItem<String?>(
                            value: p.id,
                            child: Text('${p.poNo} (${p.status.label})'),
                          ),
                      ],
                      onChanged: (v) => setDialogState(() => prefillFromPo(v)),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            key: const ValueKey('ap-invoice-no-input'),
                            initialValue: invoiceNo,
                            decoration: const InputDecoration(
                              labelText: 'Vendor Invoice No',
                            ),
                            onChanged: (v) => invoiceNo = v,
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 110,
                          child: TextFormField(
                            initialValue: dueDaysText,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Net Terms (d)',
                            ),
                            onChanged: (v) => dueDaysText = v,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (var i = 0; i < draftLines.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: NeumorphicSurface(
                          recessed: true,
                          borderRadius: AppTheme.controlRadius,
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            children: [
                              DropdownButtonFormField<String>(
                                initialValue: draftLines[i].productId,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Product',
                                ),
                                items: [
                                  for (final p in products)
                                    DropdownMenuItem(
                                      value: p.id,
                                      child: Text('${p.name} (${p.sku})'),
                                    ),
                                ],
                                onChanged: (v) {
                                  if (v != null) {
                                    final prod = products.firstWhere(
                                      (p) => p.id == v,
                                    );
                                    setDialogState(() {
                                      draftLines[i] = (
                                        productId: v,
                                        qtyText: draftLines[i].qtyText,
                                        costText: (prod.costMinor / 100)
                                            .toStringAsFixed(2),
                                      );
                                    });
                                  }
                                },
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      key: ValueKey('ap-line-qty-$i'),
                                      initialValue: draftLines[i].qtyText,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                      decoration: const InputDecoration(
                                        labelText: 'Billed Qty (base)',
                                      ),
                                      onChanged: (v) {
                                        draftLines[i] = (
                                          productId: draftLines[i].productId,
                                          qtyText: v,
                                          costText: draftLines[i].costText,
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextFormField(
                                      key: ValueKey(
                                        'ap-line-cost-$i-${draftLines[i].productId}',
                                      ),
                                      initialValue: draftLines[i].costText,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      decoration: const InputDecoration(
                                        labelText: 'Unit Cost',
                                      ),
                                      onChanged: (v) {
                                        draftLines[i] = (
                                          productId: draftLines[i].productId,
                                          qtyText: draftLines[i].qtyText,
                                          costText: v,
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            initialValue: taxText,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Tax Amount',
                            ),
                            onChanged: (v) => taxText = v,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            decoration: const InputDecoration(
                              labelText: 'Notes (optional)',
                            ),
                            onChanged: (v) => notesText = v,
                          ),
                        ),
                      ],
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Auto-dispute on 3-way PO variance'),
                      value: autoDispute,
                      onChanged: (v) => setDialogState(() => autoDispute = v),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                key: const ValueKey('ap-invoice-submit-btn'),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Save Vendor Bill'),
              ),
            ],
          );
        },
      ),
    );

    if (ok != true) return;

    final lineInputs = <SupplierInvoiceLineInput>[];
    for (final l in draftLines) {
      final qty = int.tryParse(l.qtyText.trim()) ?? 0;
      final cost = GxFormatters.parseMinor(l.costText) ?? 0;
      if (qty <= 0) {
        _showSnack('Billed quantity must be > 0.');
        return;
      }
      lineInputs.add(
        SupplierInvoiceLineInput(
          productId: l.productId,
          billedQtyBase: qty,
          unitCostMinor: cost,
        ),
      );
    }

    final taxMinor = GxFormatters.parseMinor(taxText) ?? 0;
    final dueDays = int.tryParse(dueDaysText.trim()) ?? 30;
    final now = DateTime.now().toUtc();

    try {
      final inv = await widget.workspace.runAdminAction(
        (admin) => admin.createSupplierInvoice(
          orgId: widget.workspace.org.id,
          supplierId: supplierId,
          poId: poId,
          invoiceNo: invoiceNo,
          taxMinor: taxMinor,
          issuedAt: now,
          dueAt: now.add(Duration(days: dueDays)),
          notes: notesText,
          autoDisputeOnVariance: autoDispute,
          lines: lineInputs,
        ),
      );
      _showSnack('Created ${inv.invoiceNo} (${inv.status.label}).');
    } catch (e) {
      _showSnack('Create bill failed: ${GxFormatters.friendlyError(e)}');
    }
  }

  Future<void> _openPaymentDialog(SupplierInvoice inv, String symbol) async {
    var amountText = (inv.balanceDueMinor / 100).toStringAsFixed(2);
    var method = 'bank_transfer';
    var refText = '';

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Record Payment · ${inv.invoiceNo}'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Remaining Balance: ${GxFormatters.formatMinor(inv.balanceDueMinor, symbol: symbol)}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  key: const ValueKey('ap-payment-amount-input'),
                  initialValue: amountText,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Payment Amount',
                  ),
                  onChanged: (v) => amountText = v,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: method,
                  decoration: const InputDecoration(
                    labelText: 'Payment Method',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'bank_transfer',
                      child: Text('Bank Transfer / ACH'),
                    ),
                    DropdownMenuItem(value: 'check', child: Text('Check')),
                    DropdownMenuItem(value: 'card', child: Text('Card')),
                    DropdownMenuItem(value: 'cash', child: Text('Cash')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => method = v);
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Reference No (optional)',
                  ),
                  onChanged: (v) => refText = v,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const ValueKey('ap-payment-submit-btn'),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Record Payment'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;

    final amountMinor = GxFormatters.parseMinor(amountText) ?? 0;
    if (amountMinor <= 0) {
      _showSnack('Payment amount must be > 0.');
      return;
    }

    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.recordSupplierPayment(
          orgId: widget.workspace.org.id,
          invoiceId: inv.id,
          amountMinor: amountMinor,
          paymentMethod: method,
          referenceNo: refText,
        ),
      );
      _showSnack('Payment recorded on ${inv.invoiceNo}.');
    } catch (e) {
      _showSnack('Payment failed: ${GxFormatters.friendlyError(e)}');
    }
  }

  Future<void> _voidInvoice(SupplierInvoice inv) async {
    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.voidSupplierInvoice(
          orgId: widget.workspace.org.id,
          invoiceId: inv.id,
          reason: 'Voided from Accounts Payable',
        ),
      );
      _showSnack('Voided ${inv.invoiceNo}.');
    } catch (e) {
      _showSnack('Void failed: ${GxFormatters.friendlyError(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColors = GenexyncStatusColors.of(context);
    final ws = widget.workspace;

    return SignalBuilder(
      builder: (context) {
        final invoices = ws.apAuditStore.invoices.value;
        final aging = ws.apAuditStore.agingSummary.value;
        final suppliers = ws.warehouseOpsStore.suppliers.value;
        final supplierById = {for (final s in suppliers) s.id: s};
        final pos = ws.warehouseOpsStore.purchaseOrders.value;
        final poLinesByPo = ws.warehouseOpsStore.poLinesByPoId.value;
        final products = ws.catalogStore.products.value
            .where((p) => p.isActive)
            .toList();
        final sym = ws.settingsStore.currencySymbol.value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // AP Aging KPI Strip
            LayoutBuilder(
              key: const ValueKey('ap-aging-strip'),
              builder: (context, constraints) {
                final cards = [
                  KpiCard(
                    label: 'Current AP',
                    value: GxFormatters.formatMinor(
                      aging.currentMinor,
                      symbol: sym,
                    ),
                    subtitle: '${aging.openCount} open bills',
                    icon: Icons.receipt_long_outlined,
                    accentColor: scheme.primary,
                  ),
                  KpiCard(
                    label: '1-30d Overdue',
                    value: GxFormatters.formatMinor(
                      aging.days1To30Minor,
                      symbol: sym,
                    ),
                    subtitle: 'Due <= 30 days',
                    icon: Icons.schedule_rounded,
                    accentColor: aging.days1To30Minor > 0
                        ? statusColors.warning
                        : statusColors.synced,
                  ),
                  KpiCard(
                    label: '31-60d Overdue',
                    value: GxFormatters.formatMinor(
                      aging.days31To60Minor,
                      symbol: sym,
                    ),
                    subtitle: 'Due 31-60 days',
                    icon: Icons.warning_amber_rounded,
                    accentColor: aging.days31To60Minor > 0
                        ? statusColors.warning
                        : statusColors.synced,
                  ),
                  KpiCard(
                    label: '60d+ Overdue',
                    value: GxFormatters.formatMinor(
                      aging.days60PlusMinor,
                      symbol: sym,
                    ),
                    subtitle: '${aging.disputedCount} disputed',
                    icon: Icons.error_outline_rounded,
                    accentColor: aging.days60PlusMinor > 0
                        ? statusColors.critical
                        : statusColors.synced,
                  ),
                ];
                if (constraints.maxWidth >= 820) {
                  return Row(
                    children: [
                      for (var i = 0; i < cards.length; i++) ...[
                        Expanded(child: cards[i]),
                        if (i != cards.length - 1) const SizedBox(width: 12),
                      ],
                    ],
                  );
                }
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final c in cards)
                      SizedBox(
                        width: constraints.maxWidth >= 520
                            ? (constraints.maxWidth - 12) / 2
                            : constraints.maxWidth,
                        child: c,
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            NeumorphicSurface(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Vendor Invoices (${invoices.length})',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            key: const ValueKey('ap-aging-copy-csv-btn'),
                            onPressed: () =>
                                _copyAgingCsv(invoices, supplierById, sym),
                            icon: const Icon(
                              Icons.table_chart_outlined,
                              size: 16,
                            ),
                            label: const Text('AP Aging CSV'),
                          ),
                          OutlinedButton.icon(
                            key: const ValueKey('ap-aging-export-pdf-btn'),
                            onPressed: () => _exportAgingPdf(
                              aging,
                              invoices,
                              supplierById,
                              sym,
                            ),
                            icon: const Icon(
                              Icons.picture_as_pdf_outlined,
                              size: 16,
                            ),
                            label: const Text('AP Aging PDF'),
                          ),
                          if (ws.canManageInventory)
                            FilledButton.icon(
                              key: const ValueKey('ap-new-invoice-btn'),
                              onPressed: () => _openNewInvoiceDialog(
                                suppliers,
                                pos,
                                poLinesByPo,
                                products,
                              ),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('New Vendor Bill'),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (invoices.isEmpty)
                    Text(
                      'No supplier invoices recorded yet.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    for (final inv in invoices)
                      Builder(
                        builder: (context) {
                          final isHighlighted =
                              widget.highlightedInvoiceId == inv.id;
                          return Padding(
                            key: isHighlighted ? _highlightedKey : null,
                            padding: const EdgeInsets.only(bottom: 10),
                            child: NeumorphicSurface(
                              key: ValueKey('ap-invoice-card-${inv.id}'),
                              recessed: true,
                              borderRadius: AppTheme.controlRadius,
                              borderColor: isHighlighted
                                  ? scheme.primary
                                  : null,
                              padding: const EdgeInsets.all(12),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 10,
                                runSpacing: 8,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${inv.invoiceNo} · ${supplierById[inv.supplierId]?.name ?? inv.supplierId}',
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      Text(
                                        'Total: ${GxFormatters.formatMinor(inv.totalMinor, symbol: sym)} · Paid: ${GxFormatters.formatMinor(inv.paidMinor, symbol: sym)} · Balance: ${GxFormatters.formatMinor(inv.balanceDueMinor, symbol: sym)}'
                                        '${inv.dueAt != null ? ' · Due ${inv.dueAt!.toLocal().toIso8601String().substring(0, 10)}' : ''}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      GenexyncStatusBadge(
                                        label: inv.status.label,
                                        color:
                                            inv.status ==
                                                SupplierInvoiceStatus.paid
                                            ? statusColors.synced
                                            : (inv.status ==
                                                          SupplierInvoiceStatus
                                                              .disputed ||
                                                      inv.status ==
                                                          SupplierInvoiceStatus
                                                              .voided
                                                  ? statusColors.critical
                                                  : statusColors.warning),
                                      ),
                                      if (inv.isThreeWayMatched)
                                        GenexyncStatusBadge(
                                          label: '3-Way Matched',
                                          color: statusColors.synced,
                                        )
                                      else if (inv.hasVariance)
                                        GenexyncStatusBadge(
                                          label:
                                              'Disputed: Variance ${GxFormatters.formatMinor(inv.matchVarianceMinor, symbol: sym)}',
                                          color: statusColors.critical,
                                        ),
                                      if (inv.isPayable &&
                                          ws.canManageInventory)
                                        FilledButton(
                                          key: ValueKey('ap-pay-${inv.id}'),
                                          onPressed: () =>
                                              _openPaymentDialog(inv, sym),
                                          child: const Text('Record Payment'),
                                        ),
                                      if (inv.canVoid && ws.canManageCatalog)
                                        OutlinedButton(
                                          key: ValueKey('ap-void-${inv.id}'),
                                          onPressed: () => _voidInvoice(inv),
                                          child: const Text('Void'),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
