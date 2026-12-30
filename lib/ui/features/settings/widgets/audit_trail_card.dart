// Gene - Dec, 30, 2026: searchable and filterable governance audit trail card with CSV export
import 'package:flutter/services.dart';
import 'package:genexync/core/models/serial_kit_models.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
// Gene - Dec, 30, 2026: auto-refresh audit trail when SyncStatusStore completes a sync cycle
import 'package:signals_flutter/signals_flutter.dart';

class AuditTrailCard extends StatefulWidget {
  const AuditTrailCard({super.key, required this.workspace});

  final ActiveWorkspace workspace;

  @override
  State<AuditTrailCard> createState() => _AuditTrailCardState();
}

class _AuditTrailCardState extends State<AuditTrailCard> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _selectedAction = '';
  List<AuditLogEntry> _localLogs = const [];
  List<AuditLogEntry> _remoteLogs = const [];
  bool _loading = false;
  EffectCleanup? _syncEffect;

  @override
  void initState() {
    super.initState();
    var first = true;
    _syncEffect = effect(() {
      widget.workspace.syncStatusStore.lastSyncedAt.value;
      if (first) {
        first = false;
        return;
      }
      _refresh();
    });
    _refresh();
  }

  @override
  void dispose() {
    _syncEffect?.call();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final ws = widget.workspace;
    try {
      final local = await ws.db.serialKitDao.getAuditLogs(
        ws.org.id,
        limit: 200,
      );
      if (mounted) setState(() => _localLogs = local);
    } catch (_) {}

    final offlineMode = ws.settingsStore.offlineModeEnabled.value;
    final online = await (ws.connectivity?.isOnline() ?? Future.value(true));
    if (!ws.isDemoMode && (offlineMode || !online)) return;

    if (mounted) setState(() => _loading = true);
    try {
      final fetched = await ws.adminService.listAuditLogs(
        orgId: ws.org.id,
        limit: 200,
      );
      if (!mounted) return;
      setState(() => _remoteLogs = fetched);
    } catch (_) {
      // Keep local Drift audit entries when remote fetch fails.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _csvCell(String raw) {
    final escaped = raw.replaceAll('"', '""');
    return '"$escaped"';
  }

  Future<void> _copyCsv(List<AuditLogEntry> entries) async {
    final buf = StringBuffer()
      ..writeln(
        'occurred_at,action,entity_type,entity_id,actor_user_id,authorizer_user_id,summary',
      );
    for (final e in entries) {
      buf.writeln(
        [
          _csvCell(e.occurredAt.toUtc().toIso8601String()),
          _csvCell(e.action),
          _csvCell(e.entityType),
          _csvCell(e.entityId),
          _csvCell(e.actorUserId ?? ''),
          _csvCell(e.authorizerUserId ?? ''),
          _csvCell(e.summary),
        ].join(','),
      );
    }
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied ${entries.length} audit row(s) as CSV.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Builder(
      builder: (context) {
        final mergedMap = <String, AuditLogEntry>{
          for (final l in _localLogs) l.id: l,
          for (final r in _remoteLogs) r.id: r,
        };
        final allLogs = mergedMap.values.toList()
          ..sort((a, b) {
            final cmp = b.occurredAt.compareTo(a.occurredAt);
            return cmp != 0 ? cmp : b.syncSeq.compareTo(a.syncSeq);
          });

        final actions = <String>{for (final l in allLogs) l.action}.toList()
          ..sort();
        if (_selectedAction.isNotEmpty && !actions.contains(_selectedAction)) {
          _selectedAction = '';
        }

        final q = _searchQuery.trim().toLowerCase();
        final filtered = allLogs.where((l) {
          if (_selectedAction.isNotEmpty && l.action != _selectedAction) {
            return false;
          }
          if (q.isEmpty) return true;
          return l.action.toLowerCase().contains(q) ||
              l.summary.toLowerCase().contains(q) ||
              l.entityType.toLowerCase().contains(q) ||
              l.entityId.toLowerCase().contains(q) ||
              (l.actorUserId?.toLowerCase().contains(q) ?? false) ||
              (l.authorizerUserId?.toLowerCase().contains(q) ?? false);
        }).toList();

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
                      'Governance Audit Trail (${filtered.length})',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        key: const ValueKey('audit-refresh-btn'),
                        onPressed: _loading ? null : _refresh,
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: Text(_loading ? 'Loading...' : 'Refresh'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('audit-copy-csv-btn'),
                        onPressed: filtered.isEmpty
                            ? null
                            : () => _copyCsv(filtered),
                        icon: const Icon(Icons.copy_all_outlined, size: 16),
                        label: const Text('Copy Audit CSV'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: 280,
                    child: TextField(
                      key: const ValueKey('audit-search-input'),
                      controller: _searchCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Search action, summary, or user',
                        prefixIcon: Icon(Icons.search, size: 18),
                        isDense: true,
                      ),
                      onChanged: (v) => setState(() => _searchQuery = v),
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      key: const ValueKey('audit-action-filter'),
                      initialValue: _selectedAction,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Filter Action',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('All Actions'),
                        ),
                        for (final a in actions)
                          DropdownMenuItem(value: a, child: Text(a)),
                      ],
                      onChanged: (v) =>
                          setState(() => _selectedAction = v ?? ''),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                Text(
                  'No audit events match the current filter.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                )
              else
                for (final entry in filtered.take(30))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: NeumorphicSurface(
                      recessed: true,
                      borderRadius: AppTheme.controlRadius,
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              GenexyncStatusBadge(
                                label: entry.action,
                                color: scheme.primary,
                              ),
                              Text(
                                entry.occurredAt
                                    .toLocal()
                                    .toIso8601String()
                                    .substring(0, 19)
                                    .replaceFirst('T', ' '),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            entry.summary.isNotEmpty
                                ? entry.summary
                                : '${entry.entityType} (${entry.entityId})',
                            style: theme.textTheme.bodySmall,
                          ),
                          if (entry.actorUserId != null ||
                              entry.authorizerUserId != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (entry.actorUserId != null)
                                  'Actor: ${entry.actorUserId}',
                                if (entry.authorizerUserId != null)
                                  'Authorizer: ${entry.authorizerUserId}',
                              ].join(' · '),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}
