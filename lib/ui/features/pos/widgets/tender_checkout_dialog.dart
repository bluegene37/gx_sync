// Gene - Dec, 25, 2026: commercial POS split-tender checkout dialog with quick-cash bills, change due, discount, and customer note
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
// Gene - Dec, 30, 2026: prompt manager PIN override when cashier discount exceeds org cap
import 'package:genexync/ui/widgets/pin_override_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

class TenderCheckoutResult {
  const TenderCheckoutResult({
    required this.payments,
    required this.customerName,
    required this.notes,
    this.authorizerUserId,
  });

  final List<PosSalePayment> payments;
  final String customerName;
  final String notes;
  final String? authorizerUserId;
}

class TenderCheckoutDialog extends StatefulWidget {
  const TenderCheckoutDialog({super.key, required this.workspace});

  final ActiveWorkspace workspace;

  static Future<TenderCheckoutResult?> show(
    BuildContext context,
    ActiveWorkspace workspace,
  ) {
    return showDialog<TenderCheckoutResult>(
      context: context,
      builder: (_) => TenderCheckoutDialog(workspace: workspace),
    );
  }

  @override
  State<TenderCheckoutDialog> createState() => _TenderCheckoutDialogState();
}

class _TenderCheckoutDialogState extends State<TenderCheckoutDialog> {
  final List<PosSalePayment> _payments = [];
  PosPaymentMethod _selectedMethod = PosPaymentMethod.cash;
  final _amountCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  late final TextEditingController _customerCtrl;
  late final TextEditingController _notesCtrl;
  final _discountPctCtrl = TextEditingController();
  String? _amountError;

  @override
  void initState() {
    super.initState();
    final cart = widget.workspace.posCartStore;
    _customerCtrl = TextEditingController(text: cart.customerName.value);
    _notesCtrl = TextEditingController(text: cart.saleNotes.value);
    if (cart.cartDiscountBps.value > 0) {
      _discountPctCtrl.text = (cart.cartDiscountBps.value / 100)
          .toStringAsFixed(2);
    }
    _prefillRemaining();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _refCtrl.dispose();
    _customerCtrl.dispose();
    _notesCtrl.dispose();
    _discountPctCtrl.dispose();
    super.dispose();
  }

  int get _grandTotal => widget.workspace.posCartStore.grandTotalMinor.value;
  int get _paidTotal => _payments.fold<int>(0, (s, p) => s + p.amountMinor);
  int get _remaining => (_grandTotal - _paidTotal).clamp(0, _grandTotal);
  int get _changeDue => (_paidTotal - _grandTotal).clamp(0, 1 << 50);

  void _prefillRemaining() {
    final rem = _remaining;
    _amountCtrl.text = rem > 0 ? (rem / 100).toStringAsFixed(2) : '';
  }

  void _addPaymentLine({int? overrideMinor, PosPaymentMethod? method}) {
    final m = method ?? _selectedMethod;
    final minor = overrideMinor ?? GxFormatters.parseMinor(_amountCtrl.text);
    if (minor == null || minor <= 0) {
      setState(() => _amountError = 'Enter a valid amount greater than 0.');
      return;
    }
    // Gene - Dec, 30, 2026: validate live store credit balance before adding a store_credit payment line
    if (m == PosPaymentMethod.storeCredit) {
      final cust = widget.workspace.posCartStore.selectedCustomer.value;
      if (cust == null) {
        setState(
          () => _amountError =
              'Select a customer in the cart before using Store Credit.',
        );
        return;
      }
      final alreadyStoreCredit = _payments
          .where((p) => p.method == PosPaymentMethod.storeCredit)
          .fold<int>(0, (s, p) => s + p.amountMinor);
      if (alreadyStoreCredit + minor > cust.availableCreditMinor) {
        setState(
          () => _amountError =
              'Exceeds available Store Credit (${GxFormatters.formatMinor(cust.availableCreditMinor, symbol: widget.workspace.settingsStore.currencySymbol.value)}).',
        );
        return;
      }
    }
    setState(() {
      _amountError = null;
      _payments.add(
        PosSalePayment(
          method: m,
          amountMinor: minor,
          referenceNo: _refCtrl.text.trim().isEmpty
              ? null
              : _refCtrl.text.trim(),
        ),
      );
      _refCtrl.clear();
      _prefillRemaining();
    });
  }

