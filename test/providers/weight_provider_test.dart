import 'package:flutter_test/flutter_test.dart';

import 'package:cs310_project/models/weight_entry.dart';
import 'package:cs310_project/providers/weight_provider.dart';

import '../helpers/fake_weight_service.dart';

WeightEntry entry(String id, String petId, double kg, DateTime date) {
  return WeightEntry(id: id, petId: petId, weightKg: kg, date: date);
}

void main() {
  late FakeWeightService service;
  late WeightProvider provider;

  const shortTimeout = Duration(milliseconds: 20);

  setUp(() {
    service = FakeWeightService();
    provider = WeightProvider(service: service, writeTimeout: shortTimeout);
  });

  tearDown(() => provider.dispose());

  test('entriesFor gives only that pet\'s entries, oldest first', () async {
    service.seed('userA', [
      entry('w1', 'p1', 4.8, DateTime(2026, 12, 15)),
      entry('w2', 'p2', 0.3, DateTime(2026, 12, 10)),
      entry('w3', 'p1', 4.5, DateTime(2026, 12, 1)),
    ]);
    provider.setUser('userA');
    await pumpEventQueue();

    final kgs = provider.entriesFor('p1').map((e) => e.weightKg);
    expect(kgs, [4.5, 4.8]);
  });

  test('latestFor gives the entry with the newest date', () async {
    service.seed('userA', [
      entry('w1', 'p1', 4.5, DateTime(2026, 12, 1)),
      entry('w2', 'p1', 4.8, DateTime(2026, 12, 15)),
    ]);
    provider.setUser('userA');
    await pumpEventQueue();

    expect(provider.latestFor('p1')?.weightKg, 4.8);
  });

  test('adding an older entry does not change the latest one', () async {
    service.seed('userA', [entry('w1', 'p1', 4.8, DateTime(2026, 12, 15))]);
    provider.setUser('userA');
    await pumpEventQueue();

    await provider.addWeight(entry('', 'p1', 4.2, DateTime(2026, 11, 10)));
    await pumpEventQueue();

    expect(provider.entriesFor('p1').length, 2);
    expect(provider.latestFor('p1')?.weightKg, 4.8);
  });

  test('latestFor is null when the pet has no entries', () async {
    provider.setUser('userA');
    await pumpEventQueue();

    expect(provider.latestFor('p1'), isNull);
  });

  test('a failed save returns an error key', () async {
    provider.setUser('userA');
    await pumpEventQueue();
    service.failWrites = true;

    final result = await provider.addWeight(
      entry('', 'p1', 5.0, DateTime(2026, 12, 20)),
    );

    expect(result, 'weightSaveError');
  });

  test('offline, an entry is saved on the phone and shows at once', () async {
    provider.setUser('userA');
    await pumpEventQueue();
    service.hangWrites = true;

    final result = await provider.addWeight(
      entry('', 'p1', 5.0, DateTime(2026, 12, 20)),
    );
    await pumpEventQueue();

    expect(result, 'savedOffline');
    expect(provider.latestFor('p1')?.weightKg, 5.0);
  });

  test('a stream error sets the error key', () async {
    provider.setUser('userA');
    await pumpEventQueue();

    service.emitError('userA');
    await pumpEventQueue();

    expect(provider.error, 'weightsLoadError');
    expect(provider.isLoading, isFalse);
  });

  test('signing out clears the entries', () async {
    service.seed('userA', [entry('w1', 'p1', 4.8, DateTime(2026, 12, 15))]);
    provider.setUser('userA');
    await pumpEventQueue();

    provider.setUser(null);

    expect(provider.entriesFor('p1'), isEmpty);
  });
}