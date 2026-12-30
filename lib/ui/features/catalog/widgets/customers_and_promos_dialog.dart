// Gene - Dec, 30, 2026: Milestone 8 Customers, Store Credit & Loyalty Ledgers, Tier Pricing, and Promotions management dialog
import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:genexync/core/models/crm_models.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

class CustomersAndPromosDialog extends StatefulWidget {
  const CustomersAndPromosDialog({super.key, required this.workspace});

  final ActiveWorkspace workspace;

  static Future<void> show(BuildContext context, ActiveWorkspace workspace) {
    return showDialog<void>(
      context: context,
      builder: (_) => CustomersAndPromosDialog(workspace: workspace),
    );
  }

  @override
  State<CustomersAndPromosDialog> createState() =>
      _CustomersAndPromosDialogState();
}

class _CustomersAndPromosDialogState extends State<CustomersAndPromosDialog> {
  int _tab = 0; // 0 = Customers, 1 = Tier Prices, 2 = Promotions
  String? _selectedCustomerId;

  // Tier price form state
  String? _tierProductId;
  String? _tierUomId;
  CustomerTier _tierLevel = CustomerTier.vip;
  final _tierPriceCtrl = TextEditingController();
  bool _savingTier = false;

  @override
  void dispose() {
    _tierPriceCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openCustomerEditor({Customer? existing}) async {
    var code = existing?.code ?? '';
    var name = existing?.name ?? '';
    var email = existing?.email ?? '';
    var phone = existing?.phone ?? '';
    var notes = existing?.notes ?? '';
    var tier = existing?.tier ?? CustomerTier.retail;
    var creditLimitText = existing != null
        ? (existing.creditLimitMinor / 100).toStringAsFixed(2)
        : '0.00';
    var isActive = existing?.isActive ?? true;
    String? errorText;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Customer' : 'Edit Customer'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: const ValueKey('crm-cust-code'),
                    initialValue: code,
                    enabled: existing == null,
                    onChanged: (v) {
                      code = v;
                      if (errorText != null) {
                        setDialogState(() => errorText = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Customer Code',
                      hintText: 'e.g. CUST-101',
                      errorText: errorText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    key: const ValueKey('crm-cust-name'),
                    initialValue: name,
                    onChanged: (v) {
                      name = v;
                      if (errorText != null) {
                        setDialogState(() => errorText = null);
                      }
                    },
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      hintText: 'e.g. Alice Johnson',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    initialValue: email,
                    onChanged: (v) => email = v,
                    decoration: const InputDecoration(
                      labelText: 'Email (optional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    initialValue: phone,
                    onChanged: (v) => phone = v,
                    decoration: const InputDecoration(
                      labelText: 'Phone (optional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Pricing Tier',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final t in CustomerTier.values)
                        ChoiceChip(
                          label: Text(t.label),
                          selected: tier == t,
                          onSelected: (_) => setDialogState(() => tier = t),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    initialValue: creditLimitText,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (v) => creditLimitText = v,
                    decoration: InputDecoration(
                      labelText:
                          'Credit Limit (${widget.workspace.settingsStore.currencySymbol.value})',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    initialValue: notes,
                    onChanged: (v) => notes = v,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                    ),
                  ),
                  if (existing != null) ...[
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Active'),
                      value: isActive,
                      onChanged: (v) => setDialogState(() => isActive = v),
                    ),
                  ],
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
              key: const ValueKey('crm-save-customer'),
              onPressed: () {
                if (code.trim().isEmpty || name.trim().isEmpty) {
                  setDialogState(
                    () => errorText = 'Code and Name are required.',
                  );
                  return;
                }
                final limit = GxFormatters.parseMinor(creditLimitText);
                if (limit == null || limit < 0) {
                  setDialogState(
                    () => errorText = 'Enter a valid credit limit >= 0.',
                  );
                  return;
                }
                Navigator.of(context).pop(true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved != true) return;
    final limitMinor = GxFormatters.parseMinor(creditLimitText) ?? 0;
    try {
      final created = await widget.workspace.runAdminAction(
        (admin) => admin.upsertCustomer(
          orgId: widget.workspace.org.id,
          id: existing?.id,
          code: code,
          name: name,
          email: email,
          phone: phone,
          tier: tier,
          creditLimitMinor: limitMinor,
          notes: notes,
          isActive: isActive,
        ),
      );
      if (mounted) {
        setState(() => _selectedCustomerId = created.id);
        _showSnack('Saved customer ${created.name}.');
      }
    } catch (e) {
      _showSnack('Customer save failed: ${GxFormatters.friendlyError(e)}');
    }
  }

  Future<void> _openCreditAdjustDialog(Customer customer) async {
    var amountText = '';
    var noteText = '';
    var isTopup = true;
    String? errorText;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Store Credit: ${customer.name}'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Top Up (+)'),
                      selected: isTopup,
                      onSelected: (_) => setDialogState(() => isTopup = true),
                    ),
                    ChoiceChip(
                      label: const Text('Deduct (-)'),
                      selected: !isTopup,
                      onSelected: (_) => setDialogState(() => isTopup = false),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  key: const ValueKey('crm-adjust-amount'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (v) {
                    amountText = v;
                    if (errorText != null) {
                      setDialogState(() => errorText = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText:
                        'Amount (${widget.workspace.settingsStore.currencySymbol.value})',
                    errorText: errorText,
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  onChanged: (v) => noteText = v,
                  decoration: const InputDecoration(
                    labelText: 'Reason / Note (optional)',
                  ),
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
              key: const ValueKey('crm-adjust-submit'),
              onPressed: () {
                final minor = GxFormatters.parseMinor(amountText);
                if (minor == null || minor <= 0) {
                  setDialogState(
                    () => errorText = 'Enter a valid amount greater than 0.',
                  );
                  return;
                }
                Navigator.of(context).pop(true);
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    final minor = GxFormatters.parseMinor(amountText) ?? 0;
    if (minor <= 0) return;
    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.adjustCustomerStoreCredit(
          orgId: widget.workspace.org.id,
          customerId: customer.id,
          deltaMinor: isTopup ? minor : -minor,
          note: noteText,
        ),
      );
      _showSnack('Updated store credit for ${customer.name}.');
    } catch (e) {
      _showSnack(
        'Store credit update failed: ${GxFormatters.friendlyError(e)}',
      );
    }
  }

  Future<void> _openLoyaltyAdjustDialog(Customer customer) async {
    var pointsText = '';
    var noteText = '';
    var isAdd = true;
    String? errorText;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Loyalty Points: ${customer.name}'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Add (+)'),
                      selected: isAdd,
                      onSelected: (_) => setDialogState(() => isAdd = true),
                    ),
                    ChoiceChip(
                      label: const Text('Deduct (-)'),
                      selected: !isAdd,
                      onSelected: (_) => setDialogState(() => isAdd = false),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (v) {
                    pointsText = v;
                    if (errorText != null) {
                      setDialogState(() => errorText = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Points',
                    errorText: errorText,
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  onChanged: (v) => noteText = v,
                  decoration: const InputDecoration(
                    labelText: 'Reason / Note (optional)',
                  ),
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
              onPressed: () {
                final pts = int.tryParse(pointsText.trim()) ?? 0;
                if (pts <= 0) {
                  setDialogState(() => errorText = 'Enter points > 0.');
                  return;
                }
                Navigator.of(context).pop(true);
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    final pts = int.tryParse(pointsText.trim()) ?? 0;
    if (pts <= 0) return;
    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.adjustCustomerLoyalty(
          orgId: widget.workspace.org.id,
          customerId: customer.id,
          deltaPoints: isAdd ? pts : -pts,
          note: noteText,
        ),
      );
      _showSnack('Updated loyalty points for ${customer.name}.');
    } catch (e) {
      _showSnack('Loyalty update failed: ${GxFormatters.friendlyError(e)}');
    }
  }

  Future<void> _saveTierPrice(String prodId, String uomId) async {
    final priceMinor = GxFormatters.parseMinor(_tierPriceCtrl.text);
    if (priceMinor == null || priceMinor < 0) {
      _showSnack('Enter a valid non-negative tier price.');
      return;
    }
    setState(() => _savingTier = true);
    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.upsertProductTierPrice(
          orgId: widget.workspace.org.id,
          productId: prodId,
          productUomId: uomId,
          tier: _tierLevel,
          priceMinor: priceMinor,
        ),
      );
      _tierPriceCtrl.clear();
      _showSnack('Saved ${_tierLevel.label} tier price.');
    } catch (e) {
      _showSnack('Save tier price failed: ${GxFormatters.friendlyError(e)}');
    } finally {
      if (mounted) setState(() => _savingTier = false);
    }
  }

  Future<void> _openPromoEditor({Promotion? existing}) async {
    var code = existing?.code ?? '';
    var name = existing?.name ?? '';
    var type = existing?.promoType ?? PromotionType.percentBps;
    var valueText = existing != null
        ? (existing.promoType == PromotionType.percentBps
              ? (existing.valueInt / 100).toStringAsFixed(
                  existing.valueInt % 100 == 0 ? 0 : 2,
                )
              : (existing.valueInt / 100).toStringAsFixed(2))
        : '';
    var minSubText = existing != null
        ? (existing.minSubtotalMinor / 100).toStringAsFixed(2)
        : '0.00';
    var categoryId = existing?.categoryId;
    var autoApply = existing?.autoApply ?? false;
    var isActive = existing?.isActive ?? true;
    String? errorText;

    final categories = widget.workspace.catalogStore.categories.value;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Promotion' : 'Edit Promotion'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: const ValueKey('crm-promo-code'),
                    initialValue: code,
                    enabled: existing == null,
                    onChanged: (v) {
                      code = v;
                      if (errorText != null) {
                        setDialogState(() => errorText = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Promo Code',
                      hintText: 'e.g. SAVE10',
                      errorText: errorText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    key: const ValueKey('crm-promo-name'),
                    initialValue: name,
                    onChanged: (v) {
                      name = v;
                      if (errorText != null) {
                        setDialogState(() => errorText = null);
                      }
                    },
                    decoration: const InputDecoration(
                      labelText: 'Promotion Name',
                      hintText: 'e.g. 10% Weekend Sale',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Percent (%)'),
                        selected: type == PromotionType.percentBps,
                        onSelected: (_) => setDialogState(
                          () => type = PromotionType.percentBps,
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Fixed Amount'),
                        selected: type == PromotionType.fixedMinor,
                        onSelected: (_) => setDialogState(
                          () => type = PromotionType.fixedMinor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    key: const ValueKey('crm-promo-value'),
                    initialValue: valueText,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (v) {
                      valueText = v;
                      if (errorText != null) {
                        setDialogState(() => errorText = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: type == PromotionType.percentBps
                          ? 'Percent Off (e.g. 10 for 10%)'
                          : 'Discount Amount (${widget.workspace.settingsStore.currencySymbol.value})',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    initialValue: minSubText,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (v) => minSubText = v,
                    decoration: InputDecoration(
                      labelText:
                          'Min Subtotal (${widget.workspace.settingsStore.currencySymbol.value})',
                    ),
                  ),
                  if (categories.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String?>(
                      initialValue: categoryId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Category Scope (optional)',
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All Categories'),
                        ),
                        for (final cat in categories)
                          DropdownMenuItem<String?>(
                            value: cat.id,
                            child: Text(cat.name),
                          ),
                      ],
                      onChanged: (v) => setDialogState(() => categoryId = v),
                    ),
                  ],
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Auto-apply when eligible'),
                    value: autoApply,
                    onChanged: (v) => setDialogState(() => autoApply = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Active'),
                    value: isActive,
                    onChanged: (v) => setDialogState(() => isActive = v),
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
              key: const ValueKey('crm-save-promo'),
              onPressed: () {
                if (code.trim().isEmpty || name.trim().isEmpty) {
                  setDialogState(
                    () => errorText = 'Code and Name are required.',
                  );
                  return;
                }
                final parsedVal = type == PromotionType.percentBps
                    ? ((double.tryParse(valueText.trim()) ?? 0) * 100).round()
                    : (GxFormatters.parseMinor(valueText) ?? 0);
                if (parsedVal <= 0 ||
                    (type == PromotionType.percentBps && parsedVal > 10000)) {
                  setDialogState(
                    () => errorText = 'Enter a valid promo value.',
                  );
                  return;
                }
                Navigator.of(context).pop(true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved != true) return;
    final valueInt = type == PromotionType.percentBps
        ? ((double.tryParse(valueText.trim()) ?? 0) * 100).round()
        : (GxFormatters.parseMinor(valueText) ?? 0);
    final minSubMinor = GxFormatters.parseMinor(minSubText) ?? 0;

    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.upsertPromotion(
          orgId: widget.workspace.org.id,
          id: existing?.id,
          code: code,
          name: name,
          promoType: type,
          valueInt: valueInt,
          minSubtotalMinor: minSubMinor,
          categoryId: categoryId,
          autoApply: autoApply,
          isActive: isActive,
        ),
      );
      _showSnack('Saved promotion ${code.trim().toUpperCase()}.');
    } catch (e) {
      _showSnack('Promotion save failed: ${GxFormatters.friendlyError(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ws = widget.workspace;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColors = GenexyncStatusColors.of(context);

    return AlertDialog(
      title: const Text('Customers & Promotions'),
      content: SizedBox(
        width: 780,
        height: 540,
        child: SignalBuilder(
          builder: (context) {
            final sym = ws.settingsStore.currencySymbol.value;
            final customers = ws.crmStore.allCustomers.value;
            final tierPrices = ws.crmStore.tierPrices.value;
            final promos = ws.crmStore.allPromotions.value;
            final products = ws.catalogStore.products.value;
            final uomsByProduct = ws.catalogStore.uomsByProductId.value;
            final productById = {for (final p in products) p.id: p};
            final uomById = {
              for (final u in ws.catalogStore.allUoms.value) u.id: u,
            };

            final selectedCustomer = _selectedCustomerId == null
                ? customers.firstOrNull
                : customers.firstWhereOrNull(
                    (c) => c.id == _selectedCustomerId,
                  );

            final activeProdId =
                (_tierProductId != null &&
                    productById.containsKey(_tierProductId))
                ? _tierProductId
                : products.firstOrNull?.id;
            final prodUoms = activeProdId == null
                ? const <ProductUom>[]
                : (uomsByProduct[activeProdId] ?? const <ProductUom>[]);
            final activeUomId =
                (_tierUomId != null && prodUoms.any((u) => u.id == _tierUomId))
                ? _tierUomId
                : prodUoms.firstOrNull?.id;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Customers')),
                    ButtonSegment(value: 1, label: Text('Tier Prices')),
                    ButtonSegment(value: 2, label: Text('Promotions')),
                  ],
                  selected: {_tab},
                  onSelectionChanged: (sel) => setState(() => _tab = sel.first),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    child: switch (_tab) {
                      0 => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Customers (${customers.length})',
                                style: theme.textTheme.titleSmall,
                              ),
                              if (ws.canManageInventory)
                                FilledButton.icon(
                                  key: const ValueKey('crm-add-customer-btn'),
                                  onPressed: () => _openCustomerEditor(),
                                  icon: const Icon(
                                    Icons.person_add_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Add Customer'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (customers.isEmpty)
                            Text(
                              'No customers added yet.',
                              style: theme.textTheme.bodySmall,
                            )
                          else
                            for (final c in customers)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: NeumorphicSurface(
                                  recessed: true,
                                  borderRadius: AppTheme.controlRadius,
                                  padding: const EdgeInsets.all(10),
                                  child: Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      InkWell(
                                        onTap: () => setState(
                                          () => _selectedCustomerId = c.id,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Wrap(
                                              spacing: 6,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                Text(
                                                  c.name,
                                                  style: theme
                                                      .textTheme
                                                      .titleSmall,
                                                ),
                                                GenexyncStatusBadge(
                                                  label: c.tier.label,
                                                  color:
                                                      c.tier == CustomerTier.vip
                                                      ? statusColors.warning
                                                      : scheme.primary,
                                                ),
                                              ],
                                            ),
                                            Text(
                                              '${c.code} · Credit ${GxFormatters.formatMinor(c.storeCreditMinor, symbol: sym)} (Limit ${GxFormatters.formatMinor(c.creditLimitMinor, symbol: sym)}) · ${c.loyaltyPoints} pts',
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                    color:
                                                        scheme.onSurfaceVariant,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (ws.canManageInventory)
                                        Wrap(
                                          spacing: 6,
                                          children: [
                                            OutlinedButton(
                                              key: const ValueKey(
                                                'crm-topup-btn',
                                              ),
                                              onPressed: () =>
                                                  _openCreditAdjustDialog(c),
                                              child: const Text('Credit +/-'),
                                            ),
                                            OutlinedButton(
                                              key: const ValueKey(
                                                'crm-loyalty-btn',
                                              ),
                                              onPressed: () =>
                                                  _openLoyaltyAdjustDialog(c),
                                              child: const Text('Points +/-'),
                                            ),
                                            IconButton(
                                              tooltip: 'Edit ${c.name}',
                                              icon: const Icon(
                                                Icons.edit_outlined,
                                                size: 18,
                                              ),
                                              onPressed: () =>
                                                  _openCustomerEditor(
                                                    existing: c,
                                                  ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                          if (selectedCustomer != null) ...[
                            const Divider(height: 20),
                            Text(
                              'Ledger: ${selectedCustomer.name}',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 8),
                            StreamBuilder<List<CustomerCreditEntry>>(
                              stream: ws.crmStore.watchCreditLedger(
                                selectedCustomer.id,
                              ),
                              builder: (context, snap) {
                                final rows = snap.data ?? const [];
                                if (rows.isEmpty) {
                                  return Text(
                                    'No store credit activity yet.',
                                    style: theme.textTheme.bodySmall,
                                  );
                                }
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    for (final r in rows.take(5))
                                      Text(
                                        '${r.entryType.label}: ${r.deltaMinor >= 0 ? '+' : ''}${GxFormatters.formatMinor(r.deltaMinor, symbol: sym)} -> ${GxFormatters.formatMinor(r.balanceAfterMinor, symbol: sym)}${r.note.isNotEmpty ? ' (${r.note})' : ''}',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 8),
                            StreamBuilder<List<CustomerLoyaltyEntry>>(
                              stream: ws.crmStore.watchLoyaltyLedger(
                                selectedCustomer.id,
                              ),
                              builder: (context, snap) {
                                final rows = snap.data ?? const [];
                                if (rows.isEmpty) {
                                  return Text(
                                    'No loyalty point activity yet.',
                                    style: theme.textTheme.bodySmall,
                                  );
                                }
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    for (final r in rows.take(5))
                                      Text(
                                        '${r.entryType.label}: ${r.deltaPoints >= 0 ? '+' : ''}${r.deltaPoints} pts -> ${r.pointsAfter} pts${r.note.isNotEmpty ? ' (${r.note})' : ''}',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                      1 => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (ws.canManageCatalog &&
                              activeProdId != null &&
                              activeUomId != null)
                            NeumorphicSurface(
                              recessed: true,
                              borderRadius: AppTheme.controlRadius,
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 10,
                                    children: [
                                      SizedBox(
                                        width: 220,
                                        child: DropdownButtonFormField<String>(
                                          initialValue: activeProdId,
                                          isExpanded: true,
                                          decoration: const InputDecoration(
                                            labelText: 'Product',
                                          ),
                                          items: [
                                            for (final p in products)
                                              DropdownMenuItem(
                                                value: p.id,
                                                child: Text(
                                                  p.name,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                          ],
                                          onChanged: (v) => setState(() {
                                            _tierProductId = v;
                                            _tierUomId = null;
                                          }),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 180,
                                        child: DropdownButtonFormField<String>(
                                          key: ValueKey(
                                            'tier-uom-$activeProdId',
                                          ),
                                          initialValue: activeUomId,
                                          isExpanded: true,
                                          decoration: const InputDecoration(
                                            labelText: 'UOM / Pack',
                                          ),
                                          items: [
                                            for (final u in prodUoms)
                                              DropdownMenuItem(
                                                value: u.id,
                                                child: Text(
                                                  '${u.uomCode} (x${u.multiplierToBase})',
                                                ),
                                              ),
                                          ],
                                          onChanged: (v) =>
                                              setState(() => _tierUomId = v),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 140,
                                        child: TextFormField(
                                          key: const ValueKey(
                                            'crm-tier-price-input',
                                          ),
                                          controller: _tierPriceCtrl,
                                          keyboardType:
                                              const TextInputType.numberWithOptions(
                                                decimal: true,
                                              ),
                                          decoration: InputDecoration(
                                            labelText: 'Tier Price ($sym)',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      for (final t in CustomerTier.values)
                                        ChoiceChip(
                                          label: Text(t.label),
                                          selected: _tierLevel == t,
                                          onSelected: (_) =>
                                              setState(() => _tierLevel = t),
                                        ),
                                      FilledButton(
                                        key: const ValueKey(
                                          'crm-tier-price-save',
                                        ),
                                        onPressed: _savingTier
                                            ? null
                                            : () => _saveTierPrice(
                                                activeProdId,
                                                activeUomId,
                                              ),
                                        child: const Text('Set Tier Price'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 12),
                          for (final tp in tierPrices)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: NeumorphicSurface(
                                recessed: true,
                                borderRadius: AppTheme.controlRadius,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${productById[tp.productId]?.name ?? tp.productId} (${uomById[tp.productUomId]?.uomCode ?? tp.productUomId}) · ${tp.tier.label}',
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                    ),
                                    Text(
                                      GxFormatters.formatMinor(
                                        tp.priceMinor,
                                        symbol: sym,
                                      ),
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    if (ws.canManageCatalog)
                                      IconButton(
                                        tooltip: 'Delete tier price',
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 18,
                                        ),
                                        onPressed: () async {
                                          try {
                                            await ws.runAdminAction(
                                              (admin) =>
                                                  admin.deleteProductTierPrice(
                                                    orgId: ws.org.id,
                                                    productId: tp.productId,
                                                    productUomId:
                                                        tp.productUomId,
                                                    tier: tp.tier,
                                                  ),
                                            );
                                          } catch (e) {
                                            _showSnack(
                                              'Delete failed: ${GxFormatters.friendlyError(e)}',
                                            );
                                          }
                                        },
                                      ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      _ => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Promotions (${promos.length})',
                                style: theme.textTheme.titleSmall,
                              ),
                              if (ws.canManageCatalog)
                                FilledButton.icon(
                                  key: const ValueKey('crm-add-promo-btn'),
                                  onPressed: () => _openPromoEditor(),
                                  icon: const Icon(
                                    Icons.local_offer_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Add Promotion'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          for (final p in promos)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: NeumorphicSurface(
                                recessed: true,
                                borderRadius: AppTheme.controlRadius,
                                padding: const EdgeInsets.all(10),
                                child: Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Wrap(
                                          spacing: 6,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Text(
                                              p.code,
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                    fontFamily: 'monospace',
                                                  ),
                                            ),
                                            GenexyncStatusBadge(
                                              label: p.isActive
                                                  ? 'Active'
                                                  : 'Inactive',
                                              color: p.isActive
                                                  ? statusColors.synced
                                                  : statusColors.critical,
                                            ),
                                            if (p.autoApply)
                                              GenexyncStatusBadge(
                                                label: 'Auto',
                                                color: scheme.primary,
                                              ),
                                          ],
                                        ),
                                        Text(
                                          '${p.name} · ${p.promoType == PromotionType.percentBps ? '${(p.valueInt / 100).toStringAsFixed(1)}%' : GxFormatters.formatMinor(p.valueInt, symbol: sym)} off${p.minSubtotalMinor > 0 ? ' (min ${GxFormatters.formatMinor(p.minSubtotalMinor, symbol: sym)})' : ''}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                    if (ws.canManageCatalog)
                                      IconButton(
                                        tooltip: 'Edit ${p.code}',
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 18,
                                        ),
                                        onPressed: () =>
                                            _openPromoEditor(existing: p),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
