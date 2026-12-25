// Gene - Dec, 25, 2026: Realtime watermark sync listener for Supabase Realtime and Local Demo parity
import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

enum RealtimeSyncState { offline, connecting, live, polling }

/// Subscribes to org-level watermark updates so connected devices trigger an immediate pull.
abstract interface class SyncRealtimeListener {
  RealtimeSyncState get currentState;
  Stream<RealtimeSyncState> get stateChanges;
  Stream<int> get remoteWatermarkSeqs;

  Future<void> start(String orgId);
  Future<void> dispose();
}

class SupabaseRealtimeSyncListener implements SyncRealtimeListener {
  SupabaseRealtimeSyncListener(this._client);

  final SupabaseClient _client;
  final _stateCtrl = StreamController<RealtimeSyncState>.broadcast();
  final _seqCtrl = StreamController<int>.broadcast();

  RealtimeSyncState _state = RealtimeSyncState.polling;
  RealtimeChannel? _channel;
  bool _disposed = false;

  @override
  RealtimeSyncState get currentState => _state;

  @override
  Stream<RealtimeSyncState> get stateChanges => _stateCtrl.stream;

  @override
  Stream<int> get remoteWatermarkSeqs => _seqCtrl.stream;

  void _emitState(RealtimeSyncState next) {
    if (_disposed || _state == next) return;
    _state = next;
    if (!_stateCtrl.isClosed) _stateCtrl.add(next);
  }

  @override
  Future<void> start(String orgId) async {
    if (_disposed) return;
    _emitState(RealtimeSyncState.connecting);
    try {
      final channel = _client.channel('org-sync-watermark-$orgId');
      _channel = channel;
      channel
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'org_sync_watermarks',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'org_id',
              value: orgId,
            ),
            callback: (payload) {
              final rawSeq = payload.newRecord['latest_sync_seq'];
              final seq = (rawSeq as num?)?.toInt();
              if (seq != null && !_disposed && !_seqCtrl.isClosed) {
                _seqCtrl.add(seq);
              }
            },
          )
          .subscribe((status, [error]) {
            if (_disposed) return;
            switch (status) {
              case RealtimeSubscribeStatus.subscribed:
                _emitState(RealtimeSyncState.live);
              case RealtimeSubscribeStatus.channelError:
              case RealtimeSubscribeStatus.timedOut:
              case RealtimeSubscribeStatus.closed:
                _emitState(RealtimeSyncState.polling);
            }
          });
    } catch (_) {
      _emitState(RealtimeSyncState.polling);
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    final ch = _channel;
    _channel = null;
    if (ch != null) {
      try {
        await _client.removeChannel(ch);
      } catch (_) {}
    }
    if (!_stateCtrl.isClosed) unawaited(_stateCtrl.close());
    if (!_seqCtrl.isClosed) unawaited(_seqCtrl.close());
  }
}

/// In-memory Realtime listener used in Local Demo mode and unit tests.
class LocalDemoRealtimeSyncListener implements SyncRealtimeListener {
  final _stateCtrl = StreamController<RealtimeSyncState>.broadcast();
  final _seqCtrl = StreamController<int>.broadcast();

  RealtimeSyncState _state = RealtimeSyncState.polling;
  bool _disposed = false;

  @override
  RealtimeSyncState get currentState => _state;

  @override
  Stream<RealtimeSyncState> get stateChanges => _stateCtrl.stream;

  @override
  Stream<int> get remoteWatermarkSeqs => _seqCtrl.stream;

  void notifyRemoteChange(int seq) {
    if (_disposed || _seqCtrl.isClosed) return;
    _seqCtrl.add(seq);
  }

  void setState(RealtimeSyncState next) {
    if (_disposed || _state == next) return;
    _state = next;
    if (!_stateCtrl.isClosed) _stateCtrl.add(next);
  }

  @override
  Future<void> start(String orgId) async {
    setState(RealtimeSyncState.live);
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    if (!_stateCtrl.isClosed) unawaited(_stateCtrl.close());
    if (!_seqCtrl.isClosed) unawaited(_seqCtrl.close());
  }
}
