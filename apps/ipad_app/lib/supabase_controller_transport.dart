import 'dart:async';
import 'dart:convert';

import 'package:darts_models/darts_models.dart';
import 'package:darts_sync/darts_sync.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Snapshot;

import 'cloud_auth.dart';

final displaySessionStoreProvider = Provider<DisplaySessionStore>(
  (ref) => DisplaySessionStore(),
);
final pairedDisplaySessionProvider = FutureProvider<String?>((ref) async {
  if (!ref.watch(cloudConfiguredProvider)) return null;
  return ref.watch(displaySessionStoreProvider).read();
});
final controllerTransportProvider = Provider<SupabaseControllerTransport?>((
  ref,
) {
  if (!ref.watch(cloudConfiguredProvider)) return null;
  final transport = SupabaseControllerTransport(
    Supabase.instance.client,
    ref.watch(displaySessionStoreProvider),
  );
  ref.onDispose(() => unawaited(transport.close()));
  return transport;
});

class DisplaySessionStore {
  static const _key = 'dartex.pairedDisplaySession';

  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(_key);

  Future<void> save(String sessionId) async =>
      (await SharedPreferences.getInstance()).setString(_key, sessionId);

  Future<void> clear() async =>
      (await SharedPreferences.getInstance()).remove(_key);
}

class SupabaseControllerTransport implements ControllerTransport {
  SupabaseControllerTransport(this.client, this.sessionStore);

  final SupabaseClient client;
  final DisplaySessionStore sessionStore;
  RealtimeChannel? _channel;
  String? _channelSessionId;
  Future<void> _queue = Future<void>.value();

  @override
  Future<String> redeem(String code) async {
    final response = await client.rpc<dynamic>(
      'redeem_display_pairing_code',
      params: {'p_code': code},
    );
    if (response is! String || response.isEmpty) {
      throw const FormatException('Ungültige Kopplungsantwort');
    }
    await sessionStore.save(response);
    return response;
  }

  @override
  Future<void> publish(Snapshot state, {Cue? effect}) {
    return _enqueue(() => _publish(state));
  }

  Future<void> publishAppearance(String appearance) => _enqueue(() async {
    final sessionId = await sessionStore.read();
    if (sessionId == null) return;
    final channel = await _ensureChannel(sessionId);
    await channel.sendBroadcastMessage(
      event: 'appearance',
      payload: {'appearance': appearance},
    );
  });

  Future<void> _enqueue(Future<void> Function() send) {
    final result = _queue.then((_) => send());
    _queue = result.catchError((_) {});
    return result;
  }

  Future<void> _publish(Snapshot state) async {
    final sessionId = await sessionStore.read();
    if (sessionId == null) return;
    final payload = jsonDecode(state.payload) as Map<String, dynamic>;
    final status = switch (payload['phase']) {
      'aborted' => 'aborted',
      'completed' => 'completed',
      _ => 'live',
    };
    await client.rpc<void>(
      'commit_match_snapshot',
      params: {
        'p_match_id': state.sessionId,
        'p_expected_revision': state.revision - 1,
        'p_revision': state.revision,
        'p_payload': payload,
        'p_status': status,
      },
    );
    final channel = await _ensureChannel(sessionId);
    await channel.sendBroadcastMessage(
      event: 'snapshot',
      payload: {
        'sessionId': state.sessionId,
        'revision': state.revision,
        'payload': state.payload,
      },
    );
  }

  Future<RealtimeChannel> _ensureChannel(String sessionId) async {
    if (_channel != null && _channelSessionId == sessionId) return _channel!;
    final previous = _channel;
    _channel = null;
    _channelSessionId = null;
    if (previous != null) await client.removeChannel(previous);

    final ready = Completer<void>();
    final channel = client.channel(
      'display:$sessionId',
      opts: const RealtimeChannelConfig(private: true, ack: true),
    );
    channel.subscribe((status, error) {
      if (status == RealtimeSubscribeStatus.subscribed) {
        if (!ready.isCompleted) ready.complete();
      } else if ((status == RealtimeSubscribeStatus.channelError ||
              status == RealtimeSubscribeStatus.timedOut) &&
          !ready.isCompleted) {
        ready.completeError(StateError('TV-Kanal nicht verfügbar'));
      }
    });
    await ready.future.timeout(const Duration(seconds: 15));
    _channel = channel;
    _channelSessionId = sessionId;
    return channel;
  }

  Future<void> close() async {
    final channel = _channel;
    _channel = null;
    _channelSessionId = null;
    if (channel != null) await client.removeChannel(channel);
  }
}
