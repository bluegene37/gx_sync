// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/state/settings_store.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
// Gene - Dec, 25, 2026: wire synced OrgSettingsCard and OutboxInspectorCard into Settings & Sync screen
import 'package:genexync/ui/features/settings/widgets/org_settings_card.dart';
import 'package:genexync/ui/features/settings/widgets/outbox_inspector_card.dart';
// Gene - Dec, 30, 2026: wire thermal printer/PINs card and governance audit trail card
import 'package:genexync/ui/features/settings/widgets/audit_trail_card.dart';
import 'package:genexync/ui/features/settings/widgets/printer_and_pins_card.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

// import 'package:gx_sync/core/state/settings_store.dart';
// import 'package:gx_sync/core/state/workspace_session_store.dart';
// import 'package:gx_sync/ui/theme/app_theme.dart';
// import 'package:gx_sync/ui/widgets/neumorphic_surface.dart';

class SettingsSyncScreen extends StatefulWidget {
  // Gene - Dec, 30, 2026: support parameterized panel (sync/org/printer/outbox/audit) deep-link hydration
  const SettingsSyncScreen({
    super.key,
    required this.workspace,
    required this.sessionStore,
    this.initialPanel,
  });

  final ActiveWorkspace workspace;
  final WorkspaceSessionStore sessionStore;
  final String? initialPanel;

  @override
  State<SettingsSyncScreen> createState() => _SettingsSyncScreenState();
}

class _SettingsSyncScreenState extends State<SettingsSyncScreen> {
  final _syncPanelKey = GlobalKey();
  final _outboxPanelKey = GlobalKey();
  final _orgPanelKey = GlobalKey();
  final _printerPanelKey = GlobalKey();
  final _auditPanelKey = GlobalKey();
  String? _activePanel;

  @override
  void initState() {
    super.initState();
    _applyPanel(widget.initialPanel, isInit: true);
  }