  void _applyDiscountPct(String raw) {
    final cleaned = raw.trim().replaceAll('%', '');
    final pct = double.tryParse(cleaned) ?? 0;
    final bps = (pct * 100).round().clamp(0, 10000);
    widget.workspace.posCartStore.setCartDiscount(bps: bps);
    setState(_prefillRemaining);
  }

  Future<void> _confirmCheckout() async {
    final ws = widget.workspace;
    final cart = ws.posCartStore;
    var authorizerId = cart.overrideAuthorizerUserId.value;
    if (ws.org.role == 'cashier') {
      final totals = cart.orderTotals.value;
      final maxBps = ws.orgSettingsStore.settings.value.maxCashierDiscountBps;
      final manualDisc =
          (totals.totalDiscountMinor -
                  cart.promoDiscountMinor.value -
                  cart.loyaltyDiscountMinor.value)
              .clamp(0, totals.subtotalMinor);
      final allowedMinor = ((totals.subtotalMinor * maxBps) + 5000) ~/ 10000;
      final exceedsCap =
          cart.cartDiscountBps.value > maxBps ||
          (manualDisc > 0 && manualDisc > allowedMinor);
      final needsPriceOverride =
          cart.hasManualPriceOverride && authorizerId == null;

      if ((exceedsCap || needsPriceOverride) && authorizerId == null) {
        final approval = await PinOverrideDialog.requestManagerOverride(
          context: context,
          workspace: ws,
          entityType: 'pos_sale',
          reason: exceedsCap
              ? 'Discount exceeds cashier limit (${(maxBps / 100).toStringAsFixed(2)}%).'
              : 'Manual unit price override requires manager approval.',
        );
        if (approval == null || !mounted) return;
        authorizerId = approval.userId;
      }
    }

    if (!mounted) return;
    Navigator.of(context).pop(
      TenderCheckoutResult(
        payments: List.unmodifiable(_payments),
        customerName: _customerCtrl.text.trim(),
        notes: _notesCtrl.text.trim(),
        authorizerUserId: authorizerId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColors = GenexyncStatusColors.of(context);
    return SignalBuilder(
      builder: (context) {
        final sym = widget.workspace.settingsStore.currencySymbol.value;
        final totals = widget.workspace.posCartStore.orderTotals.value;
        final selectedCust =
            widget.workspace.posCartStore.selectedCustomer.value;
        final redeemedPts =
            widget.workspace.posCartStore.redeemedLoyaltyPoints.value;
        final canComplete = _paidTotal >= _grandTotal;

        final quickBills = <int>{
          _remaining,
          if (_remaining > 0) ((_remaining + 499) ~/ 500) * 500,
          if (_remaining > 0) ((_remaining + 999) ~/ 1000) * 1000,
          if (_remaining > 0) ((_remaining + 1999) ~/ 2000) * 2000,
        }.where((v) => v > 0).toList()..sort();

        return AlertDialog(
          title: const Text('Tender & Split Payment'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520, maxHeight: 560),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (selectedCust != null) ...[
                    NeumorphicSurface(
                      recessed: true,
                      borderRadius: AppTheme.controlRadius,
                      padding: const EdgeInsets.all(10),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Text(
                            '${selectedCust.name} (${selectedCust.tier.label}) · Credit ${GxFormatters.formatMinor(selectedCust.availableCreditMinor, symbol: sym)} · ${selectedCust.loyaltyPoints} pts',
                            style: theme.textTheme.bodySmall,
                          ),
                          if (selectedCust.loyaltyPoints > 0)
                            FilterChip(
                              key: const ValueKey('tender-redeem-loyalty'),
                              label: Text(
                                redeemedPts > 0
                                    ? 'Redeeming $redeemedPts pts'
                                    : 'Redeem ${selectedCust.loyaltyPoints} pts',
                              ),
                              selected: redeemedPts > 0,
                              onSelected: (on) {
                                widget.workspace.posCartStore
                                    .setRedeemedLoyaltyPoints(
                                      on ? selectedCust.loyaltyPoints : 0,
                                    );
                                setState(_prefillRemaining);
                              },
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  NeumorphicSurface(
                    recessed: true,
                    borderRadius: AppTheme.controlRadius,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        _summaryRow(
                          context,
                          'Subtotal',
                          GxFormatters.formatMinor(
                            totals.subtotalMinor,
                            symbol: sym,
                          ),
                        ),
                        if (totals.totalDiscountMinor > 0)
                          _summaryRow(
                            context,
                            'Discount',
                            '-${GxFormatters.formatMinor(totals.totalDiscountMinor, symbol: sym)}',
                          ),
                        if (totals.taxMinor > 0)
                          _summaryRow(
                            context,
                            totals.taxInclusive ? 'Tax (Incl.)' : 'Tax',
                            GxFormatters.formatMinor(
                              totals.taxMinor,
                              symbol: sym,
                            ),
                          ),
                        const Divider(height: 14),
                        _summaryRow(
                          context,
                          'Total Due',
                          GxFormatters.formatMinor(_grandTotal, symbol: sym),
                          bold: true,
                        ),
                        _summaryRow(
                          context,
                          'Tendered',
                          GxFormatters.formatMinor(_paidTotal, symbol: sym),
                        ),
                        _summaryRow(
                          context,
                          _remaining > 0 ? 'Remaining Due' : 'Change Due',
                          GxFormatters.formatMinor(
                            _remaining > 0 ? _remaining : _changeDue,
                            symbol: sym,
                          ),
                          bold: true,
                          valueColor: _remaining > 0
                              ? statusColors.warning
                              : statusColors.synced,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 150,
                        child: TextFormField(
                          key: const ValueKey('tender-discount-pct'),
                          controller: _discountPctCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: _applyDiscountPct,
                          decoration: const InputDecoration(
                            labelText: 'Cart Discount (%)',
                            hintText: '0',
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 240,
                        child: TextFormField(
                          controller: _customerCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Customer Name (optional)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in PosPaymentMethod.values)
                        ChoiceChip(
                          label: Text(m.label),
                          selected: _selectedMethod == m,
                          onSelected: (_) =>
                              setState(() => _selectedMethod = m),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_selectedMethod == PosPaymentMethod.storeCredit) ...[
                    Text(
                      selectedCust == null
                          ? 'Select a customer on the POS cart to use Store Credit.'
                          : 'Available Store Credit: ${GxFormatters.formatMinor(selectedCust.availableCreditMinor, symbol: sym)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: selectedCust == null
                            ? statusColors.warning
                            : statusColors.synced,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (_selectedMethod == PosPaymentMethod.cash &&
                      quickBills.isNotEmpty) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final amt in quickBills)
                          ActionChip(
                            label: Text(
                              amt == _remaining
                                  ? 'Exact ${GxFormatters.formatMinor(amt, symbol: sym)}'
                                  : GxFormatters.formatMinor(amt, symbol: sym),
                            ),
                            onPressed: () => _addPaymentLine(
                              overrideMinor: amt,
                              method: PosPaymentMethod.cash,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          key: const ValueKey('tender-amount-input'),
                          controller: _amountCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Tender Amount ($sym)',
                            errorText: _amountError,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (_selectedMethod != PosPaymentMethod.cash) ...[
                        Expanded(
                          child: TextFormField(
                            controller: _refCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Auth / Ref #',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      FilledButton(
                        key: const ValueKey('tender-add-payment'),
                        onPressed: _addPaymentLine,
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                  if (_payments.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    for (var i = 0; i < _payments.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: NeumorphicSurface(
                          recessed: true,
                          borderRadius: AppTheme.controlRadius,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${_payments[i].method.label}${_payments[i].referenceNo != null ? ' (${_payments[i].referenceNo})' : ''}',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                              Text(
                                GxFormatters.formatMinor(
                                  _payments[i].amountMinor,
                                  symbol: sym,
                                ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove payment',
                                icon: const Icon(Icons.close_rounded, size: 16),
                                onPressed: () {
                                  setState(() {
                                    _payments.removeAt(i);
                                    _prefillRemaining();
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Receipt Note (optional)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              key: const ValueKey('tender-confirm-sale'),
              onPressed: canComplete ? _confirmCheckout : null,
              icon: const Icon(Icons.check_circle_outline, size: 18),
              label: Text(
                'Complete Sale · ${GxFormatters.formatMinor(_grandTotal, symbol: sym)}',
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _summaryRow(
    BuildContext context,
    String label,
    String value, {
    bool bold = false,
    Color? valueColor,
  }) {
    final style = bold
        ? Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          )
        : Theme.of(context).textTheme.bodySmall
              ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style?.copyWith(color: valueColor)),
        ],
      ),
    );
  }
}
