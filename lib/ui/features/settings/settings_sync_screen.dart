// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/state/settings_store.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';
// import 'package:gx_sync/core/state/settings_store.dart';
// import 'package:gx_sync/core/state/workspace_session_store.dart';
// import 'package:gx_sync/ui/theme/app_theme.dart';
// import 'package:gx_sync/ui/widgets/neumorphic_surface.dart';

class SettingsSyncScreen extends StatefulWidget {
  const SettingsSyncScreen({
    super.key,
    required this.workspace,
    required this.sessionStore,
  });

  final ActiveWorkspace workspace;
  final WorkspaceSessionStore sessionStore;

  @override
  State<SettingsSyncScreen> createState() => _SettingsSyncScreenState();
}

class _SettingsSyncScreenState extends State<SettingsSyncScreen> {
  Future<void> _toggleOfflineMode(bool enabled) async {
    try {
      await widget.workspace.settingsStore.setOfflineModeEnabled(enabled);
    } on PendingSyncEventsException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.toString())),
      );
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
                  NeumorphicSurface(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Sync Engine & Outbox',
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            FilledButton.icon(
                              onPressed: isSyncing
                                  ? null
                                  : () => ws.syncStatusStore.syncNow(),
                              icon: const Icon(Icons.sync_rounded, size: 16),
                              label: Text(isSyncing ? 'Syncing...' : 'Sync Now'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            // Gene - Dec, 8, 2026: rename GxStatusBadge to GenexyncStatusBadge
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
                            // GxStatusBadge(
                            //   label: isOnline ? 'Online' : 'Offline',
                            //   color: isOnline
                            //       ? statusColors.synced
                            //       : statusColors.critical,
                            // ),
                            // GxStatusBadge(
                            //   label: '$pending pending outbox',
                            //   color: pending > 0
                            //       ? statusColors.warning
                            //       : statusColors.synced,
                            // ),
                            // if (failed.isNotEmpty)
                            //   GxStatusBadge(
                            //     label: '${failed.length} failed',
                            //     color: statusColors.critical,
                            //   ),
                          ],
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
                          Text(
                            'Last error: $lastError',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: statusColors.critical,
                            ),
                          ),
                        ],
                        if (ws.demoConnectivity != null) ...[
                          const Divider(height: 22),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Simulate Network Offline (Demo)'),
                            subtitle: const Text(
                              'Test Online-Only blocking vs Offline Mode queueing without disconnecting Wi-Fi.',
                            ),
                            value: !isOnline,
                            onChanged: (simulateOffline) =>
                                ws.demoConnectivity!.setOnline(!simulateOffline),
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
                                  crossAxisAlignment: WrapCrossAlignment.center,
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
                                            await ws.syncStatusStore.syncNow();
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
                  const SizedBox(height: 16),
                  NeumorphicSurface(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Device Settings',
                          style: theme.textTheme.titleMedium,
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
                        SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text('System'),
                              icon: Icon(
                                Icons.brightness_auto_outlined,
                                size: 16,
                              ),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text('Light'),
                              icon: Icon(Icons.light_mode_outlined, size: 16),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text('Dark'),
                              icon: Icon(Icons.dark_mode_outlined, size: 16),
                            ),
                          ],
                          selected: {mode},
                          onSelectionChanged: (sel) =>
                              ws.settingsStore.setThemeMode(sel.first),
                        ),
                        // Gene - Dec, 20, 2026: add currency symbol selector and show persistent device id
                        const Divider(height: 22),
                        Text(
                          'Currency Symbol',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final symbol in [r'$', '₱', '€', '£', '¥'])
                              ChoiceChip(
                                label: Text(symbol),
                                selected:
                                    ws.settingsStore.currencySymbol.value ==
                                        symbol,
                                onSelected: (_) => ws.settingsStore
                                    .setCurrencySymbol(symbol),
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
                  NeumorphicSurface(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ws.org.name,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  Text(
                                    '${ws.isDemoMode ? 'Local Demo Workspace' : 'Supabase Cloud'} · Role: ${ws.org.role}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: widget.sessionStore.signOut,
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
                                  : () => widget.sessionStore
                                      .switchSupabaseOrg(org),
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
