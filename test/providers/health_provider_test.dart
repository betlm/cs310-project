import 'package:flutter_test/flutter_test.dart';

import 'package:cs310_project/models/health_record.dart';
import 'package:cs310_project/providers/health_provider.dart';

import '../helpers/fake_health_service.dart';

HealthRecord makeRecord({
  String id = 'h1',
  String petId = 'p1',
  String title = 'Rabies shot',
  DateTime? date,
}) {
  return HealthRecord(
    id: id,
    petId: petId,
    type: HealthRecordType.vaccination,
    title: title,
    date: date ?? DateTime(2026, 1, 1),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeHealthService service;
  late HealthProvider provider;

  setUp(() {
    service = FakeHealthService();
    provider = HealthProvider(service: service);
  });

  tearDown(() => provider.dispose());

  test('loads the records of one pet, newest first', () async {
    service.seed('userA', [
      makeRecord(id: 'old', date: DateTime(2025, 1, 1)),
      makeRecord(id: 'new', date: DateTime(2026, 6, 1)),
      makeRecord(id: 'other', petId: 'p2'),
    ]);

    provider.setUser('userA');
    await pumpEventQueue();

    expect(provider.isLoading, isFalse);
    expect(provider.recordsFor('p1').map((r) => r.id), ['new', 'old']);
    expect(provider.countFor('p1'), 2);
    expect(provider.countFor('p2'), 1);
  });

  test('signing out clears the records (nothing left for the next user)',
      () async {
    service.seed('userA', [makeRecord()]);
    provider.setUser('userA');
    await pumpEventQueue();
    expect(provider.recordsFor('p1'), isNotEmpty);

    provider.setUser(null);
    await pumpEventQueue();

    expect(provider.recordsFor('p1'), isEmpty);
    expect(provider.countFor('p1'), 0);
  });

  test('switching users never mixes their records', () async {
    service.seed('userA', [makeRecord(id: 'a1', title: 'A only')]);
    service.seed('userB', [makeRecord(id: 'b1', title: 'B only')]);

    provider.setUser('userA');
    await pumpEventQueue();
    provider.setUser('userB');
    await pumpEventQueue();

    expect(provider.recordsFor('p1').map((r) => r.title), ['B only']);
  });

  test('a stream error sets the error key and stops loading', () async {
    provider.setUser('userA');
    await pumpEventQueue();

    service.emitError('userA');
    await pumpEventQueue();

    expect(provider.error, 'healthLoadError');
    expect(provider.isLoading, isFalse);
  });

  test('addRecord saves and the new record shows up', () async {
    provider.setUser('userA');
    await pumpEventQueue();

    final error = await provider.addRecord(makeRecord(title: 'Check-up'));
    await pumpEventQueue();

    expect(error, isNull);
    expect(provider.recordsFor('p1').single.title, 'Check-up');
  });

  test('a failed save returns an error key', () async {
    provider.setUser('userA');
    await pumpEventQueue();
    service.failWrites = true;

    expect(await provider.addRecord(makeRecord()), 'healthSaveError');
    expect(await provider.deleteRecord(makeRecord()), 'healthDeleteError');
  });

  test('saving without a signed-in user returns an error key', () async {
    expect(await provider.addRecord(makeRecord()), 'healthSaveError');
  });

  test('deleteRecord removes it from the list', () async {
    service.seed('userA', [makeRecord(id: 'h1')]);
    provider.setUser('userA');
    await pumpEventQueue();

    final error = await provider.deleteRecord(makeRecord(id: 'h1'));
    await pumpEventQueue();

    expect(error, isNull);
    expect(provider.recordsFor('p1'), isEmpty);
  });

  group('when the phone is offline', () {
    late HealthProvider offlineProvider;

    setUp(() {
      service.hangWrites = true;
      // Short timeout so the tests do not wait 3 seconds.
      offlineProvider = HealthProvider(
        service: service,
        writeTimeout: const Duration(milliseconds: 20),
      );
      offlineProvider.setUser('userA');
    });

    tearDown(() => offlineProvider.dispose());

    test('addRecord does not wait forever and reports savedOffline', () async {
      expect(await offlineProvider.addRecord(makeRecord()), 'savedOffline');
    });

    test('updateRecord reports savedOffline', () async {
      expect(
        await offlineProvider.updateRecord(makeRecord(title: 'Changed')),
        'savedOffline',
      );
    });

    test('deleteRecord reports savedOffline', () async {
      expect(await offlineProvider.deleteRecord(makeRecord()), 'savedOffline');
    });
  });
}