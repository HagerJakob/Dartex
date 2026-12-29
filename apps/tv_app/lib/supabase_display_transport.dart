import 'dart:async';
import 'dart:convert';

import 'package:darts_models/darts_models.dart';
import 'package:darts_sync/darts_sync.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Snapshot;

class SupabaseDisplayTransport implements DisplayTransport {
  SupabaseDisplayTransport(this.client);

  final SupabaseClient client;
  final pairingError = ValueNotifier<String?>(null);
  final _status = StreamController<LinkStatus>.broadcast();
  final _appearances = StreamController<String>.broadcast();
  Stream<String> get appearances => _appearances.stream;
  late final StreamController<Pairing> _pairings;
  bool _pairingsStarted = false;
  LinkStatus _currentStatus = LinkStatus.disconnected;
  RealtimeChannel? _channel;
  String? _sessionId;
  final _revisions = <String, int>{};

  bool _accept(Snapshot snapshot) {
    if (snapshot.revision <= (_revisions[snapshot.sessionId] ?? -1)) {
      return false;
    }
    _revisions[snapshot.sessionId] = snapshot.revision;
    return true;
  }

  void _emitAppearance(Object? value) {
    if (value is String && value.length <= 2048 && !_appearances.isClosed) {
      _appearances.add(value);
    }
  }

  void _startPairingCodes() {
    _pairings = StreamController<Pairing>.broadcast();
    unawaited(_watchPairingCodes(_pairings));
  }

  @override
  Stream<LinkStatus> get status => _status.stream;

  @override
  Future<Pairing> requestCode() async {
    _emit(LinkStatus.disconnected);
    final response = await client.rpc<dynamic>('request_display_pairing_code');
    if (response is! List || response.isEmpty || response.first is! Map) {
      throw const FormatException('Kopplungscode konnte nicht geladen werden');
    }
    final row = Map<String, dynamic>.from(response.first as Map);
    final sessionId = row['session_id'];
    final code = row['pairing_code'];
    final expires = row['expires_at'];
    if (sessionId is! String || code is! String || expires is! String) {
      throw const FormatException('Ungültige Kopplungsantwort');
    }
    return (
      sessionId: sessionId,
      code: code,
      expiresUtc: DateTime.parse(expires).toUtc(),
    );
  }

  @override
  Stream<Pairing> get codes {
    if (!_pairingsStarted) {
      _pairingsStarted = true;
      _startPairingCodes();
    }
    return _pairings.stream;
  }

  Future<void> _watchPairingCodes(StreamController<Pairing> output) async {
    while (true) {
      if (output.isClosed || _currentStatus == LinkStatus.connected) return;
      if (_sessionId != null) {
        await Future<void>.delayed(const Duration(seconds: 1));
        continue;
      }
      try {
        final pairing = await requestCode();
        if (output.isClosed) return;
        pairingError.value = null;
        _emit(LinkStatus.paired);
        output.add(pairing);
        final remaining = pairing.expiresUtc.difference(DateTime.now().toUtc());
        await Future<void>.delayed(
          remaining.isNegative ? Duration.zero : remaining,
        );
      } catch (error) {
        if (output.isClosed) return;
        final reason = switch (error) {
          PostgrestException(code: '42501') => 'Zugriff verweigert',
          PostgrestException(code: 'PGRST202') => 'Funktion fehlt',
          PostgrestException(code: '42702') => 'Datenbankabfrage mehrdeutig',
          PostgrestException() => 'Datenbankfehler',
          FormatException() => 'Ungültige Serverantwort',
          _ => 'Verbindung fehlgeschlagen',
        };
        pairingError.value = 'Code konnte nicht geladen werden. $reason.';
        debugPrint('Dartex TV: Code-Anfrage fehlgeschlagen ($reason)');
        _emit(LinkStatus.disconnected);
        await Future<void>.delayed(const Duration(seconds: 5));
      }
    }
  }

