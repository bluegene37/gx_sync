// Gene - Dec, 25, 2026: global Cmd+K / Ctrl+K command palette for navigation, SKU/barcode lookup, and quick actions
import 'package:flutter/services.dart';
// Gene - Dec, 30, 2026: import serial models for Cmd+K serial number lookup
import 'package:genexync/core/models/serial_kit_models.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';

class CommandPaletteEntry {
  const CommandPaletteEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.onExecute,
    this.searchTerms = '',
    this.shortcutHint,
  });

  final String id;
  final String title;
  final String subtitle;
  final String category;
  final IconData icon;
  final VoidCallback onExecute;
  final String searchTerms;
  final String? shortcutHint;

  bool matches(String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    return title.toLowerCase().contains(q) ||
        subtitle.toLowerCase().contains(q) ||
        category.toLowerCase().contains(q) ||
        searchTerms.toLowerCase().contains(q);
  }
}

class CommandPaletteDialog extends StatefulWidget {
  // Gene - Dec, 30, 2026: support optional async entry loader for Drift serial numbers without delaying dialog open
  const CommandPaletteDialog({
    super.key,
    required this.entries,
    this.loadExtraEntries,
  });

  final List<CommandPaletteEntry> entries;
  final Future<List<CommandPaletteEntry>> Function()? loadExtraEntries;

  static Future<void> show({
    required BuildContext context,
    required ActiveWorkspace workspace,
    required ValueChanged<String> onNavigateRoute,
  }) async {
    final entries = buildWorkspaceEntries(
      workspace: workspace,
      onNavigateRoute: onNavigateRoute,
    );
    await showDialog<void>(
      context: context,
      builder: (_) => CommandPaletteDialog(
        entries: entries,
        loadExtraEntries: () => loadSerialEntries(
          workspace: workspace,
          onNavigateRoute: onNavigateRoute,
        ),
      ),
    );
  }

  static Future<List<CommandPaletteEntry>> loadSerialEntries({
    required ActiveWorkspace workspace,
    required ValueChanged<String> onNavigateRoute,
  }) async {
    try {
      final serials = await workspace.db.serialKitDao.lookupSerials(
        workspace.org.id,
        '',
      );
      return buildSerialEntries(
        workspace: workspace,
        serials: serials,
        onNavigateRoute: onNavigateRoute,
      );
    } catch (_) {
      return const [];
    }
  }

  static List<CommandPaletteEntry> buildSerialEntries({
    required ActiveWorkspace workspace,
    required List<InventorySerial> serials,
    required ValueChanged<String> onNavigateRoute,
  }) {
    final productById = {
      for (final p in workspace.catalogStore.allProducts.value) p.id: p,
    };
    return [
      for (final s in serials)
        () {
          final prod = productById[s.productId];
          final sku = prod?.sku ?? s.serialNo;
          return CommandPaletteEntry(
            id: 'serial-${s.id}',
            title: 'Serial ${s.serialNo} · ${prod?.name ?? s.productId}',
            subtitle: '${s.status.label} · Open SKU $sku in Catalog',
            category: 'Serial',
            icon: Icons.qr_code_scanner_outlined,
            searchTerms:
                '${s.serialNo} $sku ${prod?.name ?? ''} ${s.status.wire}',
            onExecute: () => onNavigateRoute(
              '/catalog?tab=products&sku=${Uri.encodeComponent(sku)}',
            ),
          );
        }(),
    ];
  }

