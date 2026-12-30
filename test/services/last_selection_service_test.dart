import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cs310_project/services/last_selection_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final service = LastSelectionService();

   group('last tab', () {
    test('the first tab is used when nothing is saved', () async {
      SharedPreferences.setMockInitialValues({});

      expect(await service.loadTab('userA', 4), 0);
    });

    test('a saved tab comes back after a restart', () async {
      SharedPreferences.setMockInitialValues({});

      await service.saveTab('userA', 2);

      expect(await service.loadTab('userA', 4), 2);
    });

    test('another user on the same phone does not get the tab', () async {
      SharedPreferences.setMockInitialValues({});

      await service.saveTab('userA', 3);

      expect(await service.loadTab('userB', 4), 0);
    });

    test('a tab number out of range falls back to the first tab', () async {
      SharedPreferences.setMockInitialValues({'lastTab_userA': 7});

      expect(await service.loadTab('userA', 4), 0);
    });

    test('a wrongly typed tab value does not crash', () async {
      SharedPreferences.setMockInitialValues({'lastTab_userA': 'profile'});

      expect(await service.loadTab('userA', 4), 0);
    });
  });

  group('active pet', () {
    test('a saved active pet comes back for the same user', () async {
      SharedPreferences.setMockInitialValues({});

      await service.saveActivePetId('userA', 'p2');

      expect(await service.loadActivePetId('userA'), 'p2');
    });

    test('another user on the same phone does not get it', () async {
      SharedPreferences.setMockInitialValues({});

      await service.saveActivePetId('userA', 'p2');

      expect(await service.loadActivePetId('userB'), isNull);
    });

    test('clear removes it', () async {
      SharedPreferences.setMockInitialValues({'activePetId_userA': 'p2'});

      await service.clearActivePetId('userA');

      expect(await service.loadActivePetId('userA'), isNull);
    });

    test('a wrongly typed value does not crash', () async {
      SharedPreferences.setMockInitialValues({'activePetId_userA': 42});

      expect(await service.loadActivePetId('userA'), isNull);
    });
  });
}