import 'package:flutter_test/flutter_test.dart';

import 'package:cs310_project/providers/sync_status_provider.dart';

import '../helpers/fake_sync_status_service.dart';

void main() {
  late FakeSyncStatusService service;
  late SyncStatusProvider provider;

  // Short delay so the tests do not wait 2 seconds.
  const delay = Duration(milliseconds: 20);
  const longerThanDelay = Duration(milliseconds: 80);

  setUp(() {
    service = FakeSyncStatusService();
    provider = SyncStatusProvider(service: service, offlineDelay: delay);
  });

  tearDown(() => provider.dispose());

  test('saved data for a moment is not "offline" yet', () async {
    // Own provider with a long delay, so a slow or busy machine
    // cannot let the delay pass before the check.
    final slowProvider = SyncStatusProvider(
      service: service,
      offlineDelay: const Duration(seconds: 10),
    );
    addTearDown(slowProvider.dispose);

    slowProvider.setUser('userA');
    service.emit('userA', isFromCache: true);
    await pumpEventQueue();

    expect(slowProvider.isOffline, isFalse);
  });

  test('saved data for longer than the delay means offline', () async {
    provider.setUser('userA');
    service.emit('userA', isFromCache: true);
    await Future<void>.delayed(longerThanDelay);

    expect(provider.isOffline, isTrue);
  });

  test('a server answer inside the delay cancels the offline state', () async {
    provider.setUser('userA');
    service.emit('userA', isFromCache: true);
    service.emit('userA', isFromCache: false);
    await Future<void>.delayed(longerThanDelay);

    expect(provider.isOffline, isFalse);
    expect(provider.lastSynced, isNotNull);
  });

  test('when the connection comes back the offline state is cleared', () async {
    provider.setUser('userA');
    service.emit('userA', isFromCache: true);
    await Future<void>.delayed(longerThanDelay);
    expect(provider.isOffline, isTrue);

    service.emit('userA', isFromCache: false);
    await pumpEventQueue();

    expect(provider.isOffline, isFalse);
  });

  test('tells when changes are waiting to be sent', () async {
    provider.setUser('userA');
    service.emit('userA', isFromCache: true, hasPendingWrites: true);
    await pumpEventQueue();

    expect(provider.hasPendingWrites, isTrue);
  });

  test('signing out resets the status', () async {
    provider.setUser('userA');
    service.emit('userA', isFromCache: true, hasPendingWrites: true);
    await Future<void>.delayed(longerThanDelay);
    expect(provider.isOffline, isTrue);

    provider.setUser(null);

    expect(provider.isOffline, isFalse);
    expect(provider.hasPendingWrites, isFalse);
    expect(provider.lastSynced, isNull);
  });

  test('a new user does not inherit the offline state', () async {
    provider.setUser('userA');
    service.emit('userA', isFromCache: true);
    await Future<void>.delayed(longerThanDelay);
    expect(provider.isOffline, isTrue);

    provider.setUser('userB');

    expect(provider.isOffline, isFalse);
    expect(service.watchedUids, ['userA', 'userB']);
  });
}