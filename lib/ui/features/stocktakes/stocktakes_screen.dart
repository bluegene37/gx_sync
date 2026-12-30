// Gene - Dec, 25, 2026: Milestone 5 offline-capable Stocktakes / Cycle-Count screen
import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

class StocktakesScreen extends StatefulWidget {
  // Gene - Dec, 30, 2026: support parameterized sessionId and nodeId deep-link hydration
  const StocktakesScreen({
    super.key,
    required this.workspace,
    this.initialSessionId,
    this.initialNodeId,
  });

  final ActiveWorkspace workspace;
  final String? initialSessionId;
  final String? initialNodeId;

  @override
  State<StocktakesScreen> createState() => _StocktakesScreenState();
}

class _StocktakesScreenState extends State<StocktakesScreen> {
  String? _selectedNodeId;
  String? _highlightedSessionId;
  final GlobalKey _highlightedSessionKey = GlobalKey();
  final Map<String, int> _countedBaseByProduct = {};
  // Gene - Dec, 30, 2026: keep per-SKU controllers so HID wedge increments update visible counts
  final Map<String, TextEditingController> _countCtrls = {};
  final _barcodeCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _submitting = false;
  StreamSubscription<String>? _scanSub;

  @override
  void initState() {
    super.initState();
    _scanSub = widget.workspace.hidScanner.onScan.listen(_onWedgeScan);
    _applyRouteParams(isInit: true);
  }

