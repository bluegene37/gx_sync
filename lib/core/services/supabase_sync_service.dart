// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/models/sync_event.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:gx_sync/core/models/sync_event.dart';

abstract interface class SyncRemoteService {
  Future<List<SyncEventAck>> pushBatch({
    required String orgId,
    required String deviceId,
    required List<Map<String, dynamic>> events,
  });

  Future<SyncPullResponse> pullChanges({
    required String orgId,
    required int cursor,
    String? nodeId,
    int limit = 500,
  });
}

/// Thin typed wrapper over the genexync Supabase Postgres RPC endpoints.
// /// Thin typed wrapper over the gx_sync Supabase Postgres RPC endpoints.
class SupabaseSyncService implements SyncRemoteService {
  SupabaseSyncService(this._client);

  final SupabaseClient _client;

  @override
  Future<List<SyncEventAck>> pushBatch({
    required String orgId,
    required String deviceId,
    required List<Map<String, dynamic>> events,
  }) async {
    final raw = await _client.rpc(
      'sync_push_batch',
      params: {
        'p_org_id': orgId,
        'p_device_id': deviceId,
        'p_events': events,
      },
    );

    final list = raw as List<dynamic>? ?? const [];
    return list
        .map((e) => SyncEventAck.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<SyncPullResponse> pullChanges({
    required String orgId,
    required int cursor,
    String? nodeId,
    int limit = 500,
  }) async {
    final raw = await _client.rpc(
      'sync_pull_changes',
      params: {
        'p_org_id': orgId,
        'p_cursor': cursor,
        'p_node_id': nodeId,
        'p_limit': limit,
      },
    );

    return SyncPullResponse.fromJson(Map<String, dynamic>.from(raw as Map));
  }
}
