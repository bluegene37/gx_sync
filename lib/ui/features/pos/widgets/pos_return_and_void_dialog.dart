// Gene - Dec, 30, 2026: POS return and receipt void dialog with refund method selection and cumulative returnedBase checks
import 'package:flutter/services.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/product_catalog.dart';
// Gene - Dec, 30, 2026: import serial models and picker for serialized POS returns
import 'package:genexync/core/models/serial_kit_models.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/features/catalog/widgets/serial_and_bom_dialogs.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
// Gene - Dec, 30, 2026: import PinOverrideDialog so cashiers can void receipts with manager approval
import 'package:genexync/ui/widgets/pin_override_dialog.dart';
import 'package:material_ui/material_ui.dart';

class PosReturnAndVoidDialog extends StatefulWidget {
  const PosReturnAndVoidDialog({
    super.key,
    required this.workspace,
    required this.sale,
    required this.terminal,
    required this.productById,
    this.activeShiftId,
  });

  final ActiveWorkspace workspace;
  final PosSale sale;
  final PosTerminal terminal;
  final Map<String, Product> productById;
  final String? activeShiftId;

  static Future<bool?> show({
    required BuildContext context,
    required ActiveWorkspace workspace,
    required PosSale sale,
    required PosTerminal terminal,
    required Map<String, Product> productById,
    String? activeShiftId,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => PosReturnAndVoidDialog(
        workspace: workspace,
        sale: sale,
        terminal: terminal,
        productById: productById,
        activeShiftId: activeShiftId,
      ),
    );
  }

  @override
  State<PosReturnAndVoidDialog> createState() => _PosReturnAndVoidDialogState();
}

