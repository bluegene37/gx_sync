// Gene - Dec, 25, 2026: global Cmd+K / Ctrl+K command palette for navigation, SKU/barcode lookup, and quick actions
import 'package:flutter/services.dart';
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
  const CommandPaletteDialog({super.key, required this.entries});

  final List<CommandPaletteEntry> entries;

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
      builder: (_) => CommandPaletteDialog(entries: entries),
    );
  }

  static List<CommandPaletteEntry> buildWorkspaceEntries({
    required ActiveWorkspace workspace,
    required ValueChanged<String> onNavigateRoute,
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
            onNavigateRoute('/overview');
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

    return entries;
  }

  @override
  State<CommandPaletteDialog> createState() => _CommandPaletteDialogState();
}

class _CommandPaletteDialogState extends State<CommandPaletteDialog> {
  final _queryCtrl = TextEditingController();
  final _focusNode = FocusNode();
  int _selectedIndex = 0;

  @override
  void dispose() {
    _queryCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  List<CommandPaletteEntry> get _filtered {
    final q = _queryCtrl.text.trim();
    return widget.entries.where((e) => e.matches(q)).take(20).toList();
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