  static List<CommandPaletteEntry> buildWorkspaceEntries({
    required ActiveWorkspace workspace,
    required ValueChanged<String> onNavigateRoute,
    List<InventorySerial> serials = const [],
  }) {
    final entries = <CommandPaletteEntry>[
      CommandPaletteEntry(
        id: 'nav-overview',
        title: 'Go to Overview',
        subtitle: 'Warehouse tree, live balances, discrepancies, and ledger',
        category: 'Navigate',
        icon: Icons.account_tree_outlined,
        shortcutHint: '/overview',
        onExecute: () => onNavigateRoute('/overview'),
      ),
      CommandPaletteEntry(
        id: 'nav-pos',
        title: 'Go to POS Register',
        subtitle: 'Scan barcodes, ring up sales, and process returns',
        category: 'Navigate',
        icon: Icons.point_of_sale_outlined,
        shortcutHint: '/pos',
        onExecute: () => onNavigateRoute('/pos'),
      ),
      CommandPaletteEntry(
        id: 'nav-receiving',
        title: 'Go to Receive & Adjust',
        subtitle: 'Inbound supplier receiving and stocktake adjustments',
        category: 'Navigate',
        icon: Icons.inventory_2_outlined,
        shortcutHint: '/receiving',
        onExecute: () => onNavigateRoute('/receiving'),
      ),
      CommandPaletteEntry(
        id: 'nav-transfers',
        title: 'Go to Transfers',
        subtitle: '2-step in-transit dispatches and direct internal moves',
        category: 'Navigate',
        icon: Icons.local_shipping_outlined,
        shortcutHint: '/transfers',
        onExecute: () => onNavigateRoute('/transfers'),
      ),
      CommandPaletteEntry(
        id: 'nav-catalog',
        title: 'Go to Catalog & Setup',
        subtitle: 'Manage nodes, POS terminals, products, UOMs, and team',
        category: 'Navigate',
        icon: Icons.category_outlined,
        shortcutHint: '/catalog',
        onExecute: () => onNavigateRoute('/catalog'),
      ),
      CommandPaletteEntry(
        id: 'nav-settings',
        title: 'Go to Settings & Sync',
        subtitle: 'Outbox health, offline mode, theme, and currency',
        category: 'Navigate',
        icon: Icons.tune_outlined,
        shortcutHint: '/settings',
        onExecute: () => onNavigateRoute('/settings'),
      ),
      CommandPaletteEntry(
        id: 'nav-stocktakes',
        title: 'Go to Stocktakes',
        subtitle: 'Offline cycle-count sessions and atomic variance posting',
        category: 'Navigate',
        icon: Icons.fact_check_outlined,
        shortcutHint: '/stocktakes',
        onExecute: () => onNavigateRoute('/stocktakes'),
      ),
      CommandPaletteEntry(
        id: 'nav-procurement',
        title: 'Go to Procurement',
        subtitle: 'Suppliers, purchase orders, GRN receiving, and PO PDFs',
        category: 'Navigate',
        icon: Icons.shopping_bag_outlined,
        shortcutHint: '/procurement',
        onExecute: () => onNavigateRoute('/procurement'),
      ),
      CommandPaletteEntry(
        id: 'nav-analytics',
        title: 'Go to Analytics & Valuation',
        subtitle:
            'Stock valuation, COGS gross margin, charts, and PDF/CSV exports',
        category: 'Navigate',
        icon: Icons.insights_outlined,
        shortcutHint: '/analytics',
        onExecute: () => onNavigateRoute('/analytics'),
      ),
      // Gene - Dec, 30, 2026: add Wave 2 deep-link destinations to Cmd+K palette
      CommandPaletteEntry(
        id: 'w2-accounts-payable',
        title: 'Accounts Payable',
        subtitle: '3-way vendor invoice matching, payments, and AP aging',
        category: 'Wave 2',
        icon: Icons.receipt_long_outlined,
        searchTerms: 'ap vendor bills supplier invoices aging',
        shortcutHint: '/procurement?tab=ap',
        onExecute: () => onNavigateRoute('/procurement?tab=ap'),
      ),
      CommandPaletteEntry(
        id: 'w2-abc-forecast',
        title: 'ABC & Forecast',
        subtitle: 'Gross-profit Pareto classification and stockout horizon',
        category: 'Wave 2',
        icon: Icons.analytics_outlined,
        searchTerms: 'abc pareto velocity dead stock forecast intelligence',
        shortcutHint: '/analytics?tab=intelligence',
        onExecute: () => onNavigateRoute('/analytics?tab=intelligence'),
      ),
      CommandPaletteEntry(
        id: 'w2-audit-trail',
        title: 'Governance Audit Trail',
        subtitle: 'Searchable security overrides, PIN events, and CSV export',
        category: 'Wave 2',
        icon: Icons.verified_user_outlined,
        searchTerms: 'audit logs governance pin override security',
        shortcutHint: '/settings?panel=audit',
        onExecute: () => onNavigateRoute('/settings?panel=audit'),
      ),
      CommandPaletteEntry(
        id: 'w2-print-labels',
        title: 'Print Barcode Labels',
        subtitle: 'A4 3x8 sticker sheets and 58mm/80mm thermal shelf tags',
        category: 'Wave 2',
        icon: Icons.print_outlined,
        searchTerms: 'barcode labels shelf tag qr print',
        shortcutHint: '/catalog?tab=products&action=labels',
        onExecute: () => onNavigateRoute('/catalog?tab=products&action=labels'),
      ),
      CommandPaletteEntry(
        id: 'w2-auto-replenish',
        title: 'Auto-Replenish',
        subtitle: 'Batch draft POs from par-level and stockout alerts',
        category: 'Wave 2',
        icon: Icons.bolt_rounded,
        searchTerms: 'auto replenish reorder po alerts',
        shortcutHint: '/procurement?tab=po&action=replenish',
        onExecute: () =>
            onNavigateRoute('/procurement?tab=po&action=replenish'),
      ),
      CommandPaletteEntry(
        id: 'act-sync',
        title: 'Sync Now',
        subtitle: 'Push pending offline events and pull latest changes',
        category: 'Action',
        icon: Icons.sync_rounded,
        onExecute: () => workspace.syncStatusStore.syncNow(),
      ),
      CommandPaletteEntry(
        id: 'act-theme',
        title: 'Cycle Theme (System / Light / Dark)',
        subtitle:
            'Current theme: ${workspace.settingsStore.themeMode.value.name}',
        category: 'Action',
        icon: Icons.brightness_6_outlined,
        onExecute: () {
          final current = workspace.settingsStore.themeMode.value;
          final next = switch (current) {
            ThemeMode.system => ThemeMode.light,
            ThemeMode.light => ThemeMode.dark,
            ThemeMode.dark => ThemeMode.system,
          };
          workspace.settingsStore.setThemeMode(next);
        },
      ),
    ];

    for (final node in workspace.accessiblePhysicalNodes) {
      entries.add(
        CommandPaletteEntry(
          id: 'node-${node.id}',
          title: node.name,
          subtitle:
              '${GxFormatters.nodeTypeLabel(node.nodeType)} · ${node.code}',
          category: 'Stock Node',
          icon: Icons.warehouse_outlined,
          searchTerms: '${node.code} ${node.nodeType.wire}',
          onExecute: () {
            workspace.nodeTreeStore.selectNode(node.id);
            onNavigateRoute('/overview?nodeId=${Uri.encodeComponent(node.id)}');
          },
        ),
      );
    }

    final barcodesByProduct = workspace.catalogStore.barcodesByProductId.value;
    final currency = workspace.settingsStore.currencySymbol.value;
    for (final product in workspace.catalogStore.products.value) {
      final codes = (barcodesByProduct[product.id] ?? const [])
          .map((b) => b.barcode)
          .join(' ');
      entries.add(
        CommandPaletteEntry(
          id: 'sku-${product.id}',
          title: '${product.name} (${product.sku})',
          subtitle:
              'Add to POS cart · ${GxFormatters.formatMinor(product.priceMinor, symbol: currency)} / ${product.baseUom}',
          category: 'Product',
          icon: Icons.qr_code_2_outlined,
          searchTerms: '${product.sku} $codes',
          onExecute: () {
            workspace.posCartStore.addProduct(product);
            onNavigateRoute('/pos');
          },
        ),
      );
    }

    // Gene - Dec, 30, 2026: index Customers, Purchase Orders, Supplier Invoices, and Serials
    for (final cust in workspace.crmStore.customers.value) {
      entries.add(
        CommandPaletteEntry(
          id: 'cust-${cust.id}',
          title: '${cust.name} (${cust.code})',
          subtitle:
              '${cust.tier.label} · Loyalty: ${cust.loyaltyPoints} pts · Open Customers',
          category: 'Customer',
          icon: Icons.person_outline_rounded,
          searchTerms:
              '${cust.code} ${cust.tier.wire} ${cust.tier.label} ${cust.email} ${cust.phone}',
          onExecute: () => onNavigateRoute('/catalog?tab=customers'),
        ),
      );
      entries.add(
        CommandPaletteEntry(
          id: 'cust-pos-${cust.id}',
          title: 'Attach ${cust.name} to POS (${cust.code})',
          subtitle: '${cust.tier.label} · Select customer on active register',
          category: 'Customer POS',
          icon: Icons.loyalty_outlined,
          searchTerms:
              '${cust.code} ${cust.tier.wire} ${cust.tier.label} pos attach',
          onExecute: () {
            workspace.posCartStore.selectCustomer(cust);
            onNavigateRoute('/pos');
          },
        ),
      );
    }

    final supplierById = {
      for (final s in workspace.warehouseOpsStore.suppliers.value) s.id: s,
    };
    for (final po in workspace.warehouseOpsStore.purchaseOrders.value) {
      final supName = supplierById[po.supplierId]?.name ?? po.supplierId;
      entries.add(
        CommandPaletteEntry(
          id: 'po-${po.id}',
          title: '${po.poNo} · $supName',
          subtitle: '${po.status.label} · Open Purchase Order',
          category: 'Purchase Order',
          icon: Icons.shopping_bag_outlined,
          searchTerms: '${po.poNo} $supName ${po.status.label}',
          onExecute: () => onNavigateRoute(
            '/procurement?tab=po&poId=${Uri.encodeComponent(po.id)}',
          ),
        ),
      );
    }

    for (final inv in workspace.apAuditStore.invoices.value) {
      final supName = supplierById[inv.supplierId]?.name ?? inv.supplierId;
      entries.add(
        CommandPaletteEntry(
          id: 'inv-${inv.id}',
          title: '${inv.invoiceNo} · $supName',
          subtitle:
              '${inv.status.label} · Balance: ${GxFormatters.formatMinor(inv.balanceDueMinor, symbol: currency)}',
          category: 'AP Invoice',
          icon: Icons.receipt_long_outlined,
          searchTerms: '${inv.invoiceNo} $supName ${inv.status.label}',
          onExecute: () => onNavigateRoute(
            '/procurement?tab=ap&invoiceId=${Uri.encodeComponent(inv.id)}',
          ),
        ),
      );
    }

    if (serials.isNotEmpty) {
      entries.addAll(
        buildSerialEntries(
          workspace: workspace,
          serials: serials,
          onNavigateRoute: onNavigateRoute,
        ),
      );
    }

    return entries;
  }