class _PosReturnAndVoidDialogState extends State<PosReturnAndVoidDialog> {
  late final Map<int, TextEditingController> _qtyCtrls;
  late final Map<int, bool> _damaged;
  // Gene - Dec, 30, 2026: track selected return serial numbers per line
  final Map<int, List<String>> _returnSerials = {};
  final Map<int, List<InventorySerial>> _soldSerials = {};
  final _voidReasonCtrl = TextEditingController();
  String _refundMethod = 'original';
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _qtyCtrls = {
      for (var i = 0; i < widget.sale.lines.length; i++)
        i: TextEditingController(text: '${_maxInputForLine(i)}'),
    };
    _damaged = {for (var i = 0; i < widget.sale.lines.length; i++) i: false};
    _loadSoldSerials();
  }

  Future<void> _loadSoldSerials() async {
    final now = DateTime.now();
    for (var i = 0; i < widget.sale.lines.length; i++) {
      final line = widget.sale.lines[i];
      final prod = widget.productById[line.productId];
      if (prod?.trackSerials != true) continue;
      final rows = await widget.workspace.db.serialKitDao.getSoldSerialsForSale(
        widget.workspace.org.id,
        widget.sale.id,
        productId: line.productId,
      );
      final bySn = <String, InventorySerial>{
        for (final r in rows) r.serialNo: r,
      };
      for (final sn in line.serialNos) {
        bySn.putIfAbsent(
          sn,
          () => InventorySerial(
            id: sn,
            orgId: widget.workspace.org.id,
            productId: line.productId,
            serialNo: sn,
            status: SerialStatus.sold,
            lastSaleId: widget.sale.id,
            updatedAt: now,
          ),
        );
      }
      _soldSerials[i] = bySn.values.toList();
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final c in _qtyCtrls.values) {
      c.dispose();
    }
    _voidReasonCtrl.dispose();
    super.dispose();
  }

  int _multiplierForLine(PosSaleLine line) {
    if (line.inputQty <= 0) return 1;
    final m = line.qtyBase ~/ line.inputQty;
    return m > 0 ? m : 1;
  }

  bool _usesBaseUnitFallback(PosSaleLine line) {
    final m = _multiplierForLine(line);
    return m > 1 && line.remainingReturnableBase < m;
  }

  int _maxInputForLine(int index) {
    final line = widget.sale.lines[index];
    final rem = line.remainingReturnableBase;
    if (rem <= 0) return 0;
    if (_usesBaseUnitFallback(line)) return rem;
    return rem ~/ _multiplierForLine(line);
  }

  int _requiredSerialCountForReturn(int index, int q) {
    if (q <= 0) return 0;
    final line = widget.sale.lines[index];
    final mult = _usesBaseUnitFallback(line) ? 1 : _multiplierForLine(line);
    return q * mult;
  }

  void _stepQty(int index, int delta) {
    final cur = int.tryParse(_qtyCtrls[index]!.text.trim()) ?? 0;
    final maxQ = _maxInputForLine(index);
    final next = (cur + delta).clamp(0, maxQ);
    setState(() {
      _qtyCtrls[index]!.text = '$next';
      _returnSerials.remove(index);
      _error = null;
    });
  }

  // Gene - Dec, 30, 2026: cashiers can initiate void with manager PIN override
  bool get _canVoid {
    return widget.sale.status == PosSaleStatus.completed &&
        widget.sale.lines.every((l) => l.returnedBase == 0);
  }
  // bool get _canVoid {
  //   return widget.sale.status == PosSaleStatus.completed &&
  //       widget.sale.lines.every((l) => l.returnedBase == 0) &&
  //       widget.workspace.canManageInventory;
  // }

  Future<void> _submitReturn() async {
    final returnLines = <PosReturnLineInput>[];
    var allReturned = widget.sale.lines.isNotEmpty;
    for (var i = 0; i < widget.sale.lines.length; i++) {
      final line = widget.sale.lines[i];
      final q = int.tryParse(_qtyCtrls[i]!.text.trim()) ?? 0;
      final maxQ = _maxInputForLine(i);
      if (q < maxQ) {
        allReturned = false;
      }
      if (q > 0) {
        final useBase = _usesBaseUnitFallback(line);
        final prod = widget.productById[line.productId];
        final reqBase = _requiredSerialCountForReturn(i, q);
        final pickedSerials = _returnSerials[i] ?? const [];
        if (prod?.trackSerials == true && pickedSerials.length != reqBase) {
          setState(
            () => _error =
                'Select $reqBase returned serial(s) for ${prod!.name}.',
          );
          return;
        }
        returnLines.add(
          PosReturnLineInput(
            productId: line.productId,
            productUomId: useBase ? null : line.productUomId,
            inputQty: q,
            isDamaged: _damaged[i] ?? false,
            serialNos: prod?.trackSerials == true ? pickedSerials : const [],
          ),
        );
      }
    }
    if (returnLines.isEmpty) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.workspace.posCartStore.submitReturn(
        deviceId: widget.workspace.deviceId,
        terminal: widget.terminal,
        originalSaleId: widget.sale.id,
        markRefunded: allReturned,
        refundMethod: _refundMethod,
        shiftId: widget.activeShiftId,
        // Gene - Dec, 30, 2026: forward sale customerId for store_credit refunds
        customerId: widget.sale.customerId,
        lines: returnLines,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = GxFormatters.friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitVoid() async {
    if (!_canVoid) return;
    String? authorizerUserId;
    if (!widget.workspace.canManageInventory) {
      final approval = await PinOverrideDialog.requestManagerOverride(
        context: context,
        workspace: widget.workspace,
        entityType: 'pos_sale',
        entityId: widget.sale.id,
        reason: 'Void receipt ${widget.sale.receiptNo}',
      );
      if (approval == null || !mounted) return;
      authorizerUserId = approval.userId;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.workspace.posCartStore.voidSale(
        deviceId: widget.workspace.deviceId,
        sale: widget.sale,
        reason: _voidReasonCtrl.text.trim(),
        authorizerUserId: authorizerUserId,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = GxFormatters.friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColors = GenexyncStatusColors.of(context);
    final lines = widget.sale.lines;

    final valid = [
      for (var i = 0; i < lines.length; i++)
        () {
          final q = int.tryParse(_qtyCtrls[i]!.text.trim());
          final maxQ = _maxInputForLine(i);
          if (q == null || q < 0 || q > maxQ) return false;
          final prod = widget.productById[lines[i].productId];
          if (q > 0 && prod?.trackSerials == true) {
            final reqBase = _requiredSerialCountForReturn(i, q);
            if ((_returnSerials[i]?.length ?? 0) != reqBase) return false;
          }
          return true;
        }(),
    ].every((v) => v);

    final anyPositive = [
      for (var i = 0; i < lines.length; i++)
        (int.tryParse(_qtyCtrls[i]!.text.trim()) ?? 0) > 0,
    ].any((v) => v);

    return AlertDialog(
      title: Text('Return & Void (${widget.sale.receiptNo})'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 560),
        child: SingleChildScrollView(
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
              for (var i = 0; i < lines.length; i++)
                Builder(
                  builder: (context) {
                    final line = lines[i];
                    final prod = widget.productById[line.productId];
                    final prodName = prod?.name ?? line.productId;
                    final maxQ = _maxInputForLine(i);
                    final parsed = int.tryParse(_qtyCtrls[i]!.text.trim());
                    final rangeError =
                        (parsed == null || parsed < 0 || parsed > maxQ)
                        ? 'Enter 0 to $maxQ'
                        : null;
                    final reqSerials =
                        (parsed != null &&
                            parsed > 0 &&
                            prod?.trackSerials == true)
                        ? _requiredSerialCountForReturn(i, parsed)
                        : 0;
                    final pickedSerials = _returnSerials[i] ?? const <String>[];

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: NeumorphicSurface(
                        recessed: true,
                        borderRadius: AppTheme.controlRadius,
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(prodName, style: theme.textTheme.titleSmall),
                            const SizedBox(height: 2),
                            Text(
                              'Sold: ${line.inputQty} (${line.qtyBase} base) · Returned: ${line.returnedBase} base · Remaining: ${line.remainingReturnableBase} base',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                IconButton(
                                  tooltip: 'Decrease return qty',
                                  onPressed: (_busy || maxQ == 0)
                                      ? null
                                      : () => _stepQty(i, -1),
                                  icon: const Icon(
                                    Icons.remove_circle_outline,
                                    size: 20,
                                  ),
                                ),
                                Expanded(
                                  child: TextFormField(
                                    key: ValueKey('ret-qty-$i'),
                                    controller: _qtyCtrls[i],
                                    enabled: !_busy && maxQ > 0,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: InputDecoration(
                                      labelText: _usesBaseUnitFallback(line)
                                          ? 'Return Qty (base)'
                                          : 'Return Qty',
                                      errorText: rangeError,
                                    ),
                                    onChanged: (_) => setState(() {
                                      _returnSerials.remove(i);
                                      _error = null;
                                    }),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Increase return qty',
                                  onPressed: (_busy || maxQ == 0)
                                      ? null
                                      : () => _stepQty(i, 1),
                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                            SwitchListTile(
                              key: ValueKey('ret-dmg-$i'),
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Damaged -> Quarantine'),
                              value: _damaged[i] ?? false,
                              onChanged: (_busy || maxQ == 0)
                                  ? null
                                  : (v) => setState(() => _damaged[i] = v),
                            ),
                            if (prod?.trackSerials == true &&
                                reqSerials > 0) ...[
                              const SizedBox(height: 4),
                              OutlinedButton.icon(
                                key: ValueKey(
                                  'pos-return-serials-${line.productId}',
                                ),
                                onPressed: _busy
                                    ? null
                                    : () async {
                                        final pool =
                                            _soldSerials[i] ??
                                            const <InventorySerial>[];
                                        final picked =
                                            await SerialPickerDialog.show(
                                              context: context,
                                              product: prod!,
                                              requiredCount: reqSerials,
                                              entryMode: pool.isEmpty,
                                              initialSelected: pickedSerials,
                                              availableSerials: pool,
                                              titlePrefix: 'Return Serials',
                                            );
                                        if (picked != null && mounted) {
                                          setState(() {
                                            _returnSerials[i] = picked;
                                            _error = null;
                                          });
                                        }
                                      },
                                icon: const Icon(Icons.qr_code_2, size: 16),
                                label: Text(
                                  'Pick Serials (${pickedSerials.length}/$reqSerials)',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 4),
              Text('Refund Method', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Original Tender'),
                    selected: _refundMethod == 'original',
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _refundMethod = 'original'),
                  ),
                  ChoiceChip(
                    label: const Text('Cash'),
                    selected: _refundMethod == 'cash',
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _refundMethod = 'cash'),
                  ),
                  ChoiceChip(
                    label: const Text('Store Credit'),
                    selected: _refundMethod == 'store_credit',
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _refundMethod = 'store_credit'),
                  ),
                ],
              ),
              const Divider(height: 22),
              Text('Void Entire Receipt', style: theme.textTheme.titleSmall),
              const SizedBox(height: 6),
              Text(
                _canVoid
                    ? (widget.workspace.canManageInventory
                          ? 'Reverses stock and drawer cash for an unreturned completed sale.'
                          : 'Requires manager PIN override to void an unreturned completed sale.')
                    : 'Voiding requires an unreturned completed receipt.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const ValueKey('void-reason-input'),
                controller: _voidReasonCtrl,
                enabled: _canVoid && !_busy,
                decoration: const InputDecoration(
                  labelText: 'Void Reason (optional)',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const ValueKey('ret-void-receipt'),
                onPressed: (_canVoid && !_busy) ? _submitVoid : null,
                icon: const Icon(Icons.block_rounded, size: 16),
                label: const Text('Void Entire Receipt'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: (!_busy && valid && anyPositive) ? _submitReturn : null,
          child: Text(_busy ? 'Posting...' : 'Post Return'),
        ),
      ],
    );
  }
}