  @override
  void didUpdateWidget(covariant SettingsSyncScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialPanel != widget.initialPanel) {
      _applyPanel(widget.initialPanel, isInit: false);
    }
  }

  void _applyPanel(String? rawPanel, {required bool isInit}) {
    final panel = rawPanel?.trim().toLowerCase();
    final valid =
        const {'sync', 'outbox', 'org', 'printer', 'audit'}.contains(panel)
        ? panel
        : null;
    if (isInit) {
      _activePanel = valid;
    } else {
      setState(() => _activePanel = valid);
    }
    if (valid == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final key = switch (valid) {
        'sync' => _syncPanelKey,
        'outbox' => _outboxPanelKey,
        'org' => _orgPanelKey,
        'printer' => _printerPanelKey,
        'audit' => _auditPanelKey,
        _ => null,
      };
      final ctx = key?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 220),
        );
      }
    });
  }

  Widget _wrapPanel({
    required String name,
    required GlobalKey panelKey,
    required Color primaryColor,
    required Widget child,
  }) {
    final active = _activePanel == name;
    return Container(
      key: ValueKey('settings-panel-$name'),
      decoration: active
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.cardRadius + 2),
              border: Border.all(color: primaryColor, width: 1.5),
            )
          : null,
      child: KeyedSubtree(key: panelKey, child: child),
    );
  }

  Future<void> _toggleOfflineMode(bool enabled) async {
    try {
      await widget.workspace.settingsStore.setOfflineModeEnabled(enabled);
    } on PendingSyncEventsException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(GxFormatters.friendlyError(err))));
    }
  }

  // Gene - Dec, 25, 2026: warn before signing out while offline outbox events are still unsynced
  Future<void> _handleSignOut() async {
    final ws = widget.workspace;
    final pending = ws.syncStatusStore.pendingCount.value;
    if (pending <= 0) {
      await widget.sessionStore.signOut();
      return;
    }

    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unsynced Offline Events'),
        content: Text(
          'You have $pending queued offline event(s) not synced yet. '
          'Signing out will clear local cached data on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('cancel'),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop('discard'),
            child: const Text('Discard & Sign Out'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop('sync'),
            child: const Text('Sync & Sign Out'),
          ),
        ],
      ),
    );
    if (!mounted || action == null || action == 'cancel') return;

    if (action == 'sync') {
      await ws.syncStatusStore.syncNow();
      if (!mounted) return;
      final remaining = ws.syncStatusStore.pendingCount.value;
      if (remaining > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Still $remaining unsynced event(s). Connect to the internet or choose Discard & Sign Out.',
            ),
          ),
        );
        return;
      }
    }

    await widget.sessionStore.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Gene - Dec, 8, 2026: rename GxStatusColors to GenexyncStatusColors
    final statusColors = GenexyncStatusColors.of(context);
    // final statusColors = GxStatusColors.of(context);
    final ws = widget.workspace;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: SignalBuilder(
            builder: (context) {
              final isOnline = ws.syncStatusStore.isOnline.value;
              final isSyncing = ws.syncStatusStore.isSyncing.value;
              final pending = ws.syncStatusStore.pendingCount.value;
              final failed = ws.syncStatusStore.failedEvents.value;
              final lastSync = ws.syncStatusStore.lastSyncedAt.value;
              final lastError = ws.syncStatusStore.lastError.value;
              final offlineOn = ws.settingsStore.offlineModeEnabled.value;
              final updating = ws.settingsStore.isUpdatingOfflineMode.value;
              final mode = ws.settingsStore.themeMode.value;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _wrapPanel(
                    name: 'sync',
                    panelKey: _syncPanelKey,
                    primaryColor: scheme.primary,
                    child: NeumorphicSurface(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Gene - Dec, 25, 2026: stretch header Wrap so Sync Now right-aligns cleanly across the card
                          SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    'Sync Engine & Outbox',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                                FilledButton.icon(
                                  onPressed: isSyncing
                                      ? null
                                      : () => ws.syncStatusStore.syncNow(),
                                  icon: const Icon(
                                    Icons.sync_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    isSyncing ? 'Syncing...' : 'Sync Now',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Semantics(
                            container: true,
                            liveRegion: true,
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                GenexyncStatusBadge(
                                  label: isOnline ? 'Online' : 'Offline',
                                  color: isOnline
                                      ? statusColors.synced
                                      : statusColors.critical,
                                ),
                                GenexyncStatusBadge(
                                  label: '$pending pending outbox',
                                  color: pending > 0
                                      ? statusColors.warning
                                      : statusColors.synced,
                                ),
                                if (failed.isNotEmpty)
                                  GenexyncStatusBadge(
                                    label: '${failed.length} failed',
                                    color: statusColors.critical,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            lastSync == null
                                ? 'Last synced: never'
                                : 'Last synced: ${lastSync.toLocal().toIso8601String().substring(0, 19).replaceFirst('T', ' ')}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          if (lastError != null) ...[
                            const SizedBox(height: 8),
                            Semantics(
                              container: true,
                              liveRegion: true,
                              child: Text(
                                'Last error: ${GxFormatters.friendlyError(lastError)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: statusColors.critical,
                                ),
                              ),
                            ),
                          ],
                          if (ws.demoConnectivity != null) ...[
                            const Divider(height: 22),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(
                                'Simulate Network Offline (Demo)',
                              ),
                              subtitle: const Text(
                                'Test Online-Only blocking vs Offline Mode queueing without disconnecting Wi-Fi.',
                              ),
                              value: !isOnline,
                              onChanged: (simulateOffline) => ws
                                  .demoConnectivity!
                                  .setOnline(!simulateOffline),
                            ),
                          ],
                          if (failed.isNotEmpty) ...[
                            const Divider(height: 22),
                            Text(
                              'Rejected Outbox Events',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: statusColors.critical,
                              ),
                            ),
                            const SizedBox(height: 8),
                            for (final row in failed)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: NeumorphicSurface(
                                  recessed: true,
                                  borderRadius: AppTheme.controlRadius,
                                  padding: const EdgeInsets.all(10),
                                  // Gene - Dec, 20, 2026: add Retry and Dismiss buttons on failed outbox items
                                  child: Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      Text(
                                        '${row.eventType}: ${row.errorMessage ?? 'Rejected'}',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          TextButton.icon(
                                            onPressed: () async {
                                              await ws.db.syncOutboxDao
                                                  .retryFailedEvent(
                                                    row.idempotencyKey,
                                                  );
                                              await ws.syncStatusStore
                                                  .syncNow();
                                            },
                                            icon: const Icon(
                                              Icons.refresh_rounded,
                                              size: 15,
                                            ),
                                            label: const Text('Retry'),
                                          ),
                                          TextButton(
                                            onPressed: () => ws.db.syncOutboxDao
                                                .dismissFailedEvent(
                                                  row.idempotencyKey,
                                                ),
                                            child: const Text('Dismiss'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _wrapPanel(
                    name: 'outbox',
                    panelKey: _outboxPanelKey,
                    primaryColor: scheme.primary,
                    child: OutboxInspectorCard(workspace: ws),
                  ),
                  const SizedBox(height: 16),
                  NeumorphicSurface(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'Device Settings',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Offline Mode'),
                          subtitle: Text(
                            offlineOn
                                ? 'Enabled: sales and transfers queue locally in Drift and sync on reconnect.'
                                : 'Off (Online-Only): requires internet and writes directly to Supabase.',
                          ),
                          value: offlineOn,
                          onChanged: updating ? null : _toggleOfflineMode,
                        ),
                        const Divider(height: 20),
                        Text(
                          'Theme',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        // Gene - Dec, 25, 2026: omit segment icons on compact phones so System never breaks mid-word
                        Builder(
                          builder: (context) {
                            final isCompact =
                                MediaQuery.sizeOf(context).width < 480;
                            return SegmentedButton<ThemeMode>(
                              showSelectedIcon: !isCompact,
                              segments: [
                                ButtonSegment(
                                  value: ThemeMode.system,
                                  label: const Text('System'),
                                  icon: isCompact
                                      ? null
                                      : const Icon(
                                          Icons.brightness_auto_outlined,
                                          size: 16,
                                        ),
                                ),
                                ButtonSegment(
                                  value: ThemeMode.light,
                                  label: const Text('Light'),
                                  icon: isCompact
                                      ? null
                                      : const Icon(
                                          Icons.light_mode_outlined,
                                          size: 16,
                                        ),
                                ),
                                ButtonSegment(
                                  value: ThemeMode.dark,
                                  label: const Text('Dark'),
                                  icon: isCompact
                                      ? null
                                      : const Icon(
                                          Icons.dark_mode_outlined,
                                          size: 16,
                                        ),
                                ),
                              ],
                              selected: {mode},
                              onSelectionChanged: (sel) =>
                                  ws.settingsStore.setThemeMode(sel.first),
                            );
                          },
                        ),
                        // SegmentedButton<ThemeMode>(
                        //   segments: const [
                        //     ButtonSegment(
                        //       value: ThemeMode.system,
                        //       label: Text('System'),
                        //       icon: Icon(
                        //         Icons.brightness_auto_outlined,
                        //         size: 16,
                        //       ),
                        //     ),
                        //     ButtonSegment(
                        //       value: ThemeMode.light,
                        //       label: Text('Light'),
                        //       icon: Icon(Icons.light_mode_outlined, size: 16),
                        //     ),
                        //     ButtonSegment(
                        //       value: ThemeMode.dark,
                        //       label: Text('Dark'),
                        //       icon: Icon(Icons.dark_mode_outlined, size: 16),
                        //     ),
                        //   ],
                        //   selected: {mode},
                        //   onSelectionChanged: (sel) =>
                        //       ws.settingsStore.setThemeMode(sel.first),
                        // ),
                        // Gene - Dec, 20, 2026: add currency symbol selector and show persistent device id
                        const Divider(height: 22),
                        Text(
                          'Currency Symbol',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        // Gene - Dec, 25, 2026: replace chip label semantics cleanly without double announcement
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final entry in const <(String, String)>[
                              (r'$', r'US Dollar ($)'),
                              ('₱', 'Philippine Peso (₱)'),
                              ('€', 'Euro (€)'),
                              ('£', 'British Pound (£)'),
                              ('¥', 'Japanese Yen (¥)'),
                            ])
                              ChoiceChip(
                                label: Semantics(
                                  label: entry.$2,
                                  excludeSemantics: true,
                                  child: Text(entry.$1),
                                ),
                                tooltip: entry.$2,
                                selected:
                                    ws.settingsStore.currencySymbol.value ==
                                    entry.$1,
                                onSelected: (_) => ws.settingsStore
                                    .setCurrencySymbol(entry.$1),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Device ID: ${ws.deviceId}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontFamily: 'monospace',
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _wrapPanel(
                    name: 'org',
                    panelKey: _orgPanelKey,
                    primaryColor: scheme.primary,
                    child: OrgSettingsCard(workspace: ws),
                  ),
                  const SizedBox(height: 16),
                  _wrapPanel(
                    name: 'printer',
                    panelKey: _printerPanelKey,
                    primaryColor: scheme.primary,
                    child: PrinterAndPinsCard(workspace: ws),
                  ),
                  const SizedBox(height: 16),
                  _wrapPanel(
                    name: 'audit',
                    panelKey: _auditPanelKey,
                    primaryColor: scheme.primary,
                    child: AuditTrailCard(workspace: ws),
                  ),
                  const SizedBox(height: 16),
                  NeumorphicSurface(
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
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    ws.org.name,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                                Text(
                                  '${ws.isDemoMode ? 'Local Demo Workspace' : 'Supabase Cloud'} · Role: ${ws.org.role}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            OutlinedButton.icon(
                              onPressed: _handleSignOut,
                              // onPressed: widget.sessionStore.signOut,
                              icon: const Icon(Icons.logout_rounded, size: 16),
                              label: Text(
                                ws.isDemoMode ? 'Exit Demo' : 'Sign Out',
                              ),
                            ),
                          ],
                        ),
                        if (!ws.isDemoMode &&
                            widget.sessionStore.availableOrgs.value.length >
                                1) ...[
                          const Divider(height: 22),
                          Text(
                            'Switch Organization',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          for (final org
                              in widget.sessionStore.availableOrgs.value)
                            ListTile(
                              dense: true,
                              selected: org.id == ws.org.id,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                org.id == ws.org.id
                                    ? Icons.check_circle_rounded
                                    : Icons.business_outlined,
                                size: 18,
                                color: org.id == ws.org.id
                                    ? statusColors.synced
                                    : scheme.onSurfaceVariant,
                              ),
                              title: Text(org.name),
                              subtitle: Text('${org.slug} · ${org.role}'),
                              onTap: org.id == ws.org.id
                                  ? null
                                  : () => widget.sessionStore.switchSupabaseOrg(
                                      org,
                                    ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