  @override
  Stream<Snapshot?> watch(String sessionId) async* {
    await _leaveChannel();
    _sessionId = sessionId;
    _revisions.clear();
    _emit(LinkStatus.paired);
    final rows = await client
        .from('display_sessions')
        .select('status,expires_at')
        .eq('id', sessionId)
        .limit(1);
    if (rows.isEmpty || rows.first['status'] != 'active') {
      // Pairing can finish while this stream is open, so poll below.
      while (true) {
        await Future<void>.delayed(const Duration(seconds: 2));
        final current = await client
            .from('display_sessions')
            .select('status,expires_at')
            .eq('id', sessionId)
            .limit(1);
        if (current.isNotEmpty && current.first['status'] == 'active') break;
        if (current.isNotEmpty && current.first['status'] == 'revoked') {
          _emit(LinkStatus.disconnected);
          _sessionId = null;
          yield null;
          return;
        }
        if (current.isEmpty) {
          _emit(LinkStatus.disconnected);
          _sessionId = null;
          yield null;
          return;
        }
        final expiry = DateTime.tryParse('${current.first['expires_at']}');
        if (expiry != null && !expiry.toUtc().isAfter(DateTime.now().toUtc())) {
          _emit(LinkStatus.disconnected);
          _sessionId = null;
          yield null;
          return;
        }
      }
    }

    final snapshots = StreamController<Snapshot?>();
    final ready = Completer<void>();
    final channel = client.channel(
      'display:$sessionId',
      opts: const RealtimeChannelConfig(private: true),
    );
    var receivedAppearance = false;
    channel.onBroadcast(
      event: 'appearance',
      callback: (payload, [ref]) {
        receivedAppearance = true;
        _emitAppearance(payload['appearance']);
      },
    );
    channel.onBroadcast(
      event: 'snapshot',
      callback: (payload, [ref]) {
        final snapshot = _parseSnapshot(payload);
        if (snapshot != null && _accept(snapshot)) {
          receivedAppearance = true;
          _emitSnapshotAppearance(snapshot);
          snapshots.add(snapshot);
        }
      },
    );
    channel.subscribe((status, error) {
      if (status == RealtimeSubscribeStatus.subscribed) {
        _emit(LinkStatus.connected);
        if (!ready.isCompleted) ready.complete();
      } else if (status == RealtimeSubscribeStatus.channelError ||
          status == RealtimeSubscribeStatus.timedOut) {
        _emit(LinkStatus.reconnecting);
        if (!ready.isCompleted) {
          ready.completeError(StateError('TV-Kanal nicht verfügbar'));
        } else {
          unawaited(_refreshSnapshot(sessionId, snapshots));
        }
      } else if (status == RealtimeSubscribeStatus.closed) {
        _emit(LinkStatus.reconnecting);
      }
    });
    _channel = channel;
    try {
      await ready.future.timeout(const Duration(seconds: 20));
      final initial = await _fetchSnapshot(sessionId);
      if (initial != null && _accept(initial)) {
        if (!receivedAppearance) _emitSnapshotAppearance(initial);
        yield initial;
      }
      await for (final snapshot in snapshots.stream) {
        yield snapshot;
      }
    } finally {
      await snapshots.close();
      if (_channel == channel) await _leaveChannel();
    }
  }

  void _emitSnapshotAppearance(Snapshot snapshot) {
    final payload = jsonDecode(snapshot.payload);
    if (payload is Map<String, dynamic>) {
      _emitAppearance(payload['appearance']);
    }
  }

  Future<Snapshot?> _fetchSnapshot(String sessionId) async {
    final response = await client.rpc<dynamic>(
      'get_display_snapshot',
      params: {'p_session_id': sessionId},
    );
    if (response is! List || response.isEmpty || response.first is! Map) {
      return null;
    }
    final row = Map<String, dynamic>.from(response.first as Map);
    return _parseSnapshot(row);
  }

  Future<void> _refreshSnapshot(
    String sessionId,
    StreamController<Snapshot?> snapshots,
  ) async {
    try {
      final latest = await _fetchSnapshot(sessionId);
      if (latest != null && !snapshots.isClosed && _accept(latest)) {
        snapshots.add(latest);
        _emit(LinkStatus.connected);
      }
    } catch (_) {
      // Realtime reconnects are transient; the next subscription retries state.
    }
  }

  Snapshot? _parseSnapshot(Map<String, dynamic> payload) {
    final matchId = payload['session_id'] ?? payload['sessionId'];
    final revision = payload['revision'];
    final rawData = payload['payload'];
    if (matchId is! String || revision is! num) return null;
    final Object? data = rawData is String ? jsonDecode(rawData) : rawData;
    if (data is! Map) return null;
    return (
      sessionId: matchId,
      revision: revision.toInt(),
      payload: jsonEncode(data),
    );
  }

  @override
  Stream<Cue> effects(String sessionId) => const Stream<Cue>.empty();

  void _emit(LinkStatus value) {
    _currentStatus = value;
    if (!_status.isClosed) _status.add(value);
  }

  Future<void> _leaveChannel() async {
    final channel = _channel;
    _channel = null;
    if (channel != null) await client.removeChannel(channel);
  }

  @override
  Future<void> close() async {
    await _leaveChannel();
    _sessionId = null;
    if (_pairingsStarted) await _pairings.close();
    pairingError.dispose();
    await _appearances.close();
    await _status.close();
  }
}
