import 'dart:async';

import 'package:collection/collection.dart';
// Gene - Dec, 25, 2026: import services for digits-only quantity inputs
import 'package:flutter/services.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/models/product_catalog.dart';
// Gene - Dec, 30, 2026: import serial models and picker dialog for serialized transfers
import 'package:genexync/core/models/serial_kit_models.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/stock_transfer.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/features/catalog/widgets/serial_and_bom_dialogs.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/models/stock_transfer.dart';
// import 'package:gx_sync/core/repositories/inventory_repository.dart';
// import 'package:gx_sync/core/state/workspace_session_store.dart';
// import 'package:gx_sync/ui/theme/app_theme.dart';
// import 'package:gx_sync/ui/widgets/formatters.dart';
// import 'package:gx_sync/ui/widgets/neumorphic_surface.dart';

class TransfersScreen extends StatefulWidget {
  // Gene - Dec, 30, 2026: support parameterized transferId and fromNodeId deep-link hydration
  const TransfersScreen({
    super.key,
    required this.workspace,
    this.initialTransferId,
    this.initialFromNodeId,
  });

  final ActiveWorkspace workspace;
  final String? initialTransferId;
  final String? initialFromNodeId;

  @override
  State<TransfersScreen> createState() => _TransfersScreenState();
}

class _TransfersScreenState extends State<TransfersScreen> {
  int _mode = 0; // 0 = 2-step In-Transit, 1 = Direct Internal Move
  String? _highlightedTransferId;
  String? _fromNodeFilter;
  final GlobalKey _highlightedTransferKey = GlobalKey();

  String? _directFromId;
  String? _directToId;
  String? _directProductId;
  String? _directUomId;
  final _directQtyCtrl = TextEditingController(text: '10');
  // Gene - Dec, 23, 2026: inline validation error for direct transfer quantity
  String? _directQtyError;
  // Gene - Dec, 30, 2026: track picked serial numbers for serialized direct moves
  List<String> _directSerials = const [];
  bool _submittingDirect = false;
  // Gene - Dec, 30, 2026: stage HID wedge scans into transfer lines
  final List<({Product product, ProductUom? uom, int inputQty})>
  _scannedTransferLines = [];
  StreamSubscription<String>? _scanSub;

  @override
  void initState() {
    super.initState();
    _scanSub = widget.workspace.hidScanner.onScan.listen(_onWedgeScan);
    _applyRouteParams(isInit: true);
  }

