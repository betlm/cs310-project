import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cs310_project/models/reminder.dart';

void main() {
  group('Reminder.fromMap', () {
    test('uses safe defaults when every field is missing', () {
      final r = Reminder.fromMap('abc', <String, dynamic>{});

      expect(r.id, 'abc');
      expect(r.petId, '');
      expect(r.title, '');
      expect(r.category, ReminderCategory.other);
      expect(r.repeat, RepeatType.oneTime);
      expect(r.date, isNull);
      expect(r.hour, 0);
      expect(r.minute, 0);
      expect(r.sendNotification, isTrue);
      expect(r.note, isNull);
      expect(r.isCompleted, isFalse);
    });

    test('falls back to defaults for unknown enum text', () {
      final r = Reminder.fromMap('abc', {
        'category': 'not-a-category',
        'repeat': 'every-blue-moon',
      });

      expect(r.category, ReminderCategory.other);
      expect(r.repeat, RepeatType.oneTime);
    });

    test('accepts numbers stored as double', () {
      final r = Reminder.fromMap('abc', {'hour': 9.0, 'minute': 30.0});

      expect(r.hour, 9);
      expect(r.minute, 30);
    });
  });

  group('Reminder toMap / fromMap', () {
    test('a saved reminder comes back unchanged', () {
      final original = Reminder(
        id: 'r1',
        petId: 'p1',
        title: 'Give medicine',
        category: ReminderCategory.medication,
        repeat: RepeatType.daily,
        date: DateTime(2030, 5, 17),
        hour: 8,
        minute: 15,
        sendNotification: false,
        note: 'With food',
        isCompleted: true,
      );

      final map = original.toMap();
      expect(map['category'], 'medication');
      expect(map['date'], isA<Timestamp>());

      final copy = Reminder.fromMap('r1', map);
      expect(copy.petId, 'p1');
      expect(copy.title, 'Give medicine');
      expect(copy.category, ReminderCategory.medication);
      expect(copy.repeat, RepeatType.daily);
      expect(copy.date, DateTime(2030, 5, 17));
      expect(copy.hour, 8);
      expect(copy.minute, 15);
      expect(copy.sendNotification, isFalse);
      expect(copy.note, 'With food');
      expect(copy.isCompleted, isTrue);
    });
  });
}