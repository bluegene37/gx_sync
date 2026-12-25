// Gene - Dec, 25, 2026: Milestone 5 Procurement screen (Suppliers + Purchase Orders + GRN receiving with lot/expiry + PO PDF)
import 'package:flutter/services.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/models/warehouse_ops.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/services/po_and_manifest_pdf_service.dart';
import 'package:genexync/core/services/workspace_admin_service.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:signals_flutter/signals_flutter.dart';

class ProcurementScreen extends StatefulWidget {
  const ProcurementScreen({super.key, required this.workspace});

  final ActiveWorkspace workspace;

  @override
  State<ProcurementScreen> createState() => _ProcurementScreenState();
}

class _ProcurementScreenState extends State<ProcurementScreen> {
  int _tab = 0; // 0 = Purchase Orders, 1 = Suppliers

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openAddSupplierDialog() async {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final contactCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final leadCtrl = TextEditingController(text: '3');

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Supplier'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const ValueKey('supplier-code-input'),
                  controller: codeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Supplier Code',
                    hintText: 'SUP-003',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const ValueKey('supplier-name-input'),
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Company Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: contactCtrl,
                  decoration: const InputDecoration(labelText: 'Contact Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: leadCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Lead Time (days)',
                  ),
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
            key: const ValueKey('supplier-save-btn'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Save Supplier'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await widget.workspace.runAdminAction(
          (admin) => admin.createSupplier(
            orgId: widget.workspace.org.id,
            code: codeCtrl.text,
            name: nameCtrl.text,
            contactName: contactCtrl.text,
            email: emailCtrl.text,
            leadTimeDays: int.tryParse(leadCtrl.text) ?? 3,
          ),
        );
        _showSnack('Supplier ${nameCtrl.text.trim()} added.');
      } catch (e) {
        _showSnack('Supplier failed: ${GxFormatters.friendlyError(e)}');
      }
    }
    codeCtrl.dispose();
    nameCtrl.dispose();
    contactCtrl.dispose();
    emailCtrl.dispose();
    leadCtrl.dispose();
  }

  Future<void> _openCreatePoDialog(
    List<Supplier> suppliers,
    List<StockNode> nodes,
    List<Product> products,
  ) async {
    if (suppliers.isEmpty || nodes.isEmpty || products.isEmpty) {
      _showSnack('Need at least one supplier, node, and product.');
      return;
    }
    var supplierId = suppliers.first.id;
    var targetNodeId = nodes.first.id;
    var productId = products.first.id;
    var qtyText = '48';
    var costText = (products.first.costMinor / 100).toStringAsFixed(2);
    var shippingText = '25.00';
    var notesText = '';

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('New Purchase Order'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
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
                      if (v != null) setDialogState(() => supplierId = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: targetNodeId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Deliver To Node',
                    ),
                    items: [
                      for (final n in nodes)
                        DropdownMenuItem(
                          value: n.id,
                          child: Text('${n.name} (${n.code})'),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => targetNodeId = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: productId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Product'),
                    items: [
                      for (final p in products)
                        DropdownMenuItem(
                          value: p.id,
                          child: Text('${p.name} (${p.sku})'),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        final p = products.firstWhere((e) => e.id == v);
                        setDialogState(() {
                          productId = v;
                          costText = (p.costMinor / 100).toStringAsFixed(2);
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          key: const ValueKey('po-qty-input'),
                          initialValue: qtyText,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Qty (base units)',
                          ),
                          onChanged: (v) => qtyText = v,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          key: ValueKey('po-cost-$productId'),
                          initialValue: costText,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Unit Cost',
                          ),
                          onChanged: (v) => costText = v,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    initialValue: shippingText,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Shipping / Landed Freight',
                    ),
                    onChanged: (v) => shippingText = v,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'PO Notes (optional)',
                    ),
                    onChanged: (v) => notesText = v,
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
              key: const ValueKey('po-create-submit'),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Create & Order PO'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final qty = int.tryParse(qtyText.trim()) ?? 0;
    final unitCost = GxFormatters.parseMinor(costText) ?? 0;
    final shipping = GxFormatters.parseMinor(shippingText) ?? 0;
    if (qty <= 0) {
      _showSnack('Quantity must be > 0.');
      return;
    }
    try {
      final po = await widget.workspace.runAdminAction(
        (admin) => admin.createPurchaseOrder(
          orgId: widget.workspace.org.id,
          supplierId: supplierId,
          targetNodeId: targetNodeId,
          shippingCostMinor: shipping,
          notes: notesText,
          lines: [
            PurchaseOrderLineInput(
              productId: productId,
              orderedBase: qty,
              unitCostMinor: unitCost,
            ),
          ],
        ),
      );
      _showSnack('Created ${po.poNo}.');
    } catch (e) {
      _showSnack('Create PO failed: ${GxFormatters.friendlyError(e)}');
    }
  }

  Future<void> _openGrnReceiveDialog(
    PurchaseOrder po,
    List<PurchaseOrderLine> lines,
    Map<String, Product> productById,
  ) async {
    final qtyText = <String, String>{
      for (final l in lines) l.productId: '${l.remainingBase}',
    };
    final lotText = <String, String>{for (final l in lines) l.productId: ''};
    final expiryDaysText = <String, String>{
      for (final l in lines) l.productId: '',
    };

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Receive GRN · ${po.poNo}'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480, maxHeight: 480),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final l in lines)
                  Builder(
                    builder: (context) {
                      final prod = productById[l.productId];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: NeumorphicSurface(
                          recessed: true,
                          borderRadius: AppTheme.controlRadius,
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${prod?.name ?? l.productId} (Remaining: ${l.remainingBase})',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                key: ValueKey('grn-qty-${l.productId}'),
                                initialValue: qtyText[l.productId],
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: InputDecoration(
                                  labelText:
                                      'Receive Qty (${prod?.baseUom ?? 'base'})',
                                ),
                                onChanged: (v) => qtyText[l.productId] = v,
                              ),
                              if (prod?.trackLots == true) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        key: ValueKey('grn-lot-${l.productId}'),
                                        decoration: const InputDecoration(
                                          labelText: 'Lot / Batch Code',
                                          hintText: 'LOT-2026-01',
                                        ),
                                        onChanged: (v) =>
                                            lotText[l.productId] = v,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      width: 110,
                                      child: TextFormField(
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                        ],
                                        decoration: const InputDecoration(
                                          labelText: 'Shelf Days',
                                          hintText: '90',
                                        ),
                                        onChanged: (v) =>
                                            expiryDaysText[l.productId] = v,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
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
            key: const ValueKey('grn-confirm-btn'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirm GRN Receipt'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final payloads = <PoReceiveLinePayload>[];
    final now = DateTime.now().toUtc();
    for (final l in lines) {
      final qty = int.tryParse(qtyText[l.productId]?.trim() ?? '') ?? 0;
      if (qty <= 0) continue;
      final lotCode = lotText[l.productId]?.trim();
      final days = int.tryParse(expiryDaysText[l.productId]?.trim() ?? '');
      payloads.add(
        PoReceiveLinePayload(
          productId: l.productId,
          receivedBase: qty,
          lotCode: (lotCode?.isNotEmpty ?? false) ? lotCode : null,
          expiresAt: (days != null && days > 0)
              ? now.add(Duration(days: days))
              : null,
        ),
      );
    }
    if (payloads.isEmpty) {
      _showSnack('Enter a positive receive quantity.');
      return;
    }
    try {
      await widget.workspace.inventoryRepository.receivePurchaseOrder(
        orgId: widget.workspace.org.id,
        poId: po.id,
        targetNodeId: po.targetNodeId,
        deviceId: widget.workspace.deviceId,
        lines: payloads,
      );
      _showSnack('Received goods against ${po.poNo}.');
    } on OfflineModeDisabledException catch (e) {
      _showSnack(e.message);
    } catch (e) {
      _showSnack('GRN failed: ${GxFormatters.friendlyError(e)}');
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
        final suppliers = ws.warehouseOpsStore.suppliers.value;
        final supplierById = {for (final s in suppliers) s.id: s};
        final pos = ws.warehouseOpsStore.purchaseOrders.value;
        final poLinesByPo = ws.warehouseOpsStore.poLinesByPoId.value;
        final nodes = ws.accessiblePhysicalNodes;
        final nodeById = {
          for (final n in ws.nodeTreeStore.physicalNodes.value) n.id: n,
        };
        final products = ws.catalogStore.products.value
            .where((p) => p.isActive)
            .toList();
        final productById = {for (final p in products) p.id: p};
        final currency = ws.settingsStore.currencySymbol.value;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NeumorphicSurface(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'Procurement & Suppliers',
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        Text(
                          'Manage suppliers, issue Purchase Orders, and receive GRN shipments with lot & landed-cost tracking.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SegmentedButton<int>(
                          showSelectedIcon: false,
                          segments: [
                            ButtonSegment(
                              value: 0,
                              label: Text('POs (${pos.length})'),
                            ),
                            ButtonSegment(
                              value: 1,
                              label: Text('Suppliers (${suppliers.length})'),
                            ),
                          ],
                          selected: {_tab},
                          onSelectionChanged: (sel) =>
                              setState(() => _tab = sel.first),
                        ),
                        if (ws.canManageInventory && _tab == 0)
                          FilledButton.icon(
                            key: const ValueKey('po-new-button'),
                            onPressed: () => _openCreatePoDialog(
                              ws.warehouseOpsStore.activeSuppliers.value,
                              nodes,
                              products,
                            ),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('New PO'),
                          ),
                        if (ws.canManageCatalog && _tab == 1)
                          FilledButton.icon(
                            key: const ValueKey('supplier-new-button'),
                            onPressed: _openAddSupplierDialog,
                            icon: const Icon(
                              Icons.add_business_outlined,
                              size: 18,
                            ),
                            label: const Text('Add Supplier'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_tab == 0)
                NeumorphicSurface(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (pos.isEmpty)
                        Text(
                          'No purchase orders yet.',
                          style: theme.textTheme.bodySmall,
                        )
                      else
                        for (final po in pos)
                          Builder(
                            builder: (context) {
                              final lines = poLinesByPo[po.id] ?? const [];
                              final merchTotal = lines.fold<int>(
                                0,
                                (s, l) => s + l.lineSubtotalMinor,
                              );
                              final landedTotal =
                                  merchTotal + po.totalLandedOverheadMinor;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: NeumorphicSurface(
                                  recessed: true,
                                  borderRadius: AppTheme.controlRadius,
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        alignment: WrapAlignment.spaceBetween,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${po.poNo} · ${supplierById[po.supplierId]?.name ?? po.supplierId}',
                                                style:
                                                    theme.textTheme.titleSmall,
                                              ),
                                              Text(
                                                'To: ${nodeById[po.targetNodeId]?.name ?? po.targetNodeId} · Landed Total: ${GxFormatters.formatMinor(landedTotal, symbol: currency)}',
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color: scheme
                                                          .onSurfaceVariant,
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
                                                label: po.status.label,
                                                color:
                                                    po.status ==
                                                        PurchaseOrderStatus
                                                            .received
                                                    ? statusColors.synced
                                                    : (po.status ==
                                                              PurchaseOrderStatus
                                                                  .cancelled
                                                          ? statusColors
                                                                .critical
                                                          : statusColors
                                                                .warning),
                                              ),
                                              OutlinedButton.icon(
                                                onPressed: () async {
                                                  final pdf =
                                                      await PoAndManifestPdfService.buildPurchaseOrderPdf(
                                                        po: po,
                                                        lines: lines,
                                                        supplier:
                                                            supplierById[po
                                                                .supplierId],
                                                        targetNode:
                                                            nodeById[po
                                                                .targetNodeId],
                                                        orgName: ws.org.name,
                                                        currencySymbol:
                                                            currency,
                                                        productById:
                                                            productById,
                                                      );
                                                  await Printing.layoutPdf(
                                                    onLayout: (_) async => pdf,
                                                  );
                                                },
                                                icon: const Icon(
                                                  Icons.picture_as_pdf_outlined,
                                                  size: 16,
                                                ),
                                                label: const Text('PDF'),
                                              ),
                                              if (po.canReceive &&
                                                  ws.canManageInventory)
                                                FilledButton(
                                                  key: ValueKey(
                                                    'po-receive-${po.id}',
                                                  ),
                                                  onPressed: () =>
                                                      _openGrnReceiveDialog(
                                                        po,
                                                        lines,
                                                        productById,
                                                      ),
                                                  child: const Text(
                                                    'Receive GRN',
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      if (lines.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        for (final l in lines)
                                          Text(
                                            '· ${productById[l.productId]?.name ?? l.productId}: ${l.receivedBase}/${l.orderedBase} received @ ${GxFormatters.formatMinor(l.unitCostMinor, symbol: currency)}',
                                            style: theme.textTheme.bodySmall,
                                          ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                    ],
                  ),
                )
              else
                NeumorphicSurface(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (suppliers.isEmpty)
                        Text(
                          'No suppliers configured yet.',
                          style: theme.textTheme.bodySmall,
                        )
                      else
                        for (final sup in suppliers)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: NeumorphicSurface(
                              recessed: true,
                              borderRadius: AppTheme.controlRadius,
                              padding: const EdgeInsets.all(12),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 10,
                                runSpacing: 6,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${sup.name} (${sup.code})',
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      Text(
                                        'Lead time: ${sup.leadTimeDays}d${sup.contactName.isNotEmpty ? ' · ${sup.contactName}' : ''}${sup.email.isNotEmpty ? ' · ${sup.email}' : ''}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                  GenexyncStatusBadge(
                                    label: sup.isActive ? 'Active' : 'Inactive',
                                    color: sup.isActive
                                        ? statusColors.synced
                                        : statusColors.critical,
                                  ),
                                ],
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