  @override
  void didUpdateWidget(covariant TransfersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTransferId != widget.initialTransferId ||
        oldWidget.initialFromNodeId != widget.initialFromNodeId) {
      _applyRouteParams(isInit: false);
    }
  }

  void _applyRouteParams({required bool isInit}) {
    final trfId = widget.initialTransferId?.trim();
    final fromId = widget.initialFromNodeId?.trim();
    final hasTrf = trfId != null && trfId.isNotEmpty;
    final hasFrom = fromId != null && fromId.isNotEmpty;
    if (!hasTrf && !hasFrom) return;

    if (hasTrf) {
      widget.workspace.transferStore.statusFilter.value = null;
    }

    if (isInit) {
      _mode = 0;
      _highlightedTransferId = hasTrf ? trfId : null;
      _fromNodeFilter = hasFrom ? fromId : null;
      if (hasFrom) _directFromId = fromId;
    } else {
      setState(() {
        _mode = 0;
        _highlightedTransferId = hasTrf ? trfId : null;
        _fromNodeFilter = hasFrom ? fromId : null;
        if (hasFrom) _directFromId = fromId;
      });
    }

    if (hasTrf) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _highlightedTransferKey.currentContext;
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

  Future<void> _onWedgeScan(String code) async {
    if (!_isScreenActive) return;
    final found = await widget.workspace.catalogStore.resolveBarcode(code);
    if (!mounted) return;
    if (found == null) {
      _showSnack('Barcode "$code" not found.');
      return;
    }
    setState(() {
      if (_mode == 1) {
        final sameSelection =
            _directProductId == found.product.id &&
            _directUomId == found.uom.id;
        _directProductId = found.product.id;
        _directUomId = found.uom.id;
        _directSerials = const [];
        final curQty = int.tryParse(_directQtyCtrl.text.trim()) ?? 0;
        _directQtyCtrl.text = sameSelection ? '${curQty + 1}' : '1';
      } else {
        final idx = _scannedTransferLines.indexWhere(
          (l) => l.product.id == found.product.id && l.uom?.id == found.uom.id,
        );
        if (idx >= 0) {
          final existing = _scannedTransferLines[idx];
          _scannedTransferLines[idx] = (
            product: existing.product,
            uom: existing.uom,
            inputQty: existing.inputQty + 1,
          );
        } else {
          _scannedTransferLines.add((
            product: found.product,
            uom: found.uom,
            inputQty: 1,
          ));
        }
      }
    });
    _showSnack(
      'Added ${found.product.name} (${found.uom.uomCode}) to transfer lines.',
    );
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    _directQtyCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // Gene - Dec, 25, 2026: filter dispatch source or request destination to accessible nodes
  Future<void> _openDispatchDialog(
    List<StockNode> nodes,
    List<StockNode> accessibleNodes,
    List<Product> products, {
    bool isRequest = false,
    List<({Product product, ProductUom? uom, int inputQty})> initialLines =
        const [],
  }) async {
    final fromOptions = isRequest ? nodes : accessibleNodes;
    final toPool = isRequest ? accessibleNodes : nodes;
    if (nodes.length < 2 ||
        fromOptions.isEmpty ||
        toPool.isEmpty ||
        products.isEmpty) {
      _showSnack('Need at least 2 accessible stock nodes and 1 product.');
      return;
    }

    var fromId = fromOptions.first.id;
    final initialToOptions = toPool.where((n) => n.id != fromId).toList();
    if (initialToOptions.isEmpty) {
      // Flip starting source so destination can land inside the accessible subtree.
      final altFrom = fromOptions.firstWhereOrNull(
        (n) => toPool.any((t) => t.id != n.id),
      );
      if (altFrom == null) {
        _showSnack('Need distinct source and destination nodes.');
        return;
      }
      fromId = altFrom.id;
    }
    var toId = toPool.firstWhere((n) => n.id != fromId).id;
    // Future<void> _openDispatchDialog(
    //   List<StockNode> nodes,
    //   List<Product> products, {
    //   bool isRequest = false,
    // }) async {
    //   if (nodes.length < 2 || products.isEmpty) {
    //     _showSnack('Need at least 2 stock nodes and 1 product.');
    //     return;
    //   }
    //   var fromId = nodes.first.id;
    //   var toId = nodes[1].id;
    var prodId = products.first.id;
    String? uomId;
    var qtyText = '1';
    var notesText = '';
    String? qtyError;
    // Gene - Dec, 30, 2026: hold picked serials for the active and staged transfer lines
    var currentSerials = <String>[];
    final staged =
        <
          ({
            String productId,
            String? uomId,
            int inputQty,
            String label,
            List<String> serialNos,
          })
        >[
          for (final l in initialLines)
            (
              productId: l.product.id,
              uomId: l.uom?.id,
              inputQty: l.inputQty,
              label:
                  '${l.product.name} · ${l.inputQty} ${l.uom?.uomCode ?? l.product.baseUom}',
              serialNos: const [],
            ),
        ];
    // final staged =
    //     <({String productId, String? uomId, int inputQty, String label})>[];
    final uomsByProduct = widget.workspace.catalogStore.uomsByProductId.value;
    final productById = {for (final p in products) p.id: p};

    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final uoms = uomsByProduct[prodId] ?? const <ProductUom>[];
          final activeUom =
              uoms.firstWhereOrNull((u) => u.id == uomId) ?? uoms.firstOrNull;
          uomId = activeUom?.id;

          return AlertDialog(
            title: Text(
              isRequest ? 'Request Stock Transfer' : 'Dispatch 2-Step Transfer',
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: fromId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'From Node (Source)',
                      ),
                      items: [
                        for (final n in fromOptions.where(
                          (f) => toPool.any((t) => t.id != f.id),
                        ))
                          DropdownMenuItem(
                            value: n.id,
                            child: Text(
                              '${n.name} (${n.code})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        setDialogState(() {
                          fromId = v;
                          currentSerials = <String>[];
                          if (toId == fromId) {
                            toId = toPool.firstWhere((n) => n.id != fromId).id;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: toId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'To Node (Destination)',
                      ),
                      items: [
                        for (final n in toPool.where((n) => n.id != fromId))
                          DropdownMenuItem(
                            value: n.id,
                            child: Text(
                              '${n.name} (${n.code})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) setDialogState(() => toId = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: prodId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Product'),
                      items: [
                        for (final p in products)
                          DropdownMenuItem(
                            value: p.id,
                            child: Text(
                              '${p.name} (${p.sku})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setDialogState(() {
                            prodId = v;
                            uomId = null;
                            currentSerials = <String>[];
                            qtyError = null;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    if (uoms.isNotEmpty) ...[
                      DropdownButtonFormField<String>(
                        key: ValueKey('trf-uom-$prodId'),
                        initialValue: activeUom?.id,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Unit / Pack',
                        ),
                        items: [
                          for (final u in uoms)
                            DropdownMenuItem(
                              value: u.id,
                              child: Text(
                                '${u.name} (x${u.multiplierToBase})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) => setDialogState(() => uomId = v),
                      ),
                      const SizedBox(height: 12),
                    ],
                    // Gene - Dec, 23, 2026: wrap qty field and Add Line button with inline error feedback
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.start,
                      children: [
                        SizedBox(
                          width: 240,
                          child: TextFormField(
                            initialValue: qtyText,
                            keyboardType: TextInputType.number,
                            // Gene - Dec, 25, 2026: digits-only transfer qty input
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onChanged: (v) {
                              qtyText = v;
                              if (qtyError != null) {
                                setDialogState(() => qtyError = null);
                              }
                            },
                            decoration: InputDecoration(
                              labelText:
                                  '${isRequest ? 'Request' : 'Dispatch'} Qty (${activeUom?.uomCode ?? 'pcs'})',
                              errorText: qtyError,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            final q = int.tryParse(qtyText.trim()) ?? 0;
                            if (q <= 0 || q > InventoryRepository.maxInputQty) {
                              setDialogState(
                                () => qtyError =
                                    'Enter a whole number between 1 and ${InventoryRepository.maxInputQty}.',
                              );
                              return;
                            }
                            if (staged.any((s) => s.productId == prodId)) {
                              setDialogState(
                                () => qtyError =
                                    'Product already added to this transfer.',
                              );
                              return;
                            }
                            final prod = productById[prodId];
                            final reqBase =
                                q * (activeUom?.multiplierToBase ?? 1);
                            // Gene - Dec, 30, 2026: check serial count before staging serialized dispatch line
                            if (!isRequest &&
                                (prod?.trackSerials ?? false) &&
                                currentSerials.length != reqBase) {
                              setDialogState(
                                () => qtyError =
                                    'Pick $reqBase serial number(s) before adding.',
                              );
                              return;
                            }
                            final prodName = prod?.name ?? prodId;
                            final uomCode = activeUom?.uomCode ?? 'pcs';
                            setDialogState(() {
                              qtyError = null;
                              staged.add((
                                productId: prodId,
                                uomId: activeUom?.id,
                                inputQty: q,
                                label:
                                    '$prodName · $q $uomCode${currentSerials.isNotEmpty ? ' (${currentSerials.length} SN)' : ''}',
                                serialNos: List<String>.of(currentSerials),
                              ));
                              currentSerials = <String>[];
                            });
                          },
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: const Text('Add Line'),
                        ),
                      ],
                    ),
                    // Gene - Dec, 30, 2026: serial picker button for serialized dispatch lines
                    if (!isRequest &&
                        (productById[prodId]?.trackSerials ?? false)) ...[
                      const SizedBox(height: 8),
                      Builder(
                        builder: (context) {
                          final prod = productById[prodId]!;
                          final q = int.tryParse(qtyText.trim()) ?? 0;
                          final reqBase =
                              q * (activeUom?.multiplierToBase ?? 1);
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                              key: ValueKey('trf-dispatch-serials-$prodId'),
                              onPressed: reqBase <= 0
                                  ? null
                                  : () async {
                                      final avail = await widget
                                          .workspace
                                          .db
                                          .serialKitDao
                                          .getSerialsForProductAtNode(
                                            widget.workspace.org.id,
                                            prodId,
                                            fromId,
                                          );
                                      if (!context.mounted) return;
                                      final picked =
                                          await SerialPickerDialog.show(
                                            context: context,
                                            product: prod,
                                            requiredCount: reqBase,
                                            entryMode: false,
                                            initialSelected: currentSerials,
                                            availableSerials: avail,
                                            titlePrefix: 'Dispatch Serials',
                                          );
                                      if (picked != null) {
                                        setDialogState(() {
                                          currentSerials = picked;
                                          qtyError = null;
                                        });
                                      }
                                    },
                              icon: const Icon(Icons.qr_code_2, size: 16),
                              label: Text(
                                'Serials (${currentSerials.length}/$reqBase)',
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                    if (staged.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      NeumorphicSurface(
                        recessed: true,
                        borderRadius: AppTheme.controlRadius,
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Lines (${staged.length})',
                              style: Theme.of(context).textTheme.labelMedium,
                            ),
                            for (var i = 0; i < staged.length; i++)
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      staged[i].label,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Remove ${staged[i].label}',
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                    onPressed: () => setDialogState(
                                      () => staged.removeAt(i),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: notesText,
                      onChanged: (v) => notesText = v,
                      decoration: const InputDecoration(
                        labelText: 'Shipment Notes (optional)',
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
                onPressed: () {
                  if (staged.isEmpty) {
                    final q = int.tryParse(qtyText.trim()) ?? 0;
                    if (q <= 0 || q > InventoryRepository.maxInputQty) {
                      setDialogState(
                        () => qtyError =
                            'Enter a whole number between 1 and ${InventoryRepository.maxInputQty}.',
                      );
                      return;
                    }
                    // Gene - Dec, 30, 2026: enforce serial count on single-line serialized dispatch
                    final prod = productById[prodId];
                    final reqBase = q * (activeUom?.multiplierToBase ?? 1);
                    if (!isRequest &&
                        (prod?.trackSerials ?? false) &&
                        currentSerials.length != reqBase) {
                      setDialogState(
                        () => qtyError =
                            'Pick $reqBase serial number(s) to dispatch.',
                      );
                      return;
                    }
                  }
                  Navigator.of(context).pop(true);
                },
                child: Text(
                  isRequest ? 'Submit Request' : 'Dispatch to In-Transit',
                ),
              ),
            ],
          );
        },
      ),
    );

    if (submitted != true) return;
    final notes = notesText.trim();
    final linesToSend = <MovementLineInput>[];
    if (staged.isNotEmpty) {
      for (final s in staged) {
        linesToSend.add(
          MovementLineInput(
            productId: s.productId,
            uomId: s.uomId,
            inputQty: s.inputQty,
            serialNos: s.serialNos,
          ),
        );
      }
    } else {
      final qty = int.tryParse(qtyText.trim()) ?? 0;
      if (qty <= 0) {
        _showSnack('Enter a positive quantity.');
        return;
      }
      linesToSend.add(
        MovementLineInput(
          productId: prodId,
          uomId: uomId,
          inputQty: qty,
          serialNos: isRequest ? const [] : currentSerials,
        ),
      );
    }

    try {
      if (isRequest) {
        final trf = await widget.workspace.inventoryRepository.requestTransfer(
          orgId: widget.workspace.org.id,
          fromNodeId: fromId,
          toNodeId: toId,
          deviceId: widget.workspace.deviceId,
          notes: notes.isEmpty ? null : notes,
          lines: linesToSend,
        );
        _showSnack('Submitted request ${trf.transferNo}.');
      } else {
        final transfer = await widget.workspace.inventoryRepository
            .dispatchTransfer(
              orgId: widget.workspace.org.id,
              fromNodeId: fromId,
              toNodeId: toId,
              deviceId: widget.workspace.deviceId,
              notes: notes.isEmpty ? null : notes,
              lines: linesToSend,
            );
        _showSnack('Dispatched ${transfer.transferNo} to In-Transit.');
      }
    } on OfflineModeDisabledException catch (e) {
      _showSnack(e.message);
    } on RemoteWriteRejectedException catch (e) {
      _showSnack('Transfer rejected: ${GxFormatters.friendlyError(e)}');
    } catch (e) {
      _showSnack('Transfer failed: ${GxFormatters.friendlyError(e)}');
    }
  }

  Future<void> _dispatchRequestedTransfer(StockTransfer transfer) async {
    final lines = await widget.workspace.transferStore.getLines(transfer.id);
    if (!mounted) return;
    if (lines.isEmpty) {
      _showSnack('No requested lines on ${transfer.transferNo}.');
      return;
    }
    // Gene - Dec, 30, 2026: prompt serial selection when dispatching a requested transfer with serialized items
    final productById = {
      for (final p in widget.workspace.catalogStore.products.value) p.id: p,
    };
    final dispatchLines = <MovementLineInput>[];
    for (final l in lines) {
      final prod = productById[l.productId];
      var serials = const <String>[];
      if (prod != null && prod.trackSerials) {
        final avail = await widget.workspace.db.serialKitDao
            .getSerialsForProductAtNode(
              widget.workspace.org.id,
              l.productId,
              transfer.fromNodeId,
            );
        if (!mounted) return;
        final picked = await SerialPickerDialog.show(
          context: context,
          product: prod,
          requiredCount: l.requestedBase,
          entryMode: false,
          availableSerials: avail,
          titlePrefix: 'Dispatch Request Serials',
        );
        if (picked == null) return;
        serials = picked;
      }
      dispatchLines.add(
        MovementLineInput(
          productId: l.productId,
          inputQty: l.requestedBase,
          serialNos: serials,
        ),
      );
    }
    try {
      await widget.workspace.inventoryRepository.dispatchTransfer(
        orgId: widget.workspace.org.id,
        transferId: transfer.id,
        transferNo: transfer.transferNo,
        fromNodeId: transfer.fromNodeId,
        toNodeId: transfer.toNodeId,
        notes: transfer.notes,
        deviceId: widget.workspace.deviceId,
        lines: dispatchLines,
      );
      _showSnack('Dispatched ${transfer.transferNo} to In-Transit.');
    } on OfflineModeDisabledException catch (e) {
      _showSnack(e.message);
    } on RemoteWriteRejectedException catch (e) {
      _showSnack('Dispatch rejected: ${GxFormatters.friendlyError(e)}');
    } catch (e) {
      _showSnack('Dispatch failed: ${GxFormatters.friendlyError(e)}');
    }
  }

  Future<void> _cancelTransfer(StockTransfer transfer) async {
    try {
      await widget.workspace.inventoryRepository.cancelTransfer(
        orgId: widget.workspace.org.id,
        transferId: transfer.id,
        deviceId: widget.workspace.deviceId,
        reason: 'Cancelled by manager',
      );
      _showSnack('Cancelled ${transfer.transferNo}.');
    } on OfflineModeDisabledException catch (e) {
      _showSnack(e.message);
    } on RemoteWriteRejectedException catch (e) {
      _showSnack('Cancel rejected: ${GxFormatters.friendlyError(e)}');
    } catch (e) {
      _showSnack('Cancel failed: ${GxFormatters.friendlyError(e)}');
    }
  }

  // Gene - Dec, 20, 2026: validate all receive/damaged lines before building AlertDialog.actions
  Future<void> _openReceiveVerifyDialog(
    StockTransfer transfer,
    Map<String, Product> productById,
  ) async {
    final lines = await widget.workspace.transferStore.getLines(transfer.id);
    if (!mounted) return;
    if (lines.isEmpty) {
      _showSnack('No transfer lines found for ${transfer.transferNo}.');
      return;
    }

    final receivedText = {
      for (final l in lines) l.productId: '${l.dispatchedBase}',
    };
    final damagedText = {for (final l in lines) l.productId: '0'};
    // Gene - Dec, 30, 2026: load in-transit serials and track received vs damaged serial picks
    final availableSerialsByProduct = <String, List<InventorySerial>>{};
    final receivedSerials = <String, List<String>>{
      for (final l in lines) l.productId: <String>[],
    };
    final damagedSerials = <String, List<String>>{
      for (final l in lines) l.productId: <String>[],
    };
    for (final l in lines) {
      if (productById[l.productId]?.trackSerials == true) {
        final dbSerials = await widget.workspace.db.serialKitDao
            .getInTransitSerialsForProduct(
              widget.workspace.org.id,
              l.productId,
            );
        final bySn = <String, InventorySerial>{
          for (final s in dbSerials) s.serialNo: s,
        };
        final now = DateTime.now();
        for (final sn in l.serialNos) {
          bySn.putIfAbsent(
            sn,
            () => InventorySerial(
              id: sn,
              orgId: widget.workspace.org.id,
              productId: l.productId,
              serialNo: sn,
              status: SerialStatus.inTransit,
              updatedAt: now,
            ),
          );
        }
        availableSerialsByProduct[l.productId] = bySn.values.toList();
      }
    }
    if (!mounted) return;

    bool isLineValid(StockTransferLine line) {
      final rec = int.tryParse(receivedText[line.productId]!.trim());
      final dmg = int.tryParse(damagedText[line.productId]!.trim());
      if (rec == null ||
          dmg == null ||
          rec < 0 ||
          dmg < 0 ||
          (rec + dmg) > line.dispatchedBase) {
        return false;
      }
      if (productById[line.productId]?.trackSerials == true) {
        final recvSn = receivedSerials[line.productId] ?? const [];
        final dmgSn = damagedSerials[line.productId] ?? const [];
        if (recvSn.length != rec || dmgSn.length != dmg) return false;
        if (recvSn.toSet().intersection(dmgSn.toSet()).isNotEmpty) return false;
      }
      return true;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final statusColors = GenexyncStatusColors.of(context);
          final allValid = lines.every(isLineValid);

          return AlertDialog(
            title: Text('Receive & Verify ${transfer.transferNo}'),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final line in lines) ...[
                      Builder(
                        builder: (context) {
                          final prod = productById[line.productId];
                          final rec =
                              int.tryParse(
                                receivedText[line.productId]!.trim(),
                              ) ??
                              -1;
                          final dmg =
                              int.tryParse(
                                damagedText[line.productId]!.trim(),
                              ) ??
                              -1;
                          final lineValid = isLineValid(line);
                          final shortage = lineValid
                              ? line.dispatchedBase - rec - dmg
                              : 0;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: NeumorphicSurface(
                              recessed: true,
                              borderRadius: AppTheme.controlRadius,
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${prod?.name ?? line.productId} · Dispatched: ${line.dispatchedBase} ${prod?.baseUom ?? 'pcs'}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          key: ValueKey(
                                            'recv-${line.productId}',
                                          ),
                                          initialValue:
                                              receivedText[line.productId],
                                          keyboardType: TextInputType.number,
                                          // Gene - Dec, 25, 2026: digits-only inputs and shorter Damaged label so mobile fits
                                          inputFormatters: [
                                            FilteringTextInputFormatter
                                                .digitsOnly,
                                          ],
                                          decoration: InputDecoration(
                                            labelText: 'Good Received',
                                            errorText:
                                                (rec < 0 ||
                                                    (dmg >= 0 &&
                                                        rec + dmg >
                                                            line.dispatchedBase))
                                                ? 'Max ${line.dispatchedBase}'
                                                : null,
                                          ),
                                          onChanged: (v) => setDialogState(() {
                                            receivedText[line.productId] = v;
                                          }),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: TextFormField(
                                          key: ValueKey(
                                            'dmg-${line.productId}',
                                          ),
                                          initialValue:
                                              damagedText[line.productId],
                                          keyboardType: TextInputType.number,
                                          inputFormatters: [
                                            FilteringTextInputFormatter
                                                .digitsOnly,
                                          ],
                                          decoration: InputDecoration(
                                            labelText: 'Damaged Qty',
                                            // labelText: 'Damaged (Quarantine)',
                                            errorText:
                                                (dmg < 0 ||
                                                    (rec >= 0 &&
                                                        rec + dmg >
                                                            line.dispatchedBase))
                                                ? 'Max ${line.dispatchedBase}'
                                                : null,
                                          ),
                                          onChanged: (v) => setDialogState(() {
                                            damagedText[line.productId] = v;
                                          }),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  if (!lineValid)
                                    Text(
                                      (prod?.trackSerials ?? false)
                                          ? 'Pick exact received/damaged serials totaling at most ${line.dispatchedBase}.'
                                          : 'Enter whole numbers >= 0 totaling at most ${line.dispatchedBase}.',
                                      style: TextStyle(
                                        color: statusColors.critical,
                                        fontSize: 12,
                                      ),
                                    )
                                  else
                                    Wrap(
                                      spacing: 8,
                                      children: [
                                        GenexyncStatusBadge(
                                          label: 'Shortage: $shortage',
                                          color: shortage > 0
                                              ? statusColors.critical
                                              : statusColors.synced,
                                        ),
                                        if (dmg > 0)
                                          GenexyncStatusBadge(
                                            label: 'Quarantine: $dmg',
                                            color: statusColors.warning,
                                          ),
                                      ],
                                    ),
                                  // Gene - Dec, 30, 2026: pick good and damaged in-transit serials on serialized transfer lines
                                  if (prod?.trackSerials == true) ...[
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        OutlinedButton.icon(
                                          key: ValueKey(
                                            'trf-recv-serials-${line.productId}',
                                          ),
                                          onPressed: rec <= 0
                                              ? null
                                              : () async {
                                                  final dmgSet =
                                                      (damagedSerials[line
                                                                  .productId] ??
                                                              const [])
                                                          .toSet();
                                                  final pool =
                                                      (availableSerialsByProduct[line
                                                                  .productId] ??
                                                              const [])
                                                          .where(
                                                            (s) => !dmgSet
                                                                .contains(
                                                                  s.serialNo,
                                                                ),
                                                          )
                                                          .toList();
                                                  final picked =
                                                      await SerialPickerDialog.show(
                                                        context: context,
                                                        product: prod!,
                                                        requiredCount: rec,
                                                        entryMode: pool.isEmpty,
                                                        initialSelected:
                                                            receivedSerials[line
                                                                .productId] ??
                                                            const [],
                                                        availableSerials: pool,
                                                        titlePrefix: 'Good Received Serials',
                                                      );
                                                  if (picked != null) {
                                                    setDialogState(() {
                                                      receivedSerials[line
                                                              .productId] =
                                                          picked;
                                                    });
                                                  }
                                                },
                                          icon: const Icon(
                                            Icons.qr_code_2,
                                            size: 15,
                                          ),
                                          label: Text(
                                            'Good Serials (${receivedSerials[line.productId]!.length}/${rec < 0 ? 0 : rec})',
                                          ),
                                        ),
                                        OutlinedButton.icon(
                                          key: ValueKey(
                                            'trf-dmg-serials-${line.productId}',
                                          ),
                                          onPressed: dmg <= 0
                                              ? null
                                              : () async {
                                                  final recSet =
                                                      (receivedSerials[line
                                                                  .productId] ??
                                                              const [])
                                                          .toSet();
                                                  final pool =
                                                      (availableSerialsByProduct[line
                                                                  .productId] ??
                                                              const [])
                                                          .where(
                                                            (s) => !recSet
                                                                .contains(
                                                                  s.serialNo,
                                                                ),
                                                          )
                                                          .toList();
                                                  final picked =
                                                      await SerialPickerDialog.show(
                                                        context: context,
                                                        product: prod!,
                                                        requiredCount: dmg,
                                                        entryMode: pool.isEmpty,
                                                        initialSelected:
                                                            damagedSerials[line
                                                                .productId] ??
                                                            const [],
                                                        availableSerials: pool,
                                                        titlePrefix:
                                                            'Damaged Serials',
                                                      );
                                                  if (picked != null) {
                                                    setDialogState(() {
                                                      damagedSerials[line
                                                              .productId] =
                                                          picked;
                                                    });
                                                  }
                                                },
                                          icon: const Icon(
                                            Icons.report_problem_outlined,
                                            size: 15,
                                          ),
                                          label: Text(
                                            'Damaged Serials (${damagedSerials[line.productId]!.length}/${dmg < 0 ? 0 : dmg})',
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
                onPressed: allValid
                    ? () => Navigator.of(context).pop(true)
                    : null,
                child: const Text('Confirm Receipt'),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed != true) return;
    final inputs = <TransferReceiveLineInput>[];
    for (final line in lines) {
      final rec = int.tryParse(receivedText[line.productId]!.trim());
      final dmg = int.tryParse(damagedText[line.productId]!.trim());
      if (rec == null ||
          dmg == null ||
          rec < 0 ||
          dmg < 0 ||
          (rec + dmg) > line.dispatchedBase) {
        _showSnack('Invalid receive quantities. Please try again.');
        return;
      }
      inputs.add(
        TransferReceiveLineInput(
          productId: line.productId,
          receivedBase: rec,
          damagedBase: dmg,
          serialNos: receivedSerials[line.productId] ?? const [],
          damagedSerialNos: damagedSerials[line.productId] ?? const [],
        ),
      );
    }

    try {
      await widget.workspace.inventoryRepository.receiveTransfer(
        orgId: widget.workspace.org.id,
        transferId: transfer.id,
        toNodeId: transfer.toNodeId,
        lines: inputs,
        deviceId: widget.workspace.deviceId,
      );
      _showSnack('Transfer ${transfer.transferNo} verified and received.');
    } on OfflineModeDisabledException catch (e) {
      _showSnack(e.message);
    } on RemoteWriteRejectedException catch (e) {
      _showSnack('Receive rejected: ${GxFormatters.friendlyError(e)}');
    } catch (e) {
      _showSnack('Receive failed: ${GxFormatters.friendlyError(e)}');
    }
  }

  Future<void> _submitDirectMove(
    String fromId,
    String toId,
    Product product,
    ProductUom? uom,
  ) async {
    final qty = int.tryParse(_directQtyCtrl.text.trim()) ?? 0;
    // Gene - Dec, 25, 2026: enforce upper bound on direct transfer quantity
    if (qty <= 0 || qty > InventoryRepository.maxInputQty) {
      setState(
        () => _directQtyError =
            'Enter a whole number between 1 and ${InventoryRepository.maxInputQty}.',
      );
      return;
    }
    final base = qty * (uom?.multiplierToBase ?? 1);
    // Gene - Dec, 30, 2026: require serial picks matching base qty on serialized direct moves
    if (product.trackSerials && _directSerials.length != base) {
      setState(
        () => _directQtyError = 'Pick $base serial number(s) before moving.',
      );
      return;
    }
    // if (qty <= 0) {
    //   setState(() => _directQtyError = 'Enter a whole number greater than 0.');
    //   return;
    // }
    setState(() {
      _directQtyError = null;
      _submittingDirect = true;
    });
    try {
      await widget.workspace.inventoryRepository.directTransfer(
        orgId: widget.workspace.org.id,
        fromNodeId: fromId,
        toNodeId: toId,
        deviceId: widget.workspace.deviceId,
        lines: [
          MovementLineInput(
            productId: product.id,
            uomId: uom?.id,
            inputQty: qty,
            serialNos: product.trackSerials ? _directSerials : const [],
          ),
        ],
      );
      if (mounted) setState(() => _directSerials = const []);
      _showSnack('Moved $base base units directly.');
    } on OfflineModeDisabledException catch (e) {
      _showSnack(e.message);
    } on RemoteWriteRejectedException catch (e) {
      _showSnack('Move rejected: ${GxFormatters.friendlyError(e)}');
    } catch (e) {
      _showSnack('Move failed: ${GxFormatters.friendlyError(e)}');
    } finally {
      if (mounted) setState(() => _submittingDirect = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Gene - Dec, 8, 2026: rename GxStatusColors to GenexyncStatusColors
    final statusColors = GenexyncStatusColors.of(context);
    // final statusColors = GxStatusColors.of(context);
    final ws = widget.workspace;

    return SignalBuilder(
      builder: (context) {
        final nodes = ws.nodeTreeStore.physicalNodes.value;
        final accessibleNodes = ws.accessiblePhysicalNodes;
        final products = ws.catalogStore.products.value;
        final allFilteredTransfers = ws.transferStore.filteredTransfers.value;
        final transfers = _fromNodeFilter == null
            ? allFilteredTransfers
            : allFilteredTransfers
                  .where((t) => t.fromNodeId == _fromNodeFilter)
                  .toList();
        final linesByTransfer = ws.transferStore.linesByTransferId.value;
        final filter = ws.transferStore.statusFilter.value;
        final nodeById = {for (final n in nodes) n.id: n};
        final productById = {for (final p in products) p.id: p};
        // Gene - Dec, 25, 2026: use compact segment labels on narrow mobile widths so buttons don't clip
        final isCompact = MediaQuery.sizeOf(context).width < 480;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SegmentedButton<int>(
                        showSelectedIcon: !isCompact,
                        segments: [
                          ButtonSegment(
                            value: 0,
                            label: Text(
                              isCompact ? '2-Step' : '2-Step Transfers',
                            ),
                            icon: isCompact
                                ? null
                                : const Icon(
                                    Icons.local_shipping_outlined,
                                    size: 16,
                                  ),
                          ),
                          ButtonSegment(
                            value: 1,
                            label: Text(
                              isCompact
                                  ? 'Direct Move'
                                  : 'Direct Internal Move',
                            ),
                            icon: isCompact
                                ? null
                                : const Icon(
                                    Icons.swap_horiz_rounded,
                                    size: 16,
                                  ),
                          ),
                        ],
                        selected: {_mode},
                        onSelectionChanged: (sel) =>
                            setState(() => _mode = sel.first),
                      ),
                      if (_mode == 0)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed:
                                  (ws.canManageInventory &&
                                      accessibleNodes.isNotEmpty)
                                  ? () => _openDispatchDialog(
                                      nodes,
                                      accessibleNodes,
                                      products,
                                      isRequest: true,
                                    )
                                  : null,
                              icon: const Icon(
                                Icons.assignment_outlined,
                                size: 17,
                              ),
                              label: const Text('Request Transfer'),
                            ),
                            FilledButton.icon(
                              onPressed:
                                  (ws.canManageInventory &&
                                      accessibleNodes.isNotEmpty)
                                  ? () => _openDispatchDialog(
                                      nodes,
                                      accessibleNodes,
                                      products,
                                    )
                                  : null,
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Dispatch Transfer'),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_mode == 0) ...[
                    if (_scannedTransferLines.isNotEmpty) ...[
                      NeumorphicSurface(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                Text(
                                  'Scanned Transfer Lines (${_scannedTransferLines.length})',
                                  style: theme.textTheme.titleSmall,
                                ),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    TextButton(
                                      onPressed: () => setState(
                                        () => _scannedTransferLines.clear(),
                                      ),
                                      child: const Text('Clear'),
                                    ),
                                    FilledButton.icon(
                                      onPressed: ws.canManageInventory
                                          ? () async {
                                              final snapshot = List.of(
                                                _scannedTransferLines,
                                              );
                                              await _openDispatchDialog(
                                                nodes,
                                                accessibleNodes,
                                                products,
                                                initialLines: snapshot,
                                              );
                                            }
                                          : null,
                                      icon: const Icon(
                                        Icons.local_shipping_outlined,
                                        size: 16,
                                      ),
                                      label: const Text('Dispatch Scanned'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            for (final l in _scannedTransferLines)
                              Text(
                                '${l.product.name} · ${l.inputQty} ${l.uom?.uomCode ?? l.product.baseUom}',
                                style: theme.textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in <(TransferStatus?, String)>[
                          (null, 'All'),
                          (TransferStatus.requested, 'Requested'),
                          (TransferStatus.dispatched, 'In Transit'),
                          (TransferStatus.received, 'Received'),
                          (
                            TransferStatus.partiallyReceived,
                            'Partial / Variance',
                          ),
                          (TransferStatus.cancelled, 'Cancelled'),
                        ])
                          ChoiceChip(
                            label: Text(entry.$2),
                            selected: filter == entry.$1,
                            onSelected: (_) =>
                                ws.transferStore.statusFilter.value = entry.$1,
                          ),
                        if (_fromNodeFilter != null)
                          InputChip(
                            label: Text(
                              'From: ${nodeById[_fromNodeFilter]?.name ?? _fromNodeFilter}',
                            ),
                            onDeleted: () =>
                                setState(() => _fromNodeFilter = null),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (transfers.isEmpty)
                      NeumorphicSurface(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'No transfers match this filter.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      for (final trf in transfers)
                        Builder(
                          builder: (context) {
                            final isHighlighted =
                                _highlightedTransferId == trf.id;
                            return Padding(
                              key: isHighlighted
                                  ? _highlightedTransferKey
                                  : null,
                              padding: const EdgeInsets.only(bottom: 12),
                              child: NeumorphicSurface(
                                key: ValueKey('transfer-card-${trf.id}'),
                                borderColor: isHighlighted
                                    ? scheme.primary
                                    : null,
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 10,
                                      runSpacing: 8,
                                      children: [
                                        Text(
                                          trf.transferNo,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                                fontFamily: 'monospace',
                                              ),
                                        ),
                                        GenexyncStatusBadge(
                                          label:
                                              GxFormatters.transferStatusLabel(
                                                trf.status,
                                              ),
                                          color: switch (trf.status) {
                                            TransferStatus.requested =>
                                              scheme.primary,
                                            TransferStatus.dispatched =>
                                              statusColors.warning,
                                            TransferStatus.received =>
                                              statusColors.synced,
                                            TransferStatus.partiallyReceived =>
                                              statusColors.critical,
                                            _ => scheme.onSurfaceVariant,
                                          },
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Semantics(
                                      label:
                                          'From ${nodeById[trf.fromNodeId]?.name ?? trf.fromNodeId} to ${nodeById[trf.toNodeId]?.name ?? trf.toNodeId}',
                                      excludeSemantics: true,
                                      child: Text(
                                        '${nodeById[trf.fromNodeId]?.name ?? trf.fromNodeId}  ->  ${nodeById[trf.toNodeId]?.name ?? trf.toNodeId}',
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                    if (trf.notes != null &&
                                        trf.notes!.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        trf.notes!,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                    // Gene - Dec, 20, 2026: show line items directly on each transfer card
                                    if ((linesByTransfer[trf.id] ?? const [])
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      SizedBox(
                                        width: double.infinity,
                                        child: NeumorphicSurface(
                                          recessed: true,
                                          borderRadius: AppTheme.controlRadius,
                                          padding: const EdgeInsets.all(10),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              for (final line
                                                  in linesByTransfer[trf.id]!)
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                        bottom: 4,
                                                      ),
                                                  child: Wrap(
                                                    spacing: 8,
                                                    runSpacing: 4,
                                                    children: [
                                                      Text(
                                                        productById[line
                                                                    .productId]
                                                                ?.name ??
                                                            line.productId,
                                                        style: theme
                                                            .textTheme
                                                            .bodySmall
                                                            ?.copyWith(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                            ),
                                                      ),
                                                      Semantics(
                                                        label:
                                                            trf.status ==
                                                                TransferStatus
                                                                    .requested
                                                            ? 'Requested ${line.requestedBase}'
                                                            : 'Dispatched ${line.dispatchedBase}, Received ${line.receivedBase}'
                                                                  '${line.damagedBase > 0 ? ', Damaged ${line.damagedBase}' : ''}'
                                                                  '${(trf.status == TransferStatus.partiallyReceived && line.shortageBase > 0) ? ', Shortage ${line.shortageBase}' : ''}',
                                                        excludeSemantics: true,
                                                        child: Text(
                                                          trf.status ==
                                                                  TransferStatus
                                                                      .requested
                                                              ? 'Req: ${line.requestedBase}'
                                                              : 'Disp: ${line.dispatchedBase} · Recv: ${line.receivedBase}'
                                                                    '${line.damagedBase > 0 ? ' · Dmg: ${line.damagedBase}' : ''}'
                                                                    '${(trf.status == TransferStatus.partiallyReceived && line.shortageBase > 0) ? ' · Short: ${line.shortageBase}' : ''}',
                                                          style: theme
                                                              .textTheme
                                                              .labelSmall
                                                              ?.copyWith(
                                                                color: scheme
                                                                    .onSurfaceVariant,
                                                                fontFeatures:
                                                                    const [
                                                                      FontFeature.tabularFigures(),
                                                                    ],
                                                              ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                    // Gene - Dec, 25, 2026: gate transfer actions by node scope and include transfer number in semantics
                                    if (trf.status ==
                                            TransferStatus.requested &&
                                        ws.canManageInventory) ...[
                                      const SizedBox(height: 12),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          FilledButton.icon(
                                            onPressed:
                                                ws.canAccessNode(trf.fromNodeId)
                                                ? () =>
                                                      _dispatchRequestedTransfer(
                                                        trf,
                                                      )
                                                : null,
                                            icon: const Icon(
                                              Icons.local_shipping_outlined,
                                              size: 16,
                                            ),
                                            label: Semantics(
                                              label:
                                                  'Dispatch request ${trf.transferNo}',
                                              excludeSemantics: true,
                                              child: const Text(
                                                'Dispatch Request',
                                              ),
                                            ),
                                          ),
                                          OutlinedButton(
                                            onPressed:
                                                (ws.canAccessNode(
                                                      trf.fromNodeId,
                                                    ) ||
                                                    ws.canAccessNode(
                                                      trf.toNodeId,
                                                    ))
                                                ? () => _cancelTransfer(trf)
                                                : null,
                                            child: Semantics(
                                              label:
                                                  'Cancel transfer ${trf.transferNo}',
                                              excludeSemantics: true,
                                              child: const Text('Cancel'),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    if (trf.status ==
                                        TransferStatus.dispatched) ...[
                                      const SizedBox(height: 12),
                                      FilledButton.icon(
                                        onPressed:
                                            (ws.canManageInventory &&
                                                ws.canAccessNode(trf.toNodeId))
                                            ? () => _openReceiveVerifyDialog(
                                                trf,
                                                productById,
                                              )
                                            : null,
                                        icon: const Icon(
                                          Icons.inventory_outlined,
                                          size: 16,
                                        ),
                                        label: Semantics(
                                          label:
                                              'Receive and verify ${trf.transferNo}',
                                          excludeSemantics: true,
                                          child: const Text('Receive & Verify'),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                  ] else
                    _buildDirectMoveCard(context, accessibleNodes, products),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDirectMoveCard(
    BuildContext context,
    List<StockNode> nodes,
    List<Product> products,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (nodes.length < 2 || products.isEmpty) {
      return const NeumorphicSurface(
        child: Text('Need at least 2 stock nodes and 1 product.'),
      );
    }

    final fromId = nodes.any((n) => n.id == _directFromId)
        ? _directFromId!
        : nodes.first.id;
    final destOptions = nodes.where((n) => n.id != fromId).toList();
    final toId = destOptions.any((n) => n.id == _directToId)
        ? _directToId!
        : destOptions.first.id;
    final prodId = products.any((p) => p.id == _directProductId)
        ? _directProductId!
        : products.first.id;

    return NeumorphicSurface(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Direct Internal Move (Single-Step)',
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Move stock immediately between in-building nodes (e.g. Backroom -> Retail Floor, or Retail Floor -> Dedicated POS Station).',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          // Gene - Dec, 6, 2026: expand direct-move dropdowns for mobile width safety
          DropdownButtonFormField<String>(
            initialValue: fromId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'From Node'),
            items: [
              for (final n in nodes)
                DropdownMenuItem(
                  value: n.id,
                  child: Text(
                    '${n.name} (${GxFormatters.nodeTypeLabel(n.nodeType)})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => setState(() {
              _directFromId = v;
              _directSerials = const [];
            }),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: toId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'To Node'),
            items: [
              for (final n in destOptions)
                DropdownMenuItem(
                  value: n.id,
                  child: Text(
                    '${n.name} (${GxFormatters.nodeTypeLabel(n.nodeType)})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _directToId = v),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: prodId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Product'),
            items: [
              for (final p in products)
                DropdownMenuItem(
                  value: p.id,
                  child: Text(
                    '${p.name} (${p.sku})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => setState(() {
              _directProductId = v;
              _directUomId = null;
              _directSerials = const [];
              _directQtyError = null;
            }),
          ),
          const SizedBox(height: 12),
          Builder(
            builder: (context) {
              // Gene - Dec, 20, 2026: read cached UOMs from CatalogStore in direct move card
              final uoms =
                  widget.workspace.catalogStore.uomsByProductId.value[prodId] ??
                  const <ProductUom>[];
              final activeUom =
                  uoms.firstWhereOrNull((u) => u.id == _directUomId) ??
                  uoms.firstOrNull;
              final activeProduct = products.firstWhere((p) => p.id == prodId);
              final directQty = int.tryParse(_directQtyCtrl.text.trim()) ?? 0;
              final directBase = directQty * (activeUom?.multiplierToBase ?? 1);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (uoms.isNotEmpty) ...[
                    DropdownButtonFormField<String>(
                      key: ValueKey('direct-uom-$prodId'),
                      initialValue: activeUom?.id,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Unit / Pack',
                      ),
                      items: [
                        for (final u in uoms)
                          DropdownMenuItem(
                            value: u.id,
                            child: Text(
                              '${u.name} (x${u.multiplierToBase})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() {
                        _directUomId = v;
                        _directSerials = const [];
                      }),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _directQtyCtrl,
                    keyboardType: TextInputType.number,
                    // Gene - Dec, 25, 2026: digits-only direct move qty input
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) {
                      setState(() {
                        _directQtyError = null;
                      });
                    },
                    decoration: InputDecoration(
                      labelText: 'Quantity (${activeUom?.uomCode ?? 'pcs'})',
                      errorText: _directQtyError,
                    ),
                  ),
                  if (activeProduct.trackSerials) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        key: const ValueKey('trf-direct-serials-btn'),
                        onPressed: directBase <= 0
                            ? null
                            : () async {
                                final avail = await widget
                                    .workspace
                                    .db
                                    .serialKitDao
                                    .getSerialsForProductAtNode(
                                      widget.workspace.org.id,
                                      activeProduct.id,
                                      fromId,
                                    );
                                if (!context.mounted) return;
                                final picked = await SerialPickerDialog.show(
                                  context: context,
                                  product: activeProduct,
                                  requiredCount: directBase,
                                  entryMode: false,
                                  initialSelected: _directSerials,
                                  availableSerials: avail,
                                  titlePrefix: 'Direct Move Serials',
                                );
                                if (picked != null && mounted) {
                                  setState(() {
                                    _directSerials = picked;
                                    _directQtyError = null;
                                  });
                                }
                              },
                        icon: const Icon(Icons.qr_code_2, size: 16),
                        label: Text(
                          'Serials (${_directSerials.length}/$directBase)',
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed:
                        (_submittingDirect ||
                            !widget.workspace.canManageInventory)
                        ? null
                        : () => _submitDirectMove(
                            fromId,
                            toId,
                            activeProduct,
                            activeUom,
                          ),
                    icon: const Icon(Icons.swap_horiz_rounded),
                    label: Text(
                      _submittingDirect ? 'Moving...' : 'Post Direct Move',
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
