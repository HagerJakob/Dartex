import 'package:darts_sync/darts_sync.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps an existing session without signing in again', () async {
    var called = false;
    final ready = await ensureAnonymousSession(
      hasSession: true,
      signIn: () async {
        called = true;
        return true;
      },
    );

    expect(ready, isTrue);
    expect(called, isFalse);
  });

  test('creates an anonymous session when needed', () async {
    final ready = await ensureAnonymousSession(
      hasSession: false,
      signIn: () async => true,
    );

    expect(ready, isTrue);
  });

  test('contains authentication failures', () async {
    final ready = await ensureAnonymousSession(
      hasSession: false,
      signIn: () async => throw StateError('offline'),
    );

    expect(ready, isFalse);
  });
}
