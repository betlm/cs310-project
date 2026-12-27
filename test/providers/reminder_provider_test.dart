import 'package:flutter_test/flutter_test.dart';

import 'package:cs310_project/models/reminder.dart';
import 'package:cs310_project/providers/reminder_provider.dart';

import '../helpers/fake_reminder_service.dart';

Reminder makeReminder({
  String id = 'r1',
  String petId = 'p1',
  String title = 'Walk',
  DateTime? date,
  RepeatType repeat = RepeatType.oneTime,
  bool isCompleted = false,
}) {
  return Reminder(
    id: id,
    petId: petId,
    title: title,
    category: ReminderCategory.other,
    repeat: repeat,
    date: date ?? DateTime(2099, 1, 1),
    hour: 9,
    minute: 0,
    isCompleted: isCompleted,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeReminderService service;
  late ReminderProvider provider;

  setUp(() {
    service = FakeReminderService();
    provider = ReminderProvider(service: service);
  });

  tearDown(() => provider.dispose());

  test('loads the signed-in user\'s reminders and groups them by pet', () async {
    service.seed('userA', [
      makeReminder(id: 'r1', petId: 'p1'),
      makeReminder(id: 'r2', petId: 'p2'),
    ]);

    provider.setUser('userA');
    await pumpEventQueue();

    expect(provider.isLoading, isFalse);
    expect(provider.remindersFor('p1').map((r) => r.id), ['r1']);
    expect(provider.remindersFor('p2').map((r) => r.id), ['r2']);
  });

  test('signing out clears the list (no data left for the next user)', () async {
    service.seed('userA', [makeReminder()]);
    provider.setUser('userA');
    await pumpEventQueue();
    expect(provider.remindersFor('p1'), isNotEmpty);

    provider.setUser(null);
    await pumpEventQueue();

    expect(provider.remindersFor('p1'), isEmpty);
  });

  test('switching users never mixes their reminders', () async {
    service.seed('userA', [makeReminder(id: 'a1', title: 'A only')]);
    service.seed('userB', [makeReminder(id: 'b1', title: 'B only')]);

    provider.setUser('userA');
    await pumpEventQueue();
    provider.setUser('userB');
    await pumpEventQueue();

    final titles = provider.remindersFor('p1').map((r) => r.title);
    expect(titles, ['B only']);
  });

  test('a stream error sets the error key and stops loading', () async {
    provider.setUser('userA');
    await pumpEventQueue();

    service.emitError('userA');
    await pumpEventQueue();

    expect(provider.error, 'remindersLoadError');
    expect(provider.isLoading, isFalse);
  });

  test('addReminder saves and the new reminder shows up', () async {
    provider.setUser('userA');
    await pumpEventQueue();

    final error = await provider.addReminder(makeReminder(title: 'Vet visit'));
    await pumpEventQueue();

    expect(error, isNull);
    expect(provider.remindersFor('p1').single.title, 'Vet visit');
  });

  test('addReminder returns an error key when the write fails', () async {
    provider.setUser('userA');
    await pumpEventQueue();
    service.failWrites = true;

    final error = await provider.addReminder(makeReminder());

    expect(error, 'reminderSaveError');
  });

  test('addReminder without a signed-in user returns an error key', () async {
    final error = await provider.addReminder(makeReminder());

    expect(error, 'reminderSaveError');
  });

  test('deleteReminder removes it from the list', () async {
    service.seed('userA', [makeReminder(id: 'r1')]);
    provider.setUser('userA');
    await pumpEventQueue();

    final error = await provider.deleteReminder(makeReminder(id: 'r1'));
    await pumpEventQueue();

    expect(error, isNull);
    expect(provider.remindersFor('p1'), isEmpty);
  });

  test('nextReminderFor picks the earliest upcoming, skips completed', () async {
    service.seed('userA', [
      makeReminder(id: 'late', date: DateTime(2099, 1, 2)),
      makeReminder(id: 'soon', date: DateTime(2099, 1, 1)),
      makeReminder(id: 'done', date: DateTime(2098, 1, 1), isCompleted: true),
    ]);
    provider.setUser('userA');
    await pumpEventQueue();

    expect(provider.upcomingCountFor('p1'), 2);
    expect(provider.nextReminderFor('p1')!.id, 'soon');
  });
 
  group('when the phone is offline', () {
    late ReminderProvider offlineProvider;

    setUp(() {
      service.hangWrites = true;
      // Short timeout so the tests do not wait 3 seconds.
      offlineProvider = ReminderProvider(
        service: service,
        writeTimeout: const Duration(milliseconds: 20),
      );
      offlineProvider.setUser('userA');
    });

    tearDown(() => offlineProvider.dispose());

    test('addReminder does not wait forever and reports savedOffline', () async {
      final result = await offlineProvider.addReminder(makeReminder());

      expect(result, 'savedOffline');
    });

    test('updateReminder reports savedOffline', () async {
      final result = await offlineProvider.updateReminder(
        makeReminder(id: 'r1', title: 'Changed'),
      );

      expect(result, 'savedOffline');
    });

    test('deleteReminder reports savedOffline', () async {
      final result = await offlineProvider.deleteReminder(
        makeReminder(id: 'r1'),
      );

      expect(result, 'savedOffline');
    });
  });
}