  @override
  State<CommandPaletteDialog> createState() => _CommandPaletteDialogState();
}

class _CommandPaletteDialogState extends State<CommandPaletteDialog> {
  final _queryCtrl = TextEditingController();
  final _focusNode = FocusNode();
  int _selectedIndex = 0;
  List<CommandPaletteEntry> _extraEntries = const [];

  @override
  void initState() {
    super.initState();
    final loader = widget.loadExtraEntries;
    if (loader != null) {
      loader().then((extra) {
        if (!mounted || extra.isEmpty) return;
        setState(() => _extraEntries = extra);
      });
    }
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  List<CommandPaletteEntry> get _filtered {
    final q = _queryCtrl.text.trim();
    final all = _extraEntries.isEmpty
        ? widget.entries
        : [...widget.entries, ..._extraEntries];
    return all.where((e) => e.matches(q)).take(20).toList();
  }

  void _runEntry(CommandPaletteEntry entry) {
    Navigator.of(context).pop();
    entry.onExecute();
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final results = _filtered;
    if (event.logicalKey == LogicalKeyboardKey.arrowDown &&
        results.isNotEmpty) {
      setState(() => _selectedIndex = (_selectedIndex + 1) % results.length);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp && results.isNotEmpty) {
      setState(
        () => _selectedIndex =
            (_selectedIndex - 1 + results.length) % results.length,
      );
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter && results.isNotEmpty) {
      final idx = _selectedIndex.clamp(0, results.length - 1);
      _runEntry(results[idx]);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final results = _filtered;
    final activeIdx = results.isEmpty
        ? 0
        : _selectedIndex.clamp(0, results.length - 1);

    return Dialog(
      child: Focus(
        onKeyEvent: _handleKey,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 540),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  key: const ValueKey('command-palette-input'),
                  controller: _queryCtrl,
                  focusNode: _focusNode,
                  autofocus: true,
                  onChanged: (_) => setState(() => _selectedIndex = 0),
                  onSubmitted: (_) {
                    if (results.isNotEmpty) _runEntry(results[activeIdx]);
                  },
                  decoration: InputDecoration(
                    hintText:
                        'Jump to screen, warehouse node, SKU, or barcode...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                      tooltip: 'Close command palette',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: results.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Text(
                            'No matching routes, nodes, SKUs, or actions.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: results.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 6),
                          itemBuilder: (context, i) {
                            final item = results[i];
                            final selected = i == activeIdx;
                            return NeumorphicSurface(
                              recessed: selected,
                              borderRadius: AppTheme.controlRadius,
                              borderColor: selected ? scheme.primary : null,
                              padding: EdgeInsets.zero,
                              child: ListTile(
                                key: ValueKey('cmd-${item.id}'),
                                dense: true,
                                selected: selected,
                                leading: Icon(
                                  item.icon,
                                  size: 20,
                                  color: selected
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                ),
                                title: Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  item.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: GenexyncStatusBadge(
                                  label: item.category,
                                  color: selected
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                ),
                                onTap: () => _runEntry(item),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tip: Use arrow keys and Enter to run, Esc to dismiss.',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