  @override
  void didUpdateWidget(covariant StocktakesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSessionId != widget.initialSessionId ||
        oldWidget.initialNodeId != widget.initialNodeId) {
      _applyRouteParams(isInit: false);
    }
  }

  void _applyRouteParams({required bool isInit}) {
    final nodeId = widget.initialNodeId?.trim();
    final sessionId = widget.initialSessionId?.trim();
    final hasNode = nodeId != null && nodeId.isNotEmpty;
    final hasSession = sessionId != null && sessionId.isNotEmpty;
    if (!hasNode && !hasSession) return;

    if (isInit) {
      if (hasNode) _selectedNodeId = nodeId;
      _highlightedSessionId = hasSession ? sessionId : null;
    } else {
      setState(() {
        if (hasNode && nodeId != _selectedNodeId) {
          _selectedNodeId = nodeId;
          _countedBaseByProduct.clear();
          for (final c in _countCtrls.values) {
            c.clear();
          }
        }
        _highlightedSessionId = hasSession ? sessionId : null;
      });
    }

    if (hasSession) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _highlightedSessionKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 220),
          );
        }
      });
    }
  }

  bool get _isScreenActive {
    if (!mounted) return false;
    var offstage = false;
    context.visitAncestorElements((el) {
      if (el.widget is Offstage && (el.widget as Offstage).offstage) {
        offstage = true;
        return false;
      }
      return true;
    });
    return !offstage && (ModalRoute.of(context)?.isCurrent ?? true);
  }

  TextEditingController _controllerFor(String productId, int? counted) {
    final existing = _countCtrls[productId];
    if (existing != null) return existing;
    final ctrl = TextEditingController(text: counted?.toString() ?? '');
    _countCtrls[productId] = ctrl;
    return ctrl;
  }

  void _setProductCount(String productId, int? count) {
    if (count == null) {
      _countedBaseByProduct.remove(productId);
      _countCtrls[productId]?.text = '';
    } else {
      _countedBaseByProduct[productId] = count;
      _countCtrls[productId]?.text = '$count';
    }
  }

  Future<void> _onWedgeScan(String code) async {
    if (!_isScreenActive) return;
    final resolved = await widget.workspace.catalogStore.resolveBarcode(code);
    if (!mounted) return;
    if (_barcodeCtrl.text.trim() == code) {
      _barcodeCtrl.clear();
    }
    if (resolved == null) {
      _showSnack('Barcode "$code" not found.');
      return;
    }
    setState(() {
      final pid = resolved.product.id;
      final next =
          (_countedBaseByProduct[pid] ?? 0) + resolved.uom.multiplierToBase;
      _setProductCount(pid, next);
    });
    _showSnack(
      'Counted +${resolved.uom.multiplierToBase} ${resolved.product.baseUom} of ${resolved.product.name}.',
    );
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    for (final c in _countCtrls.values) {
      c.dispose();
    }
    _barcodeCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _scanIncrement() async {
    final code = _barcodeCtrl.text.trim();
    if (code.isEmpty) return;
    final resolved = await widget.workspace.catalogStore.resolveBarcode(code);
    if (!mounted) return;
    if (resolved == null) {
      _showSnack('Barcode "$code" not found.');
      return;
    }
    setState(() {
      final pid = resolved.product.id;
      final prev = _countedBaseByProduct[pid] ?? 0;
      _setProductCount(pid, prev + resolved.uom.multiplierToBase);
    });
    _barcodeCtrl.clear();
    _showSnack(
      'Counted +${resolved.uom.multiplierToBase} ${resolved.product.baseUom} of ${resolved.product.name}.',
    );
  }

  Future<void> _commitCount(
    String nodeId,
    Map<String, int> expectedByProduct,
  ) async {
    if (_countedBaseByProduct.isEmpty) {
      _showSnack('Enter or scan at least one counted SKU first.');
      return;
    }
    setState(() => _submitting = true);
    try {
      final ws = widget.workspace;
      final lines = [
        for (final entry in _countedBaseByProduct.entries)
          StocktakeCommitLinePayload(
            productId: entry.key,
            expectedBase: expectedByProduct[entry.key] ?? 0,
            countedBase: entry.value,
          ),
      ];
      final sessionNo = await ws.inventoryRepository.commitStocktake(
        orgId: ws.org.id,
        nodeId: nodeId,
        deviceId: ws.deviceId,
        lines: lines,
        notes: _notesCtrl.text,
      );
      if (!mounted) return;
      setState(() {
        _countedBaseByProduct.clear();
        for (final c in _countCtrls.values) {
          c.clear();
        }
        _notesCtrl.clear();
      });
      _showSnack('Committed stocktake $sessionNo.');
    } on OfflineModeDisabledException catch (e) {
      _showSnack(e.message);
    } catch (e) {
      _showSnack('Commit failed: ${GxFormatters.friendlyError(e)}');
    } finally {
      if (mounted) setState(() => _submitting = false);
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
        final nodes = ws.accessiblePhysicalNodes;
        final products = ws.catalogStore.products.value
            .where((p) => p.isActive)
            .toList();
        final productById = {for (final p in products) p.id: p};
        final nodeById = {
          for (final n in ws.nodeTreeStore.physicalNodes.value) n.id: n,
        };
        final currency = ws.settingsStore.currencySymbol.value;

        final activeNode =
            nodes.firstWhereOrNull((n) => n.id == _selectedNodeId) ??
            nodes.firstOrNull;

        final expectedByProduct = <String, int>{};
        if (activeNode != null) {
          for (final b in ws.inventoryStore.allBalances.value) {
            if (b.nodeId == activeNode.id) {
              expectedByProduct[b.productId] = b.effectiveOnHandBase;
            }
          }
        }

        var totalVarianceUnits = 0;
        var totalVarianceValueMinor = 0;
        for (final entry in _countedBaseByProduct.entries) {
          final exp = expectedByProduct[entry.key] ?? 0;
          final variance = entry.value - exp;
          totalVarianceUnits += variance.abs();
          final cost = productById[entry.key]?.costMinor ?? 0;
          totalVarianceValueMinor += variance * cost;
        }

        final sessions = ws.warehouseOpsStore.stocktakeSessions.value;
        final linesBySession =
            ws.warehouseOpsStore.stocktakeLinesBySessionId.value;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NeumorphicSurface(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                'Stocktakes & Cycle Counts',
                                style: theme.textTheme.titleLarge,
                              ),
                            ),
                            Text(
                              'Count physical inventory offline or online, review variances, and post atomic adjustments.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        if (activeNode != null)
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 260),
                            child: DropdownButtonFormField<String>(
                              key: const ValueKey('stocktake-node-dropdown'),
                              initialValue: activeNode.id,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Count Location',
                              ),
                              items: [
                                for (final n in nodes)
                                  DropdownMenuItem(
                                    value: n.id,
                                    child: Text(
                                      '${n.name} (${n.code})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (v) {
                                if (v != null && v != _selectedNodeId) {
                                  setState(() {
                                    _selectedNodeId = v;
                                    _countedBaseByProduct.clear();
                                    for (final c in _countCtrls.values) {
                                      c.clear();
                                    }
                                  });
                                }
                              },
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (!ws.canManageInventory)
                      Text(
                        'Only managers and admins can commit stocktake sessions.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: statusColors.warning,
                        ),
                      )
                    else if (activeNode == null)
                      Text(
                        'No accessible physical stock nodes found.',
                        style: theme.textTheme.bodySmall,
                      )
                    else ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              key: const ValueKey('stocktake-barcode-field'),
                              controller: _barcodeCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Scan Barcode to Increment Count',
                                hintText: 'e.g. 480000100024',
                                prefixIcon: Icon(
                                  Icons.qr_code_scanner_outlined,
                                  size: 18,
                                ),
                              ),
                              onSubmitted: (_) => _scanIncrement(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: _scanIncrement,
                            child: const Text('Add Scan'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      for (final prod in products)
                        Builder(
                          builder: (context) {
                            final expected = expectedByProduct[prod.id] ?? 0;
                            final counted = _countedBaseByProduct[prod.id];
                            final variance = counted == null
                                ? null
                                : counted - expected;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: NeumorphicSurface(
                                recessed: true,
                                borderRadius: AppTheme.controlRadius,
                                padding: const EdgeInsets.all(10),
                                child: Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 12,
                                  runSpacing: 8,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          prod.name,
                                          style: theme.textTheme.titleSmall,
                                        ),
                                        Text(
                                          '${prod.sku} · Expected: $expected ${prod.baseUom} · Cost: ${GxFormatters.formatMinor(prod.costMinor, symbol: currency)}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          width: 112,
                                          child: TextFormField(
                                            key: ValueKey(
                                              'stocktake-count-${prod.id}',
                                            ),
                                            controller: _controllerFor(
                                              prod.id,
                                              counted,
                                            ),
                                            keyboardType: TextInputType.number,
                                            inputFormatters: [
                                              FilteringTextInputFormatter
                                                  .digitsOnly,
                                            ],
                                            decoration: InputDecoration(
                                              labelText:
                                                  'Count (${prod.baseUom})',
                                              isDense: true,
                                            ),
                                            onChanged: (raw) {
                                              final trimmed = raw.trim();
                                              setState(() {
                                                if (trimmed.isEmpty) {
                                                  _countedBaseByProduct.remove(
                                                    prod.id,
                                                  );
                                                } else {
                                                  final v = int.tryParse(
                                                    trimmed,
                                                  );
                                                  if (v != null && v >= 0) {
                                                    _countedBaseByProduct[prod
                                                            .id] =
                                                        v;
                                                  }
                                                }
                                              });
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        if (variance != null)
                                          GenexyncStatusBadge(
                                            label: variance == 0
                                                ? 'Exact'
                                                : '${variance > 0 ? '+' : ''}$variance',
                                            color: variance == 0
                                                ? statusColors.synced
                                                : (variance < 0
                                                      ? statusColors.critical
                                                      : statusColors.warning),
                                          )
                                        else
                                          TextButton(
                                            onPressed: () => setState(
                                              () => _setProductCount(
                                                prod.id,
                                                expected,
                                              ),
                                            ),
                                            child: const Text('Match'),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _notesCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Cycle Count Notes (optional)',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          Text(
                            'Counted: ${_countedBaseByProduct.length} SKU(s) · Abs Variance: $totalVarianceUnits base · Cost Impact: ${GxFormatters.formatMinor(totalVarianceValueMinor, symbol: currency)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          FilledButton.icon(
                            key: const ValueKey('stocktake-commit-btn'),
                            onPressed:
                                (_countedBaseByProduct.isEmpty || _submitting)
                                ? null
                                : () => _commitCount(
                                    activeNode.id,
                                    expectedByProduct,
                                  ),
                            icon: const Icon(
                              Icons.fact_check_outlined,
                              size: 18,
                            ),
                            label: Text(
                              _submitting
                                  ? 'Committing...'
                                  : 'Commit Stocktake',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              NeumorphicSurface(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Recent Stocktake Sessions (${sessions.length})',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (sessions.isEmpty)
                      Text(
                        'No stocktakes committed yet.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      )
                    else
                      for (final st in sessions.take(15))
                        Builder(
                          builder: (context) {
                            final isHighlighted =
                                _highlightedSessionId == st.id;
                            return Padding(
                              key: isHighlighted
                                  ? _highlightedSessionKey
                                  : null,
                              padding: const EdgeInsets.only(bottom: 8),
                              child: NeumorphicSurface(
                                key: ValueKey('stocktake-session-${st.id}'),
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
                                  runSpacing: 6,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${st.sessionNo} · ${nodeById[st.nodeId]?.name ?? st.nodeId}',
                                          style: theme.textTheme.titleSmall,
                                        ),
                                        Text(
                                          '${(linesBySession[st.id] ?? const []).length} SKU(s) · ${st.startedAt.toLocal().toIso8601String().substring(0, 16).replaceFirst('T', ' ')}${st.notes.isNotEmpty ? ' · ${st.notes}' : ''}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                    GenexyncStatusBadge(
                                      label: st.status.label,
                                      color: statusColors.synced,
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
          ),
        );
      },
    );
  }
}
