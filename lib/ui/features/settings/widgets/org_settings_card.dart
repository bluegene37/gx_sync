// Gene - Dec, 25, 2026: synced organization settings card (currency, tax basis points, receipt copy, reorder defaults)
import 'package:flutter/services.dart';
import 'package:genexync/core/models/org_settings.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

class OrgSettingsCard extends StatefulWidget {
  const OrgSettingsCard({super.key, required this.workspace});

  final ActiveWorkspace workspace;

  @override
  State<OrgSettingsCard> createState() => _OrgSettingsCardState();
}

class _OrgSettingsCardState extends State<OrgSettingsCard> {
  final _currencyCodeCtrl = TextEditingController();
  final _currencySymbolCtrl = TextEditingController();
  final _taxPctCtrl = TextEditingController();
  final _receiptHeaderCtrl = TextEditingController();
  final _receiptFooterCtrl = TextEditingController();
  final _lowStockCtrl = TextEditingController();
  final _skuPrefixCtrl = TextEditingController();

  bool _taxInclusive = false;
  bool _saving = false;
  int _lastSyncedSeq = -1;

  @override
  void dispose() {
    _currencyCodeCtrl.dispose();
    _currencySymbolCtrl.dispose();
    _taxPctCtrl.dispose();
    _receiptHeaderCtrl.dispose();
    _receiptFooterCtrl.dispose();
    _lowStockCtrl.dispose();
    _skuPrefixCtrl.dispose();
    super.dispose();
  }

  void _hydrateFrom(OrgSettings s) {
    if (_lastSyncedSeq == s.syncSeq && _currencyCodeCtrl.text.isNotEmpty) {
      return;
    }
    _lastSyncedSeq = s.syncSeq;
    _currencyCodeCtrl.text = s.currencyCode;
    _currencySymbolCtrl.text = s.currencySymbol;
    _taxPctCtrl.text = (s.defaultTaxRateBps / 100).toStringAsFixed(2);
    _taxInclusive = s.taxInclusive;
    _receiptHeaderCtrl.text = s.receiptHeader;
    _receiptFooterCtrl.text = s.receiptFooter;
    _lowStockCtrl.text = '${s.lowStockDefaultThreshold}';
    _skuPrefixCtrl.text = s.skuPrefix;
  }

  int? _parseTaxBps(String raw) {
    final cleaned = raw.trim().replaceAll('%', '');
    if (cleaned.isEmpty) return 0;
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed < 0 || parsed > 100) return null;
    return (parsed * 100).round();
  }

  Future<void> _save(OrgSettings current) async {
    final bps = _parseTaxBps(_taxPctCtrl.text);
    final lowStock = int.tryParse(_lowStockCtrl.text.trim());
    if (bps == null) {
      _showSnack('Enter a tax rate between 0 and 100%.');
      return;
    }
    if (lowStock == null || lowStock < 0) {
      _showSnack('Low-stock default threshold must be 0 or greater.');
      return;
    }

    setState(() => _saving = true);
    try {
      final next = current.copyWith(
        currencyCode: _currencyCodeCtrl.text.trim().isEmpty
            ? 'USD'
            : _currencyCodeCtrl.text.trim().toUpperCase(),
        currencySymbol: _currencySymbolCtrl.text.trim().isEmpty
            ? r'$'
            : _currencySymbolCtrl.text.trim(),
        defaultTaxRateBps: bps,
        taxInclusive: _taxInclusive,
        receiptHeader: _receiptHeaderCtrl.text.trim(),
        receiptFooter: _receiptFooterCtrl.text.trim(),
        lowStockDefaultThreshold: lowStock,
        skuPrefix: _skuPrefixCtrl.text.trim().isEmpty
            ? 'SKU'
            : _skuPrefixCtrl.text.trim().toUpperCase(),
      );
      await widget.workspace.runAdminAction(
        (admin) => admin.upsertOrgSettings(next),
      );
      await widget.workspace.settingsStore.setCurrencySymbol(
        next.currencySymbol,
      );
      _showSnack('Organization settings synced.');
    } catch (err) {
      _showSnack('Save failed: ${GxFormatters.friendlyError(err)}');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ws = widget.workspace;
    final canEdit = ws.canManageRoles;

    return SignalBuilder(
      builder: (context) {
        final s = ws.orgSettingsStore.settings.value;
        _hydrateFrom(s);

        return NeumorphicSurface(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Organization Settings (Synced)',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  if (canEdit)
                    FilledButton.icon(
                      key: const ValueKey('save-org-settings-button'),
                      onPressed: _saving ? null : () => _save(s),
                      icon: const Icon(Icons.save_outlined, size: 16),
                      label: Text(_saving ? 'Saving...' : 'Save Org Settings'),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                canEdit
                    ? 'Applies across all warehouses and POS terminals in ${ws.org.name}.'
                    : 'Read-only for ${ws.org.role}. Owners and admins manage org-wide settings.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: 140,
                    child: TextFormField(
                      controller: _currencyCodeCtrl,
                      enabled: canEdit,
                      decoration: const InputDecoration(
                        labelText: 'Currency Code',
                        hintText: 'USD',
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 120,
                    child: TextFormField(
                      controller: _currencySymbolCtrl,
                      enabled: canEdit,
                      decoration: const InputDecoration(
                        labelText: 'Symbol',
                        hintText: r'$',
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: TextFormField(
                      key: const ValueKey('org-tax-rate-field'),
                      controller: _taxPctCtrl,
                      enabled: canEdit,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Default Tax (%)',
                        hintText: '8.00',
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 150,
                    child: TextFormField(
                      controller: _lowStockCtrl,
                      enabled: canEdit,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Low Stock Par',
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 140,
                    child: TextFormField(
                      controller: _skuPrefixCtrl,
                      enabled: canEdit,
                      decoration: const InputDecoration(
                        labelText: 'SKU Prefix',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tax-Inclusive Catalog Prices'),
                subtitle: const Text(
                  'When on, catalog prices already include tax (VAT extracted at checkout).',
                ),
                value: _taxInclusive,
                onChanged: canEdit
                    ? (v) => setState(() => _taxInclusive = v)
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _receiptHeaderCtrl,
                enabled: canEdit,
                decoration: const InputDecoration(
                  labelText: 'Receipt Header',
                  hintText: 'Store name, address, or tax ID',
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _receiptFooterCtrl,
                enabled: canEdit,
                decoration: const InputDecoration(
                  labelText: 'Receipt Footer',
                  hintText: 'Thank you for your business.',
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
