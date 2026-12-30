// Gene - Dec, 25, 2026: POS cashier shift management dialog (open float, paid-in/out/safe-drop, X-report, close Z-report)
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/services/esc_pos_encoder.dart';
import 'package:genexync/core/services/receipt_pdf_service.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
// Gene - Dec, 30, 2026: import PinOverrideDialog for cashier shift variance close approval
import 'package:genexync/ui/widgets/pin_override_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

class ShiftManagementDialog extends StatefulWidget {
  const ShiftManagementDialog({
    super.key,
    required this.workspace,
    required this.terminal,
    required this.terminalSales,
  });

  final ActiveWorkspace workspace;
  final PosTerminal terminal;
  final List<PosSale> terminalSales;

  static Future<PosShift?> show({
    required BuildContext context,
    required ActiveWorkspace workspace,
    required PosTerminal terminal,
    required List<PosSale> terminalSales,
  }) {
    return showDialog<PosShift?>(
      context: context,
      builder: (_) => ShiftManagementDialog(
        workspace: workspace,
        terminal: terminal,
        terminalSales: terminalSales,
      ),
    );
  }

  @override
  State<ShiftManagementDialog> createState() => _ShiftManagementDialogState();
}

class _ShiftManagementDialogState extends State<ShiftManagementDialog> {
  List<PosShift> _shifts = const [];
  bool _loading = true;
  bool _busy = false;
  final _floatCtrl = TextEditingController(text: '100.00');
  final _moveAmtCtrl = TextEditingController();
  final _moveReasonCtrl = TextEditingController();
  final _countedCashCtrl = TextEditingController();
  CashMovementType _moveType = CashMovementType.safeDrop;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    _moveAmtCtrl.dispose();
    _moveReasonCtrl.dispose();
    _countedCashCtrl.dispose();
    super.dispose();
  }

  PosShift? get _openShift {
    for (final s in _shifts) {
      if (s.isOpen) return s;
    }
    return null;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Gene - Dec, 30, 2026: read local Drift shifts first so shift dialog works offline and falls back cleanly
      final localShifts = await widget.workspace.db.transferDao.listLocalShifts(
        widget.workspace.org.id,
        terminalId: widget.terminal.id,
      );
      final offlineMode =
          widget.workspace.settingsStore.offlineModeEnabled.value;
      final isOnline =
          await (widget.workspace.connectivity?.isOnline() ??
              Future.value(true));
      List<PosShift> resolved = localShifts;
      if (!offlineMode && isOnline) {
        try {
          final remote = await widget.workspace.adminService.listPosShifts(
            orgId: widget.workspace.org.id,
            terminalId: widget.terminal.id,
          );
          if (remote.isNotEmpty) {
            final byId = <String, PosShift>{
              for (final s in localShifts) s.id: s,
              for (final s in remote) s.id: s,
            };
            resolved = byId.values.toList()
              ..sort((a, b) => b.openedAt.compareTo(a.openedAt));
          }
        } catch (_) {
          // Keep local Drift shifts when remote shift list cannot be reached.
        }
      }
      if (!mounted) return;
      setState(() => _shifts = resolved);
      // final list = await widget.workspace.adminService.listPosShifts(
      //   orgId: widget.workspace.org.id,
      //   terminalId: widget.terminal.id,
      // );
      // if (!mounted) return;
      // setState(() => _shifts = list);
    } catch (err) {
      if (!mounted) return;
      setState(() => _error = GxFormatters.friendlyError(err));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitOpenShift() async {
    final floatMinor = GxFormatters.parseMinor(_floatCtrl.text);
    if (floatMinor == null || floatMinor < 0) {
      setState(() => _error = 'Enter a valid opening float >= 0.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Gene - Dec, 30, 2026: route shift open through InventoryRepository for offline and online parity
      await widget.workspace.inventoryRepository.openPosShift(
        orgId: widget.workspace.org.id,
        terminalId: widget.terminal.id,
        deviceId: widget.workspace.deviceId,
        openingFloatMinor: floatMinor,
      );
      // await widget.workspace.runAdminAction(
      //   (admin) => admin.openPosShift(
      //     orgId: widget.workspace.org.id,
      //     terminalId: widget.terminal.id,
      //     openingFloatMinor: floatMinor,
      //   ),
      // );
      await _load();
    } catch (err) {
      if (mounted) setState(() => _error = GxFormatters.friendlyError(err));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recordMovement(PosShift shift) async {
    final amt = GxFormatters.parseMinor(_moveAmtCtrl.text);
    if (amt == null || amt <= 0) {
      setState(() => _error = 'Enter a positive cash movement amount.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Gene - Dec, 30, 2026: route cash movement through InventoryRepository for offline and online parity
      await widget.workspace.inventoryRepository.recordPosCashMovement(
        orgId: widget.workspace.org.id,
        shiftId: shift.id,
        deviceId: widget.workspace.deviceId,
        movementType: _moveType,
        amountMinor: amt,
        reason: _moveReasonCtrl.text.trim().isEmpty
            ? _moveType.label
            : _moveReasonCtrl.text.trim(),
      );
      // await widget.workspace.runAdminAction(
      //   (admin) => admin.recordPosCashMovement(
      //     orgId: widget.workspace.org.id,
      //     shiftId: shift.id,
      //     movementType: _moveType,
      //     amountMinor: amt,
      //     reason: _moveReasonCtrl.text.trim().isEmpty
      //         ? _moveType.label
      //         : _moveReasonCtrl.text.trim(),
      //   ),
      // );
      _moveAmtCtrl.clear();
      _moveReasonCtrl.clear();
      await _load();
    } catch (err) {
      if (mounted) setState(() => _error = GxFormatters.friendlyError(err));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _closeShift(PosShift shift) async {
    final counted = GxFormatters.parseMinor(_countedCashCtrl.text);
    if (counted == null || counted < 0) {
      setState(() => _error = 'Enter counted cash >= 0 to close shift.');
      return;
    }
    // Gene - Dec, 30, 2026: require manager PIN override when cashier closes shift with cash variance
    String? authorizerUserId;
    final variance = counted - shift.expectedCashMinor;
    if (variance.abs() > 0 && widget.workspace.org.role == 'cashier') {
      final sym = widget.workspace.settingsStore.currencySymbol.value;
      final approval = await PinOverrideDialog.requestManagerOverride(
        context: context,
        workspace: widget.workspace,
        entityType: 'pos_shift',
        entityId: shift.id,
        reason:
            'Close shift with cash variance ${GxFormatters.formatMinor(variance, symbol: sym)}',
      );
      if (approval == null || !mounted) return;
      authorizerUserId = approval.userId;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Gene - Dec, 30, 2026: route shift close through InventoryRepository for offline and online parity
      await widget.workspace.inventoryRepository.closePosShift(
        orgId: widget.workspace.org.id,
        shiftId: shift.id,
        deviceId: widget.workspace.deviceId,
        countedCashMinor: counted,
        authorizerUserId: authorizerUserId,
      );
      // await widget.workspace.runAdminAction(
      //   (admin) => admin.closePosShift(
      //     orgId: widget.workspace.org.id,
      //     shiftId: shift.id,
      //     countedCashMinor: counted,
      //   ),
      // );
      _countedCashCtrl.clear();
      await _load();
    } catch (err) {
      if (mounted) setState(() => _error = GxFormatters.friendlyError(err));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  ({
    int count,
    int gross,
    int discounts,
    int tax,
    Map<PosPaymentMethod, int> byMethod,
  })
  _computeShiftMetrics(PosShift shift) {
    final sales = widget.terminalSales
        .where(
          (s) =>
              s.status == PosSaleStatus.completed &&
              (s.shiftId == shift.id ||
                  (s.shiftId == null && !s.soldAt.isBefore(shift.openedAt))),
        )
        .toList();
    var gross = 0;
    var discounts = 0;
    var tax = 0;
    final byMethod = <PosPaymentMethod, int>{};
    for (final s in sales) {
      gross += s.totalMinor;
      discounts += s.discountMinor;
      tax += s.taxMinor;
      if (s.payments.isNotEmpty) {
        for (final p in s.payments) {
          byMethod[p.method] = (byMethod[p.method] ?? 0) + p.amountMinor;
        }
        if (s.changeMinor > 0) {
          byMethod[PosPaymentMethod.cash] =
              ((byMethod[PosPaymentMethod.cash] ?? 0) - s.changeMinor).clamp(
                0,
                1 << 50,
              );
        }
      } else {
        byMethod[PosPaymentMethod.cash] =
            (byMethod[PosPaymentMethod.cash] ?? 0) + s.totalMinor;
      }
    }
    return (
      count: sales.length,
      gross: gross,
      discounts: discounts,
      tax: tax,
      byMethod: byMethod,
    );
  }

  Future<void> _printReport(PosShift shift, {required bool isZReport}) async {
    final m = _computeShiftMetrics(shift);
    final sym = widget.workspace.settingsStore.currencySymbol.value;
    final bytes = await ReceiptPdfService.buildShiftReportPdf(
      shift: shift,
      terminal: widget.terminal,
      orgName: widget.workspace.org.name,
      currencySymbol: sym,
      saleCount: m.count,
      grossSalesMinor: m.gross,
      discountsMinor: m.discounts,
      taxMinor: m.tax,
      totalsByMethod: m.byMethod,
      isZReport: isZReport,
    );
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColors = GenexyncStatusColors.of(context);
    final sym = widget.workspace.settingsStore.currencySymbol.value;
    final open = _openShift;

    return AlertDialog(
      title: Text('Shift & Cash Drawer · ${widget.terminal.code}'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540, maxHeight: 540),
        child: _loading
            ? const SizedBox(
                height: 120,
                child: Center(child: CircularProgressIndicator()),
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: statusColors.critical,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (open == null) ...[
                      Text(
                        'No open shift on ${widget.terminal.code}. Open a cashier shift with starting drawer float.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        key: const ValueKey('shift-opening-float'),
                        controller: _floatCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Opening Float ($sym)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        key: const ValueKey('shift-open-submit'),
                        onPressed: _busy ? null : _submitOpenShift,
                        icon: const Icon(Icons.lock_open_outlined, size: 16),
                        label: const Text('Open Cashier Shift'),
                      ),
                    ] else ...[
                      Builder(
                        builder: (context) {
                          final m = _computeShiftMetrics(open);
                          final preview = EscPosEncoder.renderShiftReportText(
                            shift: open,
                            terminal: widget.terminal,
                            orgName: widget.workspace.org.name,
                            currencySymbol: sym,
                            saleCount: m.count,
                            grossSalesMinor: m.gross,
                            discountsMinor: m.discounts,
                            taxMinor: m.tax,
                            totalsByMethod: m.byMethod,
                            isZReport: false,
                          );
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  // Gene - Dec, 30, 2026: distinguish dialog badge from POS header Shift Open button
                                  // GenexyncStatusBadge(
                                  //   label: 'Shift Open',
                                  //   color: statusColors.synced,
                                  // ),
                                  GenexyncStatusBadge(
                                    label: 'Shift Active',
                                    color: statusColors.synced,
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        _printReport(open, isZReport: false),
                                    icon: const Icon(
                                      Icons.picture_as_pdf_outlined,
                                      size: 16,
                                    ),
                                    label: const Text('X-Report PDF'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              NeumorphicSurface(
                                recessed: true,
                                borderRadius: AppTheme.controlRadius,
                                padding: const EdgeInsets.all(10),
                                child: SelectableText(
                                  preview,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontFamily: 'monospace',
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              const Divider(height: 22),
                              Text(
                                'Cash Drawer Movement',
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final t in CashMovementType.values)
                                    ChoiceChip(
                                      label: Text(t.label),
                                      selected: _moveType == t,
                                      onSelected: (_) =>
                                          setState(() => _moveType = t),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  SizedBox(
                                    width: 130,
                                    child: TextFormField(
                                      controller: _moveAmtCtrl,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      decoration: InputDecoration(
                                        labelText: 'Amount ($sym)',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _moveReasonCtrl,
                                      decoration: const InputDecoration(
                                        labelText: 'Reason',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton(
                                    onPressed: _busy
                                        ? null
                                        : () => _recordMovement(open),
                                    child: const Text('Post'),
                                  ),
                                ],
                              ),
                              const Divider(height: 22),
                              Text(
                                'Close Shift (Z-Report)',
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      key: const ValueKey('shift-counted-cash'),
                                      controller: _countedCashCtrl,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      decoration: InputDecoration(
                                        labelText: 'Counted Drawer Cash ($sym)',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton(
                                    key: const ValueKey('shift-close-submit'),
                                    onPressed: _busy
                                        ? null
                                        : () => _closeShift(open),
                                    child: const Text('Close Shift'),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                    if (_shifts.any((s) => !s.isOpen)) ...[
                      const Divider(height: 22),
                      Text(
                        'Recent Closed Shifts',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      for (final closed
                          in _shifts.where((s) => !s.isOpen).take(5))
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Expected ${GxFormatters.formatMinor(closed.expectedCashMinor, symbol: sym)} · Counted ${GxFormatters.formatMinor(closed.countedCashMinor ?? 0, symbol: sym)}',
                          ),
                          subtitle: Text(
                            'Variance: ${GxFormatters.formatMinor(closed.cashVarianceMinor ?? 0, symbol: sym)}',
                          ),
                          trailing: IconButton(
                            tooltip: 'Export Z-Report PDF',
                            icon: const Icon(Icons.picture_as_pdf_outlined),
                            onPressed: () =>
                                _printReport(closed, isZReport: true),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(_openShift),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
