import 'package:darts_models/darts_models.dart';

abstract interface class LocalStore {
  Future<Snapshot?> restore(String sessionId);

  /// Atomically check revision and write snapshot plus outbox or abort.
  Future<void> commit(Snapshot next, {required int expectedRevision});
  Stream<Snapshot> pending();
  Future<void> acknowledge(String sessionId, int revision);
  Future<String?> readTheme(String deviceProfile);
  Future<void> writeTheme(String deviceProfile, String? json);
}

abstract interface class RemoteStore {
  /// Idempotent per session and revision. Report conflicting writes.
  Future<void> upload(Snapshot snapshot);
}
