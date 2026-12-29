import 'package:darts_models/darts_models.dart';

class CloudConfig {
  const CloudConfig.fromEnvironment()
    : url = const String.fromEnvironment('SUPABASE_URL'),
      publishableKey = const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  final String url, publishableKey;
  bool get configured =>
      Uri.tryParse(url)?.scheme == 'https' &&
      publishableKey.startsWith('sb_publishable_');
}

/// Keeps authentication optional so a network error never blocks local play.
Future<bool> ensureAnonymousSession({
  required bool hasSession,
  required Future<bool> Function() signIn,
}) async {
  if (hasSession) return true;
  try {
    return await signIn();
  } catch (_) {
    return false;
  }
}

enum LinkStatus { disconnected, paired, reconnecting, connected }

abstract interface class DisplayTransport {
  Future<Pairing> requestCode();
  Stream<Pairing> get codes;

  /// Emits a fresh snapshot first, including after reconnect.
  Stream<Snapshot?> watch(String sessionId);
  Stream<Cue> effects(String sessionId);
  Stream<LinkStatus> get status;
  Future<void> close();
}

abstract interface class ControllerTransport {
  Future<String> redeem(String code);
  Future<void> publish(Snapshot state, {Cue? effect});
}

/// One cursor per authorized session. Only play effects for current state.
class Cursor {
  Cursor(this.sessionId);
  final String sessionId;
  int _revision = -1;
  final _seen = <String>{};
  bool accept(Snapshot state) {
    if (state.sessionId != sessionId || state.revision <= _revision) {
      return false;
    }
    _revision = state.revision;
    _seen.clear();
    return true;
  }

  bool play(Cue cue) =>
      _revision >= 0 &&
      cue.sessionId == sessionId &&
      cue.revision == _revision &&
      _seen.add(cue.id);
}
