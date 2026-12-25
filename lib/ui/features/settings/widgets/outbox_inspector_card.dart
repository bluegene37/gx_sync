// Gene - Dec, 25, 2026: Outbox & Conflict Inspector card showing Realtime telemetry, pending queue, decoded payloads, and edit-and-retry
import 'dart:convert';

import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/services/realtime_sync_listener.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

class OutboxInspectorCard extends StatelessWidget {
  const OutboxInspectorCard({super.key, required this.workspace});

  final ActiveWorkspace workspace;

  String _summarizeEvent(SyncOutboxRow row) {
    try {
      final decoded = jsonDecode(row.payloadJson);
      if (decoded is Map) {
        final payload = decoded['payload'];
        if (payload is Map) {
          final lines = payload['lines'];
          final lineCount = lines is List ? lines.length : null;
          if (row.eventType == 'pos_sale') {
            final receipt = payload['receipt_no'] ?? '';
            final total = (payload['total_minor'] as num?)?.toInt() ?? 0;
            final sym = workspace.settingsStore.currencySymbol.value;
            return '$receipt · ${lineCount ?? 0} line(s) · ${GxFormatters.formatMinor(total, symbol: sym)}';
          }
          if (lineCount != null) {
            return '${row.eventType} · $lineCount line(s)';
          }
          if (row.eventType == 'stock_adjustment') {
            final delta = payload['delta_base'];
            return 'Adjustment · delta $delta base units';
          }
        }
      }
    } catch (_) {}
    return '${row.eventType} · retries: ${row.retryCount}';
  }

  Future<void> _openInspectDialog(
    BuildContext context,
    SyncOutboxRow row, {
    required bool canEditRetry,
  }) async {
    var prettyJson = row.payloadJson;
    try {
      prettyJson = const JsonEncoder.withIndent('  ')
          .convert(jsonDecode(row.payloadJson));
    } catch (_) {}

    final ctrl = TextEditingController(text: prettyJson);
    String? jsonError;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Inspect ${row.eventType}'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560, maxHeight: 460),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Key: ${row.idempotencyKey} · Status: ${row.status} · Retries: ${row.retryCount}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (row.errorMessage != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Server error: ${GxFormatters.friendlyError(row.errorMessage!)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: GenexyncStatusColors.of(context).critical,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    key: const ValueKey('outbox-json-editor'),
                    controller: ctrl,
                    readOnly: !canEditRetry,
                    maxLines: 12,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(fontFamily: 'monospace'),
                    decoration: InputDecoration(
                      labelText: canEditRetry
                          ? 'Payload JSON (edit before retrying)'
                          : 'Payload JSON',
                      errorText: jsonError,
                      alignLabelWithHint: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
            if (canEditRetry)
              FilledButton(
                key: const ValueKey('outbox-edit-retry-submit'),
                onPressed: () async {
                  try {
                    final parsed = jsonDecode(ctrl.text);
                    if (parsed is! Map) {
                      setDialogState(
                        () => jsonError = 'Payload must be a JSON object.',
                      );
                      return;
                    }
                    final compact = jsonEncode(parsed);
                    await workspace.syncStatusStore.updateAndRetryFailed(
                      row.idempotencyKey,
                      updatedPayloadJson: compact,
                    );
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                  } catch (err) {
                    setDialogState(() => jsonError = 'Invalid JSON: $err');
                  }
                },
                child: const Text('Save & Retry'),
              ),
          ],
        ),
      ),
    );
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColors = GenexyncStatusColors.of(context);

    return SignalBuilder(
      builder: (context) {
        final rtState = workspace.syncStatusStore.realtimeState.value;
        final latency = workspace.syncStatusStore.lastLatencyMs.value;
        final pending = workspace.syncStatusStore.pendingEvents.value;
        final failed = workspace.syncStatusStore.failedEvents.value;

        final (rtLabel, rtColor) = switch (rtState) {
          RealtimeSyncState.live => ('Realtime Live', statusColors.synced),
          RealtimeSyncState.connecting => (
            'Connecting...',
            statusColors.warning,
          ),
          RealtimeSyncState.polling => ('30s Polling', scheme.primary),
          RealtimeSyncState.offline => ('Offline', statusColors.critical),
        };

        return NeumorphicSurface(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Realtime & Outbox Inspector',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      GenexyncStatusBadge(label: rtLabel, color: rtColor),
                      if (latency != null)
                        GenexyncStatusBadge(
                          label: '${latency}ms',
                          color: scheme.onSurfaceVariant,
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (failed.isNotEmpty)
                    FilledButton.icon(
                      key: const ValueKey('retry-all-failed-btn'),
                      onPressed: () =>
                          workspace.syncStatusStore.retryAllFailed(),
                      icon: const Icon(Icons.replay_rounded, size: 16),
                      label: Text('Retry All (${failed.length})'),
                    ),
                  OutlinedButton.icon(
                    key: const ValueKey('clear-acked-btn'),
                    onPressed: () async {
                      final removed = await workspace.syncStatusStore
                          .clearAckedEvents();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Cleared $removed acknowledged outbox record(s).',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.cleaning_services_outlined,
                      size: 16,
                    ),
                    label: const Text('Clear Acked History'),
                  ),
                ],
              ),
              if (pending.isNotEmpty) ...[
                const Divider(height: 22),
                Text(
                  'Pending Queue (${pending.length})',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                for (final row in pending.take(10))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: NeumorphicSurface(
                      recessed: true,
                      borderRadius: AppTheme.controlRadius,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _summarizeEvent(row),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                'Retries: ${row.retryCount}'
                                '${row.nextRetryAt != null ? ' · Next retry: ${row.nextRetryAt!.toLocal().toIso8601String().substring(11, 19)}' : ''}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          TextButton(
                            onPressed: () => _openInspectDialog(
                              context,
                              row,
                              canEditRetry: false,
                            ),
                            child: const Text('Inspect JSON'),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
              if (failed.isNotEmpty) ...[
                const Divider(height: 22),
                Text(
                  'Conflicts / Rejected (${failed.length})',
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _summarizeEvent(row),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                GxFormatters.friendlyError(
                                  row.errorMessage ?? 'Rejected',
                                ),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: statusColors.critical,
                                ),
                              ),
                            ],
                          ),
                          TextButton(
                            onPressed: () => _openInspectDialog(
                              context,
                              row,
                              canEditRetry: true,
                            ),
                            child: const Text('Edit & Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}
