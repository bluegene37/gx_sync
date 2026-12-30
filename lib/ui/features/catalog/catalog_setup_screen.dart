// Gene - Dec, 8, 2026: switch package imports to genexync
// Gene - Dec, 20, 2026: import OrgMember for Team & Roles sub-tab
// Gene - Dec, 25, 2026: import invitations, categories/UOM dialogs, CSV import/export, and pagination controls
import 'package:genexync/core/models/org_invitation.dart';
import 'package:genexync/core/models/org_member.dart';
import 'package:genexync/core/models/product_catalog.dart';
// Gene - Dec, 30, 2026: import serial/kit models and dialogs for serials, BOMs, and barcode labels
import 'package:genexync/core/models/serial_kit_models.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/features/catalog/widgets/barcode_labels_dialog.dart';
import 'package:genexync/ui/features/catalog/widgets/categories_and_invites_dialogs.dart';
import 'package:genexync/ui/features/catalog/widgets/csv_import_export_dialog.dart';
// Gene - Dec, 30, 2026: wire Customers & Promos management dialog into CatalogSetupScreen
import 'package:genexync/ui/features/catalog/widgets/customers_and_promos_dialog.dart';
import 'package:genexync/ui/features/catalog/widgets/serial_and_bom_dialogs.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:genexync/ui/widgets/paginated_table_controls.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/state/workspace_session_store.dart';
// import 'package:gx_sync/ui/theme/app_theme.dart';
// import 'package:gx_sync/ui/widgets/formatters.dart';
// import 'package:gx_sync/ui/widgets/neumorphic_surface.dart';

class CatalogSetupScreen extends StatefulWidget {
  // Gene - Dec, 30, 2026: support parameterized tab, sku, and action deep-link hydration
  const CatalogSetupScreen({
    super.key,
    required this.workspace,
    this.initialTab,
    this.initialSku,
    this.initialAction,
  });

  final ActiveWorkspace workspace;
  final String? initialTab;
  final String? initialSku;
  final String? initialAction;

  @override
  State<CatalogSetupScreen> createState() => _CatalogSetupScreenState();
}

class _CatalogSetupScreenState extends State<CatalogSetupScreen> {
  int _tab = 0; // 0 = Nodes & POS, 1 = Products & Packs, 2 = Team & Roles
  // Gene - Dec, 25, 2026: toggle to view and reactivate inactive nodes, terminals, and products
  bool _showInactive = false;
  final _searchCtrl = TextEditingController();
  bool _handledCustomersDialog = false;
  bool _handledAction = false;
  // Gene - Dec, 20, 2026: track org member list for Team & Roles tab
  List<OrgMember> _members = const [];
  // Gene - Dec, 25, 2026: track invitations, category filter, and catalog pagination
  List<OrgInvitation> _invitations = const [];
  String? _selectedCategoryId;
  int _productPage = 0;
  int _productPageSize = 25;
  bool _loadingMembers = false;
  String? _membersError;

  @override
  void initState() {
    super.initState();
    _applyRouteParams(isInit: true);
  }

