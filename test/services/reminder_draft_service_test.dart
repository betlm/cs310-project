import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cs310_project/models/reminder.dart';
import 'package:cs310_project/services/reminder_draft_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ReminderDraftService service;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    service = ReminderDraftService();
  });

  test('a saved draft comes back after a restart', () async {
    final draft = ReminderDraft(
      title: 'Vet visit',
      note: 'Bring the card',
      category: ReminderCategory.medication,
      isDaily: false,
      date: DateTime(2027, 1, 20),
      hour: 9,
      minute: 30,
      sendNotification: false,
    );

    await service.save('userA', draft);
    // A new service object: nothing is kept in memory.
    final loaded = await ReminderDraftService().load('userA');

    expect(loaded, isNotNull);
    expect(loaded!.title, 'Vet visit');
    expect(loaded.note, 'Bring the card');
    expect(loaded.category, ReminderCategory.medication);
    expect(loaded.date, DateTime(2027, 1, 20));
    expect(loaded.hour, 9);
    expect(loaded.minute, 30);
    expect(loaded.sendNotification, isFalse);
  });

  test('another user on the same phone does not see the draft', () async {
    await service.save('userA', const ReminderDraft(title: 'Secret'));

    expect(await service.load('userB'), isNull);
  });

  test('clear removes the draft', () async {
    await service.save('userA', const ReminderDraft(title: 'Walk'));

    await service.clear('userA');

    expect(await service.load('userA'), isNull);
  });

  test('saving an empty draft removes the saved one', () async {
    await service.save('userA', const ReminderDraft(title: 'Walk'));

    await service.save('userA', const ReminderDraft());

    expect(await service.load('userA'), isNull);
  });

  test('nothing saved gives null', () async {
    expect(await service.load('userA'), isNull);
  });

  test('unreadable saved data does not crash', () async {
    SharedPreferences.setMockInitialValues({
      ReminderDraftService.keyFor('userA'): 'not json at all {{{',
      ReminderDraftService.keyFor('userB'): '[1, 2, 3]',
    });

    expect(await service.load('userA'), isNull);
    expect(await service.load('userB'), isNull);
  });

  test('wrong values fall back to safe defaults', () async {
    SharedPreferences.setMockInitialValues({
      ReminderDraftService.keyFor('userA'):
          '{"title":"Feed","category":"nonsense","hour":99,"minute":5,'
              '"date":"not a date"}',
    });

    final loaded = await service.load('userA');

    expect(loaded, isNotNull);
    expect(loaded!.title, 'Feed');
    expect(loaded.category, ReminderCategory.appointment);
    expect(loaded.hour, isNull);
    expect(loaded.minute, isNull);
    expect(loaded.date, isNull);
  });
}