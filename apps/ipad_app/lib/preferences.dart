import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:darts_design_system/darts_design_system.dart';
import 'package:darts_design_system/personalization.dart';

import 'supabase_controller_transport.dart';

abstract interface class AppearanceStore {
  Future<String?> read();
  Future<void> write(String? value);
}

class DevicePreferences implements AppearanceStore {
  static const key = 'dartex.ipad.appearance';
  final prefs = SharedPreferencesAsync();
  @override
  Future<String?> read() => prefs.getString(key);
  @override
  Future<void> write(String? value) =>
      value == null ? prefs.remove(key) : prefs.setString(key, value);
}

final storeProvider = Provider<AppearanceStore>((ref) => DevicePreferences());
final initialProvider = Provider((ref) => original);
final themeProvider = NotifierProvider<Preferences, Arena>(Preferences.new);

class Preferences extends Notifier<Arena> {
  @override
  Arena build() => ref.watch(initialProvider).resolve();
  Future<void> save(Arena draft) async {
    final json = draft.encode();
    await ref
        .read(storeProvider)
        .write(json == original.encode() ? null : json);
    if (ref.mounted) {
      state = draft.resolve();
      final transport = ref.read(controllerTransportProvider);
      if (transport != null) {
        unawaited(transport.publishAppearance(json).catchError((Object _) {}));
      }
    }
  }
}

Future<Arena> restore(AppearanceStore store) async {
  try {
    return decodeAppearance(await store.read());
  } on Exception {
    return original;
  }
}