  @override
  void didUpdateWidget(covariant CatalogSetupScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab ||
        oldWidget.initialSku != widget.initialSku ||
        oldWidget.initialAction != widget.initialAction) {
      if (oldWidget.initialTab != widget.initialTab) {
        _handledCustomersDialog = false;
      }
      if (oldWidget.initialAction != widget.initialAction) {
        _handledAction = false;
      }
      _applyRouteParams(isInit: false);
    }
  }

  void _applyRouteParams({required bool isInit}) {
    final tab = widget.initialTab?.trim().toLowerCase();
    final sku = widget.initialSku?.trim();
    final action = widget.initialAction?.trim().toLowerCase();
    final hasSku = sku != null && sku.isNotEmpty;

    var nextTab = _tab;
    if (tab == 'nodes') {
      nextTab = 0;
    } else if (tab == 'products' || tab == 'categories') {
      nextTab = 1;
    } else if (tab == 'team') {
      nextTab = 2;
    } else if (tab == 'customers') {
      nextTab = 0;
    } else if (hasSku) {
      nextTab = 1;
    }

    if (hasSku) {
      _searchCtrl.text = sku;
      widget.workspace.catalogStore.searchQuery.value = sku;
    }

    if (isInit) {
      _tab = nextTab;
      if (hasSku) _productPage = 0;
    } else {
      setState(() {
        _tab = nextTab;
        if (hasSku) _productPage = 0;
      });
    }

    if (nextTab == 2) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadMembers();
      });
    }
    if (tab == 'customers' && !_handledCustomersDialog) {
      _handledCustomersDialog = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) CustomersAndPromosDialog.show(context, widget.workspace);
      });
    }
    if (action == 'labels' && !_handledAction) {
      _handledAction = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          BarcodeLabelsDialog.show(
            context: context,
            workspace: widget.workspace,
          );
        }
      });
    }
  }

  // Gene - Dec, 23, 2026: reuse ActiveWorkspace role check for Team & Roles edits
  bool get _canManageRoles => widget.workspace.canManageRoles;

  Future<void> _loadMembers() async {
    setState(() {
      _loadingMembers = true;
      _membersError = null;
    });
    try {
      final rows = await widget.workspace.adminService.listOrgMembers(
        orgId: widget.workspace.org.id,
      );
      List<OrgInvitation> invites = const [];
      if (_canManageRoles) {
        try {
          invites = await widget.workspace.adminService.listOrgInvitations(
            orgId: widget.workspace.org.id,
          );
        } catch (_) {
          invites = const [];
        }
      }
      if (!mounted) return;
      setState(() {
        _members = rows;
        _invitations = invites;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _membersError = err.toString());
    } finally {
      if (mounted) setState(() => _loadingMembers = false);
    }
  }

  Future<void> _deleteBarcode(ProductBarcode bc) async {
    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.deleteProductBarcode(
          orgId: widget.workspace.org.id,
          barcodeId: bc.id,
        ),
      );
      _showSnack('Deleted barcode ${bc.barcode}.');
    } catch (err) {
      _showSnack('Delete barcode failed: ${GxFormatters.friendlyError(err)}');
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openAddNodeDialog(List<StockNode> existingNodes) async {
    var nodeType = StockNodeType.subWarehouse;
    String? parentId = existingNodes.firstOrNull?.id;
    var allowNegative = false;
    // Gene - Dec, 6, 2026: use TextFormField + strings in modal dialogs so closing animations never touch disposed controllers
    var codeText = '';
    var nameText = '';
    String? codeError;
    String? nameError;

    final physicalTypes = const [
      StockNodeType.warehouse,
      StockNodeType.subWarehouse,
      StockNodeType.location,
      StockNodeType.department,
      StockNodeType.posStation,
    ];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Stock Node'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Gene - Dec, 6, 2026: expand node dialog dropdowns to prevent narrow overflow
                  DropdownButtonFormField<StockNodeType>(
                    initialValue: nodeType,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Node Type'),
                    items: [
                      for (final t in physicalTypes)
                        DropdownMenuItem(
                          value: t,
                          child: Text(
                            GxFormatters.nodeTypeLabel(t),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => nodeType = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: parentId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Parent Node (Hierarchy)',
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text(
                          'None (Root Main Warehouse)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      for (final n in existingNodes)
                        DropdownMenuItem<String?>(
                          value: n.id,
                          child: Text(
                            '${n.name} (${GxFormatters.nodeTypeLabel(n.nodeType)})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => setDialogState(() => parentId = v),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    onChanged: (v) {
                      codeText = v;
                      if (codeError != null) {
                        setDialogState(() => codeError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Code',
                      hintText: 'e.g. SUB_WEST or BR_DOWNTOWN',
                      errorText: codeError,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    onChanged: (v) {
                      nameText = v;
                      if (nameError != null) {
                        setDialogState(() => nameError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Display Name',
                      hintText: 'e.g. West Sub-Warehouse',
                      errorText: nameError,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Allow negative stock'),
                    value: allowNegative,
                    onChanged: (v) => setDialogState(() => allowNegative = v),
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
                final cErr = codeText.trim().isEmpty
                    ? 'Code is required.'
                    : null;
                final nErr = nameText.trim().isEmpty
                    ? 'Name is required.'
                    : null;
                if (cErr != null || nErr != null) {
                  setDialogState(() {
                    codeError = cErr;
                    nameError = nErr;
                  });
                  return;
                }
                Navigator.of(context).pop(true);
              },
              child: const Text('Create Node'),
            ),
          ],
        ),
      ),
    );

    final code = codeText.trim();
    final name = nameText.trim();

    if (confirmed != true) return;
    if (code.isEmpty || name.isEmpty) {
      _showSnack('Code and Name are required.');
      return;
    }

    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.createStockNode(
          orgId: widget.workspace.org.id,
          parentId: parentId,
          nodeType: nodeType,
          code: code,
          name: name,
          allowNegativeStock: allowNegative,
        ),
      );
      _showSnack('Created node "$name".');
    } catch (err) {
      _showSnack('Failed to create node: ${GxFormatters.friendlyError(err)}');
    }
  }

  Future<void> _openAddPosDialog(List<StockNode> nodes) async {
    if (nodes.isEmpty) {
      _showSnack('Create a Location or Department node first.');
      return;
    }
    var locationId = nodes.first.id;
    var dedicatedStock = false;
    var codeText = '';
    var nameText = '';
    String? codeError;
    String? nameError;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add POS Terminal'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: locationId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Location / Department',
                    ),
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
                    onChanged: (v) {
                      if (v != null) setDialogState(() => locationId = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('pos-code-field'),
                    onChanged: (v) {
                      codeText = v;
                      if (codeError != null) {
                        setDialogState(() => codeError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'POS Code',
                      hintText: 'e.g. POS-04',
                      errorText: codeError,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('pos-name-field'),
                    onChanged: (v) {
                      nameText = v;
                      if (nameError != null) {
                        setDialogState(() => nameError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'POS Name',
                      hintText: 'e.g. Coffee Bar Kiosk',
                      errorText: nameError,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    key: const ValueKey('pos-dedicated-switch'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Dedicated POS Inventory'),
                    subtitle: Text(
                      dedicatedStock
                          ? 'Auto-creates a child POS Station stock node dedicated to this register.'
                          : 'Shares the selected Location / Department stock pool.',
                    ),
                    value: dedicatedStock,
                    onChanged: (v) => setDialogState(() => dedicatedStock = v),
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
                final cErr = codeText.trim().isEmpty
                    ? 'POS code is required.'
                    : null;
                final nErr = nameText.trim().isEmpty
                    ? 'POS name is required.'
                    : null;
                if (cErr != null || nErr != null) {
                  setDialogState(() {
                    codeError = cErr;
                    nameError = nErr;
                  });
                  return;
                }
                Navigator.of(context).pop(true);
              },
              child: const Text('Create POS'),
            ),
          ],
        ),
      ),
    );

    final code = codeText.trim();
    final name = nameText.trim();

    if (confirmed != true) return;
    if (code.isEmpty || name.isEmpty) {
      _showSnack('POS Code and Name are required.');
      return;
    }

    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.createPosTerminal(
          orgId: widget.workspace.org.id,
          locationNodeId: locationId,
          code: code,
          name: name,
          dedicatedStockNode: dedicatedStock,
        ),
      );
      _showSnack(
        'Created POS "$name" (${dedicatedStock ? 'Dedicated Stock' : 'Shared Pool'}).',
      );
    } catch (err) {
      _showSnack('Failed to create POS: ${GxFormatters.friendlyError(err)}');
    }
  }

  Future<void> _openAddProductDialog() async {
    var skuText = '';
    var nameText = '';
    var baseUomText = 'pcs';
    var costText = '1.00';
    var priceText = '2.00';
    var barcodeText = '';
    var trackSerials = false;
    var kitMode = KitMode.none;
    String? preferredSupplierId;
    final activeSuppliers =
        widget.workspace.warehouseOpsStore.activeSuppliers.value;
    String? skuError;
    String? nameError;
    String? costError;
    String? priceError;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Product SKU'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    onChanged: (v) {
                      skuText = v;
                      if (skuError != null) {
                        setDialogState(() => skuError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'SKU',
                      hintText: 'e.g. JUICE-330',
                      errorText: skuError,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    onChanged: (v) {
                      nameText = v;
                      if (nameError != null) {
                        setDialogState(() => nameError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Product Name',
                      hintText: 'Orange Juice 330ml',
                      errorText: nameError,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    initialValue: baseUomText,
                    onChanged: (v) => baseUomText = v,
                    decoration: const InputDecoration(
                      labelText: 'Base Unit (smallest unit)',
                      hintText: 'pcs, g, mL',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: costText,
                          onChanged: (v) {
                            costText = v;
                            if (costError != null) {
                              setDialogState(() => costError = null);
                            }
                          },
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Cost',
                            errorText: costError,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          initialValue: priceText,
                          onChanged: (v) {
                            priceText = v;
                            if (priceError != null) {
                              setDialogState(() => priceError = null);
                            }
                          },
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Sell Price',
                            errorText: priceError,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    onChanged: (v) => barcodeText = v,
                    decoration: const InputDecoration(
                      labelText: 'Base Unit Barcode (optional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<KitMode>(
                    key: const ValueKey('product-kit-mode-dropdown'),
                    initialValue: kitMode,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kit Mode'),
                    items: [
                      for (final m in KitMode.values)
                        DropdownMenuItem(value: m, child: Text(m.label)),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setDialogState(() {
                          kitMode = v;
                          if (kitMode == KitMode.virtual) {
                            trackSerials = false;
                          }
                        });
                      }
                    },
                  ),
                  SwitchListTile(
                    key: const ValueKey('product-track-serials-switch'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Track Serial Numbers'),
                    value: trackSerials,
                    onChanged: kitMode == KitMode.virtual
                        ? null
                        : (v) => setDialogState(() => trackSerials = v),
                  ),
                  if (activeSuppliers.isNotEmpty)
                    DropdownButtonFormField<String?>(
                      key: const ValueKey(
                        'product-preferred-supplier-dropdown',
                      ),
                      initialValue: preferredSupplierId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Preferred Supplier (optional)',
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('None'),
                        ),
                        for (final s in activeSuppliers)
                          DropdownMenuItem<String?>(
                            value: s.id,
                            child: Text('${s.name} (${s.code})'),
                          ),
                      ],
                      onChanged: (v) =>
                          setDialogState(() => preferredSupplierId = v),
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
                final cVal = GxFormatters.parseMinor(costText);
                final pVal = GxFormatters.parseMinor(priceText);
                final sErr = skuText.trim().isEmpty ? 'SKU is required.' : null;
                final nErr = nameText.trim().isEmpty
                    ? 'Name is required.'
                    : null;
                final cErr = (cVal == null || cVal < 0)
                    ? 'Enter valid cost'
                    : null;
                final pErr = (pVal == null || pVal < 0)
                    ? 'Enter valid price'
                    : null;
                if (sErr != null ||
                    nErr != null ||
                    cErr != null ||
                    pErr != null) {
                  setDialogState(() {
                    skuError = sErr;
                    nameError = nErr;
                    costError = cErr;
                    priceError = pErr;
                  });
                  return;
                }
                Navigator.of(context).pop(true);
              },
              child: const Text('Create Product'),
            ),
          ],
        ),
      ),
    );

    final sku = skuText.trim();
    final name = nameText.trim();
    final baseUom = baseUomText.trim();
    // Gene - Dec, 20, 2026: strictly validate cost/price instead of coercing typos to 0
    final costMinor = GxFormatters.parseMinor(costText);
    final priceMinor = GxFormatters.parseMinor(priceText);
    final barcode = barcodeText.trim();

    if (confirmed != true) return;
    if (sku.isEmpty || name.isEmpty) {
      _showSnack('SKU and Name are required.');
      return;
    }
    if (costMinor == null ||
        costMinor < 0 ||
        priceMinor == null ||
        priceMinor < 0) {
      _showSnack('Enter valid non-negative cost and sell price.');
      return;
    }

    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.createProductWithBaseUom(
          orgId: widget.workspace.org.id,
          sku: sku,
          name: name,
          baseUom: baseUom,
          costMinor: costMinor,
          priceMinor: priceMinor,
          barcode: barcode.isEmpty ? null : barcode,
          trackSerials: trackSerials,
          kitMode: kitMode,
          preferredSupplierId: preferredSupplierId,
        ),
      );
      _showSnack('Created product "$name".');
    } catch (err) {
      _showSnack(
        'Failed to create product: ${GxFormatters.friendlyError(err)}',
      );
    }
  }

  Future<void> _openAddUomDialog(Product product) async {
    var codeText = '';
    var nameText = '';
    var multText = '24';
    var priceText = '';
    var barcodeText = '';
    var defaultReceive = true;
    String? codeError;
    String? nameError;
    String? multError;
    String? priceError;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Add Pack / UOM for ${product.name}'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    onChanged: (v) {
                      codeText = v;
                      if (codeError != null) {
                        setDialogState(() => codeError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'UOM Code',
                      hintText: 'e.g. case24, pack6',
                      errorText: codeError,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    onChanged: (v) {
                      nameText = v;
                      if (nameError != null) {
                        setDialogState(() => nameError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Display Name',
                      hintText: 'Case of 24',
                      errorText: nameError,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    initialValue: multText,
                    onChanged: (v) {
                      multText = v;
                      if (multError != null) {
                        setDialogState(() => multError = null);
                      }
                    },
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Base Units per Pack (${product.baseUom})',
                      errorText: multError,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    onChanged: (v) {
                      priceText = v;
                      if (priceError != null) {
                        setDialogState(() => priceError = null);
                      }
                    },
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Pack Sell Price (optional)',
                      errorText: priceError,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    onChanged: (v) => barcodeText = v,
                    decoration: const InputDecoration(
                      labelText: 'Pack Barcode (optional)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Default receiving UOM'),
                    value: defaultReceive,
                    onChanged: (v) => setDialogState(() => defaultReceive = v),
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
                final mVal = int.tryParse(multText.trim()) ?? 0;
                final sVal = priceText.trim().isEmpty
                    ? null
                    : GxFormatters.parseMinor(priceText);
                final cErr = codeText.trim().isEmpty
                    ? 'UOM code is required.'
                    : null;
                final nErr = nameText.trim().isEmpty
                    ? 'Name is required.'
                    : null;
                final mErr = mVal <= 0
                    ? 'Enter a whole number greater than 0.'
                    : null;
                final pErr =
                    (priceText.trim().isNotEmpty && (sVal == null || sVal < 0))
                    ? 'Enter a valid non-negative price.'
                    : null;
                if (cErr != null ||
                    nErr != null ||
                    mErr != null ||
                    pErr != null) {
                  setDialogState(() {
                    codeError = cErr;
                    nameError = nErr;
                    multError = mErr;
                    priceError = pErr;
                  });
                  return;
                }
                Navigator.of(context).pop(true);
              },
              child: const Text('Add Pack UOM'),
            ),
          ],
        ),
      ),
    );

    final code = codeText.trim();
    final name = nameText.trim();
    final mult = int.tryParse(multText.trim()) ?? 0;
    final sellPrice = priceText.trim().isEmpty
        ? null
        : GxFormatters.parseMinor(priceText);
    final barcode = barcodeText.trim();

    if (confirmed != true) return;
    if (code.isEmpty || name.isEmpty || mult <= 0) {
      _showSnack('Code, Name, and a positive multiplier are required.');
      return;
    }
    if (priceText.trim().isNotEmpty && (sellPrice == null || sellPrice < 0)) {
      _showSnack('Enter a valid non-negative pack sell price.');
      return;
    }

    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.addProductUom(
          orgId: widget.workspace.org.id,
          productId: product.id,
          uomCode: code,
          name: name,
          multiplierToBase: mult,
          sellPriceMinor: sellPrice,
          isDefaultReceive: defaultReceive,
          barcode: barcode.isEmpty ? null : barcode,
        ),
      );
      _showSnack('Added $code (x$mult) to ${product.name}.');
    } catch (err) {
      _showSnack('Failed to add UOM: ${GxFormatters.friendlyError(err)}');
    }
  }

  // Gene - Dec, 20, 2026: add edit dialogs for nodes, POS terminals, products, barcodes, and team roles
  Future<void> _openEditNodeDialog(StockNode node) async {
    var nameText = node.name;
    var allowNegative = node.allowNegativeStock;
    var isActive = node.isActive;
    String? nameError;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Edit Node ${node.code}'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: nameText,
                  onChanged: (v) {
                    nameText = v;
                    if (nameError != null) {
                      setDialogState(() => nameError = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Display Name',
                    errorText: nameError,
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Allow negative stock'),
                  value: allowNegative,
                  onChanged: (v) => setDialogState(() => allowNegative = v),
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
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (nameText.trim().isEmpty) {
                  setDialogState(() => nameError = 'Display name is required.');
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
    if (confirmed != true || nameText.trim().isEmpty) return;
    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.updateStockNode(
          orgId: widget.workspace.org.id,
          nodeId: node.id,
          name: nameText.trim(),
          allowNegativeStock: allowNegative,
          isActive: isActive,
        ),
      );
      _showSnack('Updated node "${nameText.trim()}".');
    } catch (err) {
      _showSnack('Failed to update node: ${GxFormatters.friendlyError(err)}');
    }
  }

  Future<void> _openEditPosDialog(PosTerminal pos) async {
    var nameText = pos.name;
    var isActive = pos.isActive;
    String? nameError;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Edit POS ${pos.code}'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: nameText,
                  onChanged: (v) {
                    nameText = v;
                    if (nameError != null) {
                      setDialogState(() => nameError = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'POS Name',
                    errorText: nameError,
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  value: isActive,
                  onChanged: (v) => setDialogState(() => isActive = v),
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
                if (nameText.trim().isEmpty) {
                  setDialogState(() => nameError = 'POS name is required.');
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
    if (confirmed != true || nameText.trim().isEmpty) return;
    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.updatePosTerminal(
          orgId: widget.workspace.org.id,
          terminalId: pos.id,
          name: nameText.trim(),
          isActive: isActive,
        ),
      );
      _showSnack('Updated POS "${nameText.trim()}".');
    } catch (err) {
      _showSnack('Failed to update POS: ${GxFormatters.friendlyError(err)}');
    }
  }

  Future<void> _openEditProductDialog(Product prod) async {
    var nameText = prod.name;
    var costText = (prod.costMinor / 100).toStringAsFixed(2);
    var priceText = (prod.priceMinor / 100).toStringAsFixed(2);
    var isActive = prod.isActive;
    var trackSerials = prod.trackSerials;
    var kitMode = prod.kitMode;
    var preferredSupplierId = prod.preferredSupplierId;
    final activeSuppliers =
        widget.workspace.warehouseOpsStore.activeSuppliers.value;
    String? nameError;
    String? costError;
    String? priceError;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Edit ${prod.sku}'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: nameText,
                  onChanged: (v) {
                    nameText = v;
                    if (nameError != null) {
                      setDialogState(() => nameError = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Product Name',
                    errorText: nameError,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: costText,
                        onChanged: (v) {
                          costText = v;
                          if (costError != null) {
                            setDialogState(() => costError = null);
                          }
                        },
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Cost',
                          errorText: costError,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        initialValue: priceText,
                        onChanged: (v) {
                          priceText = v;
                          if (priceError != null) {
                            setDialogState(() => priceError = null);
                          }
                        },
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Sell Price',
                          errorText: priceError,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<KitMode>(
                  key: const ValueKey('product-kit-mode-dropdown'),
                  initialValue: kitMode,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Kit Mode'),
                  items: [
                    for (final m in KitMode.values)
                      DropdownMenuItem(value: m, child: Text(m.label)),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setDialogState(() {
                        kitMode = v;
                        if (kitMode == KitMode.virtual) {
                          trackSerials = false;
                        }
                      });
                    }
                  },
                ),
                SwitchListTile(
                  key: const ValueKey('product-track-serials-switch'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Track Serial Numbers'),
                  value: trackSerials,
                  onChanged: (kitMode == KitMode.virtual || prod.trackLots)
                      ? null
                      : (v) => setDialogState(() => trackSerials = v),
                ),
                if (activeSuppliers.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    key: const ValueKey('product-preferred-supplier-dropdown'),
                    initialValue:
                        activeSuppliers.any((s) => s.id == preferredSupplierId)
                        ? preferredSupplierId
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Preferred Supplier (optional)',
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('None'),
                      ),
                      for (final s in activeSuppliers)
                        DropdownMenuItem<String?>(
                          value: s.id,
                          child: Text('${s.name} (${s.code})'),
                        ),
                    ],
                    onChanged: (v) =>
                        setDialogState(() => preferredSupplierId = v),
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
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final cVal = GxFormatters.parseMinor(costText);
                final pVal = GxFormatters.parseMinor(priceText);
                final nErr = nameText.trim().isEmpty
                    ? 'Name is required.'
                    : null;
                final cErr = (cVal == null || cVal < 0)
                    ? 'Enter valid cost'
                    : null;
                final pErr = (pVal == null || pVal < 0)
                    ? 'Enter valid price'
                    : null;
                if (nErr != null || cErr != null || pErr != null) {
                  setDialogState(() {
                    nameError = nErr;
                    costError = cErr;
                    priceError = pErr;
                  });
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
    if (confirmed != true) return;
    final costMinor = GxFormatters.parseMinor(costText);
    final priceMinor = GxFormatters.parseMinor(priceText);
    if (nameText.trim().isEmpty ||
        costMinor == null ||
        costMinor < 0 ||
        priceMinor == null ||
        priceMinor < 0) {
      _showSnack('Enter a name and valid non-negative cost and price.');
      return;
    }
    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.updateProduct(
          orgId: widget.workspace.org.id,
          productId: prod.id,
          name: nameText.trim(),
          costMinor: costMinor,
          priceMinor: priceMinor,
          isActive: isActive,
          trackSerials: trackSerials,
          kitMode: kitMode,
          preferredSupplierId: preferredSupplierId,
          clearPreferredSupplier: preferredSupplierId == null,
        ),
      );
      _showSnack('Updated "${nameText.trim()}".');
    } catch (err) {
      _showSnack(
        'Failed to update product: ${GxFormatters.friendlyError(err)}',
      );
    }
  }

  Future<void> _openAddBarcodeDialog(
    Product product,
    List<ProductUom> uoms,
  ) async {
    if (uoms.isEmpty) {
      _showSnack('Add a UOM first before attaching a barcode.');
      return;
    }
    var uomId = uoms.first.id;
    var barcodeText = '';
    String? barcodeError;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Add Barcode for ${product.name}'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: uomId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Pack / UOM'),
                  items: [
                    for (final u in uoms)
                      DropdownMenuItem(
                        value: u.id,
                        child: Text(
                          '${u.name} (${u.uomCode} x${u.multiplierToBase})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => uomId = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  onChanged: (v) {
                    barcodeText = v;
                    if (barcodeError != null) {
                      setDialogState(() => barcodeError = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Barcode',
                    hintText: 'e.g. 480000100099',
                    errorText: barcodeError,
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
                if (barcodeText.trim().isEmpty) {
                  setDialogState(() => barcodeError = 'Barcode is required.');
                  return;
                }
                Navigator.of(context).pop(true);
              },
              child: const Text('Attach Barcode'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || barcodeText.trim().isEmpty) return;
    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.addProductBarcode(
          orgId: widget.workspace.org.id,
          productId: product.id,
          productUomId: uomId,
          barcode: barcodeText.trim(),
        ),
      );
      _showSnack('Attached barcode "${barcodeText.trim()}".');
    } catch (err) {
      _showSnack('Failed to add barcode: ${GxFormatters.friendlyError(err)}');
    }
  }

  // Gene - Dec, 25, 2026: require branch scope for scoped roles, hide owner option from admins, and route through runAdminAction
  Future<void> _openEditMemberDialog(
    OrgMember member,
    List<StockNode> nodes,
  ) async {
    final isOwner = widget.workspace.org.role == 'owner';
    final allowedRoles = isOwner
        ? OrgMember.supportedRoles
        : OrgMember.supportedRoles.where((r) => r != 'owner').toList();
    var role = allowedRoles.contains(member.role)
        ? member.role
        : allowedRoles.first;
    String? scopedNodeId = member.scopedNodeId;
    String? scopeError;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final requiresScope = role == 'location_manager' || role == 'cashier';
          return AlertDialog(
            title: Text('Update ${member.displayLabel ?? member.userId}'),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: role,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Role'),
                    items: [
                      for (final r in allowedRoles)
                        DropdownMenuItem(value: r, child: Text(r)),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setDialogState(() {
                          role = v;
                          if (v != 'location_manager' && v != 'cashier') {
                            scopeError = null;
                          }
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: scopedNodeId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: requiresScope
                          ? 'Scoped Node (required)'
                          : 'Scoped Node (optional)',
                      errorText: scopeError,
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All Nodes (Org-wide)'),
                      ),
                      for (final n in nodes)
                        DropdownMenuItem<String?>(
                          value: n.id,
                          child: Text(
                            '${n.name} (${GxFormatters.nodeTypeLabel(n.nodeType)})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => setDialogState(() {
                      scopedNodeId = v;
                      if (v != null) scopeError = null;
                    }),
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
                  if (requiresScope && scopedNodeId == null) {
                    setDialogState(
                      () => scopeError =
                          'Assign a branch or location node for $role.',
                    );
                    return;
                  }
                  Navigator.of(context).pop(true);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.updateOrgMember(
          orgId: widget.workspace.org.id,
          userId: member.userId,
          role: role,
          scopedNodeId: scopedNodeId,
        ),
      );
      _showSnack('Updated member role.');
      await _loadMembers();
    } catch (err) {
      _showSnack('Failed to update member: ${GxFormatters.friendlyError(err)}');
    }
  }
  // Future<void> _openEditMemberDialog(
  //   OrgMember member,
  //   List<StockNode> nodes,
  // ) async {
  //   ...
  //   await widget.workspace.adminService.updateOrgMember(...);
  // }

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
        final activeNodes = ws.nodeTreeStore.physicalNodes.value;
        final allNodes = ws.nodeTreeStore.allPhysicalNodes.value;
        final nodes = _showInactive ? allNodes : activeNodes;
        final accessibleNodes = ws.accessiblePhysicalNodes;
        final activeTerminals = ws.nodeTreeStore.terminals.value;
        final allTerminals = ws.nodeTreeStore.allTerminals.value;
        final terminals = _showInactive ? allTerminals : activeTerminals;
        final searchQ = ws.catalogStore.searchQuery.value.trim().toLowerCase();
        final products = _showInactive
            ? ws.catalogStore.allProducts.value
                  .where(
                    (p) =>
                        searchQ.isEmpty ||
                        p.name.toLowerCase().contains(searchQ) ||
                        p.sku.toLowerCase().contains(searchQ),
                  )
                  .toList()
            : ws.catalogStore.filteredProducts.value;
        final uomsByProduct = ws.catalogStore.uomsByProductId.value;
        final barcodesByProduct = ws.catalogStore.barcodesByProductId.value;
        final currency = ws.settingsStore.currencySymbol.value;
        final nodeById = {for (final n in allNodes) n.id: n};
        final isCompact = MediaQuery.sizeOf(context).width < 480;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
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
                            label: const Text('Nodes & POS'),
                            icon: isCompact
                                ? null
                                : const Icon(
                                    Icons.account_tree_outlined,
                                    size: 16,
                                  ),
                          ),
                          ButtonSegment(
                            value: 1,
                            label: const Text('Products & Packs'),
                            icon: isCompact
                                ? null
                                : const Icon(Icons.category_outlined, size: 16),
                          ),
                          ButtonSegment(
                            value: 2,
                            label: const Text('Team & Roles'),
                            icon: isCompact
                                ? null
                                : const Icon(Icons.group_outlined, size: 16),
                          ),
                        ],
                        selected: {_tab},
                        onSelectionChanged: (sel) {
                          final next = sel.first;
                          setState(() => _tab = next);
                          if (next == 2) _loadMembers();
                        },
                      ),
                      if (_tab == 0)
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            // Gene - Dec, 30, 2026: expose Customers & Promos dialog in CatalogSetupScreen header
                            OutlinedButton.icon(
                              key: const ValueKey(
                                'catalog-customers-promos-button',
                              ),
                              onPressed: () =>
                                  CustomersAndPromosDialog.show(context, ws),
                              icon: const Icon(
                                Icons.loyalty_outlined,
                                size: 16,
                              ),
                              label: const Text('Customers & Promos'),
                            ),
                            FilterChip(
                              label: const Text('Show inactive'),
                              selected: _showInactive,
                              onSelected: (v) =>
                                  setState(() => _showInactive = v),
                            ),
                            // Gene - Dec, 23, 2026: match button gating to Postgres role policies
                            OutlinedButton.icon(
                              onPressed: ws.canManageCatalog
                                  ? () => _openAddNodeDialog(activeNodes)
                                  : null,
                              icon: const Icon(
                                Icons.add_business_outlined,
                                size: 16,
                              ),
                              label: const Text('Add Node'),
                            ),
                            FilledButton.icon(
                              onPressed:
                                  (ws.canManagePosTerminals &&
                                      accessibleNodes.isNotEmpty)
                                  ? () => _openAddPosDialog(accessibleNodes)
                                  : null,
                              icon: const Icon(
                                Icons.point_of_sale_outlined,
                                size: 16,
                              ),
                              label: const Text('Add POS'),
                            ),
                          ],
                        )
                      else if (_tab == 1)
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            FilterChip(
                              label: const Text('Show inactive'),
                              selected: _showInactive,
                              onSelected: (v) =>
                                  setState(() => _showInactive = v),
                            ),
                            OutlinedButton.icon(
                              key: const ValueKey('catalog-serial-lookup-btn'),
                              onPressed: () => SerialLookupDialog.show(
                                context: context,
                                workspace: ws,
                              ),
                              icon: const Icon(Icons.qr_code_scanner, size: 16),
                              label: const Text('Serial Lookup'),
                            ),
                            OutlinedButton.icon(
                              key: const ValueKey('catalog-print-labels-btn'),
                              onPressed: () => BarcodeLabelsDialog.show(
                                context: context,
                                workspace: ws,
                              ),
                              icon: const Icon(Icons.print_outlined, size: 16),
                              label: const Text('Print Labels'),
                            ),
                            OutlinedButton.icon(
                              key: const ValueKey('catalog-csv-button'),
                              onPressed: ws.canManageCatalog
                                  ? () => CsvCatalogDialog.show(context, ws)
                                  : null,
                              icon: const Icon(
                                Icons.import_export_rounded,
                                size: 16,
                              ),
                              label: const Text('CSV'),
                            ),
                            OutlinedButton.icon(
                              key: const ValueKey('add-category-button'),
                              onPressed: ws.canManageCatalog
                                  ? () => showCreateCategoryDialog(context, ws)
                                  : null,
                              icon: const Icon(
                                Icons.label_outline_rounded,
                                size: 16,
                              ),
                              label: const Text('Add Category'),
                            ),
                            FilledButton.icon(
                              onPressed: ws.canManageCatalog
                                  ? _openAddProductDialog
                                  : null,
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Add Product'),
                            ),
                          ],
                        )
                      else
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (_canManageRoles)
                              FilledButton.icon(
                                key: const ValueKey('invite-member-button'),
                                onPressed: () async {
                                  final created = await showInviteMemberDialog(
                                    context,
                                    ws,
                                    activeNodes,
                                  );
                                  if (created != null) {
                                    await _loadMembers();
                                  }
                                },
                                icon: const Icon(
                                  Icons.person_add_alt_1_outlined,
                                  size: 16,
                                ),
                                label: const Text('Invite Member'),
                              ),
                            OutlinedButton.icon(
                              onPressed: _loadingMembers ? null : _loadMembers,
                              icon: const Icon(Icons.refresh_rounded, size: 16),
                              label: const Text('Refresh Team'),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_tab == 0) ...[
                    NeumorphicSurface(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              'Physical Stock Nodes (${nodes.length})',
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(height: 12),
                          for (final n in nodes)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: NeumorphicSurface(
                                recessed: true,
                                borderRadius: AppTheme.controlRadius,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                // Gene - Dec, 23, 2026: wrap node row so badges and edit button don't overflow on narrow screens
                                child: SizedBox(
                                  width: double.infinity,
                                  child: Wrap(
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
                                            '${n.name} (${n.code})',
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          Text(
                                            n.parentId == null
                                                ? 'Root node'
                                                : 'Parent: ${nodeById[n.parentId]?.name ?? n.parentId}',
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                          ),
                                        ],
                                      ),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          if (!n.isActive)
                                            GenexyncStatusBadge(
                                              label: 'Inactive',
                                              color: statusColors.critical,
                                            ),
                                          GenexyncStatusBadge(
                                            label: GxFormatters.nodeTypeLabel(
                                              n.nodeType,
                                            ),
                                            color: scheme.primary,
                                          ),
                                          if (ws.canManageCatalog)
                                            IconButton(
                                              tooltip: 'Edit ${n.name}',
                                              icon: const Icon(
                                                Icons.edit_outlined,
                                                size: 18,
                                              ),
                                              onPressed: () =>
                                                  _openEditNodeDialog(n),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    NeumorphicSurface(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              'POS Terminals (${terminals.length})',
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(height: 12),
                          for (final pos in terminals)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: NeumorphicSurface(
                                recessed: true,
                                borderRadius: AppTheme.controlRadius,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                // Gene - Dec, 23, 2026: wrap POS terminal row so badges and edit button don't overflow on narrow screens
                                child: SizedBox(
                                  width: double.infinity,
                                  child: Wrap(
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
                                            '${pos.code} · ${pos.name}',
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          Text(
                                            'Location: ${nodeById[pos.locationNodeId]?.name ?? pos.locationNodeId} · Deducts from: ${nodeById[pos.stockNodeId]?.name ?? pos.stockNodeId}',
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                          ),
                                        ],
                                      ),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          if (!pos.isActive)
                                            GenexyncStatusBadge(
                                              label: 'Inactive',
                                              color: statusColors.critical,
                                            ),
                                          GenexyncStatusBadge(
                                            label: pos.usesSharedPool
                                                ? 'Shared Pool'
                                                : 'Dedicated Stock',
                                            color: pos.usesSharedPool
                                                ? scheme.primary
                                                : statusColors.warning,
                                          ),
                                          if (ws.canManagePosTerminals &&
                                              ws.canAccessNode(
                                                pos.locationNodeId,
                                              ) &&
                                              ws.canAccessNode(pos.stockNodeId))
                                            IconButton(
                                              tooltip: 'Edit ${pos.name}',
                                              icon: const Icon(
                                                Icons.edit_outlined,
                                                size: 18,
                                              ),
                                              onPressed: () =>
                                                  _openEditPosDialog(pos),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ] else if (_tab == 1) ...[
                    Builder(
                      builder: (context) {
                        final categories = ws.catalogStore.categories.value;
                        final catById = ws.catalogStore.categoryById.value;
                        final filteredByCat = _selectedCategoryId == null
                            ? products
                            : products
                                  .where(
                                    (p) => p.categoryId == _selectedCategoryId,
                                  )
                                  .toList();
                        final productSlice = filterSortAndPaginate<Product>(
                          source: filteredByCat,
                          pageIndex: _productPage,
                          pageSize: _productPageSize,
                        );

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: _searchCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Search SKU or Product Name',
                                prefixIcon: Icon(Icons.search, size: 18),
                              ),
                              onChanged: (v) {
                                ws.catalogStore.searchQuery.value = v;
                                setState(() => _productPage = 0);
                              },
                            ),
                            if (categories.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  ChoiceChip(
                                    label: const Text('All Categories'),
                                    selected: _selectedCategoryId == null,
                                    onSelected: (_) => setState(() {
                                      _selectedCategoryId = null;
                                      _productPage = 0;
                                    }),
                                  ),
                                  for (final cat in categories)
                                    ChoiceChip(
                                      label: Text('${cat.name} (${cat.code})'),
                                      selected: _selectedCategoryId == cat.id,
                                      onSelected: (_) => setState(() {
                                        _selectedCategoryId =
                                            _selectedCategoryId == cat.id
                                            ? null
                                            : cat.id;
                                        _productPage = 0;
                                      }),
                                    ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 14),
                            for (final prod in productSlice.items)
                              Builder(
                                builder: (context) {
                                  final uoms =
                                      uomsByProduct[prod.id] ??
                                      const <ProductUom>[];
                                  final barcodes =
                                      barcodesByProduct[prod.id] ??
                                      const <ProductBarcode>[];
                                  final uomCodeById = {
                                    for (final u in uoms) u.id: u.uomCode,
                                  };
                                  final cat = prod.categoryId == null
                                      ? null
                                      : catById[prod.categoryId];
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: NeumorphicSurface(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            alignment:
                                                WrapAlignment.spaceBetween,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            spacing: 10,
                                            runSpacing: 8,
                                            children: [
                                              Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Wrap(
                                                    spacing: 8,
                                                    runSpacing: 4,
                                                    crossAxisAlignment:
                                                        WrapCrossAlignment
                                                            .center,
                                                    children: [
                                                      Text(
                                                        prod.name,
                                                        style: theme
                                                            .textTheme
                                                            .titleMedium,
                                                      ),
                                                      if (cat != null)
                                                        GenexyncStatusBadge(
                                                          label: cat.name,
                                                          color: scheme.primary,
                                                        ),
                                                      if (prod.trackLots)
                                                        GenexyncStatusBadge(
                                                          label: 'Lot/FEFO',
                                                          color: statusColors
                                                              .warning,
                                                        ),
                                                      if (prod.trackSerials)
                                                        GenexyncStatusBadge(
                                                          label: 'Serials',
                                                          color: scheme.primary,
                                                        ),
                                                      if (prod.kitMode !=
                                                          KitMode.none)
                                                        GenexyncStatusBadge(
                                                          label: prod
                                                              .kitMode
                                                              .label,
                                                          color:
                                                              scheme.secondary,
                                                        ),
                                                    ],
                                                  ),
                                                  Text(
                                                    '${prod.sku} · Base: ${prod.baseUom} · Cost ${GxFormatters.formatMinor(prod.costMinor, symbol: currency)} · Sell ${GxFormatters.formatMinor(prod.priceMinor, symbol: currency)}'
                                                    '${prod.reorderPointBase > 0 ? ' · Par ${prod.reorderPointBase}' : ''}',
                                                    style: theme
                                                        .textTheme
                                                        .bodySmall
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
                                                  if (!prod.isActive)
                                                    GenexyncStatusBadge(
                                                      label: 'Inactive',
                                                      color:
                                                          statusColors.critical,
                                                    ),
                                                  if (ws.canManageCatalog)
                                                    IconButton(
                                                      tooltip:
                                                          'Edit ${prod.name}',
                                                      icon: const Icon(
                                                        Icons.edit_outlined,
                                                        size: 18,
                                                      ),
                                                      onPressed: () =>
                                                          _openEditProductDialog(
                                                            prod,
                                                          ),
                                                    ),
                                                  IconButton(
                                                    key: ValueKey(
                                                      'product-label-btn-${prod.id}',
                                                    ),
                                                    tooltip:
                                                        'Print label for ${prod.name}',
                                                    icon: const Icon(
                                                      Icons.qr_code_2_outlined,
                                                      size: 18,
                                                    ),
                                                    onPressed: () =>
                                                        BarcodeLabelsDialog.show(
                                                          context: context,
                                                          workspace: ws,
                                                          initialProduct: prod,
                                                        ),
                                                  ),
                                                  if (prod.kitMode !=
                                                          KitMode.none &&
                                                      ws.canManageCatalog)
                                                    OutlinedButton(
                                                      key: ValueKey(
                                                        'product-bom-btn-${prod.id}',
                                                      ),
                                                      onPressed: () =>
                                                          ProductBomDialog.show(
                                                            context: context,
                                                            workspace: ws,
                                                            parentProduct: prod,
                                                          ),
                                                      child: const Text('BOM'),
                                                    ),
                                                  if (prod.kitMode ==
                                                          KitMode.assembled &&
                                                      ws.canManageInventory)
                                                    OutlinedButton(
                                                      key: ValueKey(
                                                        'product-assemble-btn-${prod.id}',
                                                      ),
                                                      onPressed: () =>
                                                          KitAssemblyDialog.show(
                                                            context: context,
                                                            workspace: ws,
                                                            kitProduct: prod,
                                                          ),
                                                      child: const Text(
                                                        'Build Kit',
                                                      ),
                                                    ),
                                                  // Gene - Dec, 25, 2026: replace button text semantics cleanly without double announcement
                                                  OutlinedButton(
                                                    onPressed:
                                                        ws.canManageCatalog
                                                        ? () =>
                                                              _openAddUomDialog(
                                                                prod,
                                                              )
                                                        : null,
                                                    child: Semantics(
                                                      label:
                                                          'Add pack UOM for ${prod.name}',
                                                      excludeSemantics: true,
                                                      child: const Text(
                                                        '+ Pack UOM',
                                                      ),
                                                    ),
                                                  ),
                                                  OutlinedButton(
                                                    onPressed:
                                                        ws.canManageCatalog
                                                        ? () =>
                                                              _openAddBarcodeDialog(
                                                                prod,
                                                                uoms,
                                                              )
                                                        : null,
                                                    child: Semantics(
                                                      label:
                                                          'Add barcode for ${prod.name}',
                                                      excludeSemantics: true,
                                                      child: const Text(
                                                        '+ Barcode',
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                          if (uoms.isNotEmpty) ...[
                                            const SizedBox(height: 10),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 6,
                                              children: [
                                                for (final u in uoms)
                                                  ActionChip(
                                                    tooltip: ws.canManageCatalog
                                                        ? 'Edit UOM ${u.uomCode}'
                                                        : null,
                                                    avatar: u.isDefaultReceive
                                                        ? Icon(
                                                            Icons
                                                                .download_done_rounded,
                                                            size: 15,
                                                            color: statusColors
                                                                .synced,
                                                          )
                                                        : null,
                                                    label: Text(
                                                      '${u.uomCode} (x${u.multiplierToBase})${u.sellPriceMinor != null ? ' · ${GxFormatters.formatMinor(u.sellPriceMinor!, symbol: currency)}' : ''}${u.isDefaultReceive ? ' · Default' : ''}',
                                                    ),
                                                    onPressed:
                                                        ws.canManageCatalog
                                                        ? () =>
                                                              showEditUomDialog(
                                                                context,
                                                                ws,
                                                                u,
                                                              )
                                                        : null,
                                                  ),
                                              ],
                                            ),
                                          ],
                                          if (barcodes.isNotEmpty) ...[
                                            const SizedBox(height: 8),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 6,
                                              children: [
                                                for (final bc in barcodes)
                                                  InputChip(
                                                    avatar: const Icon(
                                                      Icons.qr_code_2_outlined,
                                                      size: 15,
                                                    ),
                                                    deleteButtonTooltipMessage:
                                                        'Delete barcode ${bc.barcode}',
                                                    onDeleted:
                                                        ws.canManageCatalog
                                                        ? () =>
                                                              _deleteBarcode(bc)
                                                        : null,
                                                    // Gene - Dec, 25, 2026: space barcode digits in semantics so screen readers spell them out
                                                    label: Semantics(
                                                      label:
                                                          'Barcode ${bc.barcode.split('').join(' ')}, pack ${uomCodeById[bc.productUomId] ?? 'uom'}',
                                                      excludeSemantics: true,
                                                      child: Text(
                                                        '${bc.barcode} (${uomCodeById[bc.productUomId] ?? 'uom'})',
                                                        style: const TextStyle(
                                                          fontFamily:
                                                              'monospace',
                                                          fontSize: 12,
                                                        ),
                                                      ),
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
                            PaginationFooter(
                              slice: productSlice,
                              onPageChanged: (p) =>
                                  setState(() => _productPage = p),
                              onPageSizeChanged: (s) => setState(() {
                                _productPageSize = s;
                                _productPage = 0;
                              }),
                            ),
                          ],
                        );
                      },
                    ),
                  ] else ...[
                    NeumorphicSurface(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              'Team Members & Scoped Access',
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Assign roles and optional branch scope to limit what each account can sync or mutate.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (_membersError != null)
                            Semantics(
                              container: true,
                              liveRegion: true,
                              child: Text(
                                'Failed to load team: ${GxFormatters.friendlyError(_membersError!)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: statusColors.critical,
                                ),
                              ),
                            )
                          else if (_loadingMembers && _members.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(12),
                              child: Center(
                                child: CircularProgressIndicator(
                                  semanticsLabel: 'Loading team members',
                                ),
                              ),
                            )
                          else if (_members.isEmpty)
                            Text(
                              'No team members found.',
                              style: theme.textTheme.bodySmall,
                            )
                          else
                            for (final m in _members)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: NeumorphicSurface(
                                  recessed: true,
                                  borderRadius: AppTheme.controlRadius,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  // Gene - Dec, 23, 2026: wrap member row so role badge and edit button don't overflow on narrow screens
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: Wrap(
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
                                              m.displayLabel ?? m.userId,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                            Text(
                                              m.scopedNodeId == null
                                                  ? 'Scope: All nodes'
                                                  : 'Scope: ${nodeById[m.scopedNodeId]?.name ?? m.scopedNodeId}',
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                    color:
                                                        scheme.onSurfaceVariant,
                                                  ),
                                            ),
                                          ],
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Flexible(
                                              child: GenexyncStatusBadge(
                                                label: m.role,
                                                color:
                                                    m.role == 'owner' ||
                                                        m.role == 'admin'
                                                    ? statusColors.synced
                                                    : scheme.primary,
                                              ),
                                            ),
                                            // Gene - Dec, 25, 2026: only owners may edit existing owner accounts
                                            if (_canManageRoles &&
                                                (m.role != 'owner' ||
                                                    ws.org.role == 'owner'))
                                              IconButton(
                                                tooltip:
                                                    'Edit role for ${m.displayLabel ?? m.userId}',
                                                icon: const Icon(
                                                  Icons.edit_outlined,
                                                  size: 18,
                                                ),
                                                onPressed: () =>
                                                    _openEditMemberDialog(
                                                      m,
                                                      activeNodes,
                                                    ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  // child: Row(
                                  //   children: [
                                  //     Expanded(
                                  //       child: Column(
                                  //         crossAxisAlignment:
                                  //             CrossAxisAlignment.start,
                                  //         children: [
                                  //           Text(
                                  //             m.displayLabel ?? m.userId,
                                  //             style: theme.textTheme.bodyMedium
                                  //                 ?.copyWith(
                                  //                   fontWeight: FontWeight.w600,
                                  //                 ),
                                  //           ),
                                  //           Text(
                                  //             m.scopedNodeId == null
                                  //                 ? 'Scope: All nodes'
                                  //                 : 'Scope: ${nodeById[m.scopedNodeId]?.name ?? m.scopedNodeId}',
                                  //             style: theme.textTheme.bodySmall
                                  //                 ?.copyWith(
                                  //                   color:
                                  //                       scheme.onSurfaceVariant,
                                  //                 ),
                                  //           ),
                                  //         ],
                                  //       ),
                                  //     ),
                                  //     GenexyncStatusBadge(
                                  //       label: m.role,
                                  //       color:
                                  //           m.role == 'owner' ||
                                  //               m.role == 'admin'
                                  //           ? statusColors.synced
                                  //           : scheme.primary,
                                  //     ),
                                  //     if (_canManageRoles)
                                  //       IconButton(
                                  //         tooltip:
                                  //             'Edit role for ${m.displayLabel ?? m.userId}',
                                  //         icon: const Icon(
                                  //           Icons.edit_outlined,
                                  //           size: 18,
                                  //         ),
                                  //         onPressed: () =>
                                  //             _openEditMemberDialog(m, nodes),
                                  //       ),
                                  //   ],
                                  // ),
                                ),
                              ),
                        ],
                      ),
                    ),
                    if (_canManageRoles && _invitations.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      NeumorphicSurface(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                'Team Invitations',
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(height: 10),
                            for (final inv in _invitations)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: NeumorphicSurface(
                                  recessed: true,
                                  borderRadius: AppTheme.controlRadius,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  child: Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 10,
                                    runSpacing: 6,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${inv.email} · ${inv.role}',
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          Text(
                                            'Code: ${inv.inviteCode}'
                                            '${inv.scopedNodeId != null ? ' · ${nodeById[inv.scopedNodeId]?.name ?? inv.scopedNodeId}' : ''}',
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  fontFamily: 'monospace',
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                          ),
                                        ],
                                      ),
                                      Wrap(
                                        spacing: 8,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          GenexyncStatusBadge(
                                            label: inv.status.wire,
                                            color: inv.isPending
                                                ? statusColors.warning
                                                : (inv.status ==
                                                          OrgInvitationStatus
                                                              .accepted
                                                      ? statusColors.synced
                                                      : statusColors.critical),
                                          ),
                                          if (inv.isPending)
                                            TextButton(
                                              onPressed: () async {
                                                try {
                                                  await ws.runAdminAction(
                                                    (admin) => admin
                                                        .revokeOrgInvitation(
                                                          orgId: ws.org.id,
                                                          invitationId: inv.id,
                                                        ),
                                                  );
                                                  await _loadMembers();
                                                } catch (err) {
                                                  _showSnack(
                                                    'Revoke failed: ${GxFormatters.friendlyError(err)}',
                                                  );
                                                }
                                              },
                                              child: const Text('Revoke'),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
