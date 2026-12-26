import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cs310_project/models/weight_entry.dart';

void main() {
  group('WeightEntry.fromMap', () {
    test('uses safe defaults when every field is missing', () {
      final before = DateTime.now();
      final entry = WeightEntry.fromMap('w1', <String, dynamic>{});
      final after = DateTime.now();

      expect(entry.id, 'w1');
      expect(entry.petId, '');
      expect(entry.weightKg, 0);
      // A missing date becomes "now".
      expect(entry.date.isBefore(before), isFalse);
      expect(entry.date.isAfter(after), isFalse);
    });

    test('accepts a weight stored as a whole number', () {
      final entry = WeightEntry.fromMap('w1', {'weightKg': 5});

      expect(entry.weightKg, 5.0);
    });
  });

  group('WeightEntry toMap / fromMap', () {
    test('a saved entry comes back unchanged', () {
      final original = WeightEntry(
        id: 'w1',
        petId: 'p1',
        weightKg: 4.8,
        date: DateTime(2026, 12, 20),
      );

      final map = original.toMap();
      expect(map['date'], isA<Timestamp>());
      expect(map.containsKey('id'), isFalse);

      final copy = WeightEntry.fromMap('w1', map);
      expect(copy.petId, 'p1');
      expect(copy.weightKg, 4.8);
      expect(copy.date, DateTime(2026, 12, 20));
    });
  });
}