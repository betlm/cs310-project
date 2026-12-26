import 'package:flutter_test/flutter_test.dart';

import 'package:cs310_project/models/supply_item.dart';

void main() {
  group('SupplyItem.fromMap', () {
    test('uses safe defaults when every field is missing', () {
      final item = SupplyItem.fromMap('s1', <String, dynamic>{});

      expect(item.id, 's1');
      expect(item.petId, '');
      expect(item.name, '');
      expect(item.quantity, 1);
      expect(item.unit, isNull);
      expect(item.note, isNull);
      expect(item.bought, isFalse);
    });

    test('accepts a quantity stored as a decimal number', () {
      final item = SupplyItem.fromMap('s1', {'name': 'Cat food', 'quantity': 3.0});

      expect(item.quantity, 3);
    });
  });

  group('SupplyItem toMap / fromMap', () {
    test('a saved item comes back unchanged', () {
      const original = SupplyItem(
        id: 's1',
        petId: 'p1',
        name: 'Cat food',
        quantity: 2,
        unit: 'kg',
        note: 'Grain free',
        bought: true,
      );

      final map = original.toMap();
      expect(map.containsKey('id'), isFalse);

      final copy = SupplyItem.fromMap('s1', map);
      expect(copy.petId, 'p1');
      expect(copy.name, 'Cat food');
      expect(copy.quantity, 2);
      expect(copy.unit, 'kg');
      expect(copy.note, 'Grain free');
      expect(copy.bought, isTrue);
    });
  });
}