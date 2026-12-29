import 'package:darts_sync/darts_sync.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final cloudConfiguredProvider = Provider<bool>((ref) => false);

Future<bool> initializeSupabase() async {
  final config = const CloudConfig.fromEnvironment();
  if (!config.configured) return false;
  try {
    await Supabase.initialize(
      url: config.url,
      publishableKey: config.publishableKey,
    );
    return true;
  } catch (_) {
    return false;
  }
}

final cloudSessionProvider = FutureProvider<bool>((ref) async {
  if (!ref.watch(cloudConfiguredProvider)) return false;
  final client = Supabase.instance.client;
  final signedIn = await ensureAnonymousSession(
    hasSession: client.auth.currentSession != null,
    signIn: () async {
      final response = await client.auth.signInAnonymously();
      return response.user != null;
    },
  );
  if (!signedIn) debugPrint('Dartex TV: Anmeldung fehlgeschlagen');
  return signedIn;
});
