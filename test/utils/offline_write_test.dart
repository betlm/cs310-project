import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:cs310_project/utils/offline_write.dart';

void main() {
  const shortTimeout = Duration(milliseconds: 20);

  test('a write that finishes in time is reported as synced', () async {
    final result = await writeWithOfflineFallback(
      () async => 'done',
      timeout: shortTimeout,
    );

    expect(result, WriteResult.synced);
  });

  test('a write that never finishes is reported as saved offline', () async {
    final neverCompletes = Completer<void>();

    final result = await writeWithOfflineFallback(
      () => neverCompletes.future,
      timeout: shortTimeout,
    );

    expect(result, WriteResult.savedOffline);
  });

  test('a real error is thrown again, not hidden', () async {
    await expectLater(
      writeWithOfflineFallback(
        () async => throw StateError('permission denied'),
        timeout: shortTimeout,
      ),
      throwsStateError,
    );
  });

  test('an error that comes after the timeout does not crash the app', () async {
    final slow = Completer<void>();

    final result = await writeWithOfflineFallback(
      () => slow.future,
      timeout: shortTimeout,
    );
    expect(result, WriteResult.savedOffline);

    slow.completeError(StateError('late error'));
    await pumpEventQueue();
  });
}