import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cs310_project/models/pet.dart';
import 'package:cs310_project/providers/pet_provider.dart';

import '../helpers/fake_pet_service.dart';

const casper = Pet(id: 'p1', name: 'Casper', species: PetSpecies.cat);
const mavis = Pet(id: 'p2', name: 'Maviş', species: PetSpecies.bird);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakePetService service;
  late PetProvider provider;

  // Short timeout so the offline tests do not wait 3 seconds.
  const shortTimeout = Duration(milliseconds: 20);

  setUp(() {
    // Fresh phone storage for every test
    SharedPreferences.setMockInitialValues({});
    service = FakePetService();
    provider = PetProvider(service: service, writeTimeout: shortTimeout);
  });

  tearDown(() => provider.dispose());

  test('loads the pets of the signed-in user', () async {
    service.seed('userA', [casper, mavis]);

    provider.setUser('userA');
    expect(provider.isLoading, isTrue);
    await pumpEventQueue();

    expect(provider.isLoading, isFalse);
    expect(provider.pets.map((p) => p.name), ['Casper', 'Maviş']);
    expect(provider.hasPets, isTrue);
  });

  test('the first pet is active until another one is selected', () async {
    service.seed('userA', [casper, mavis]);
    provider.setUser('userA');
    await pumpEventQueue();

    expect(provider.activePet?.name, 'Casper');

    provider.selectPet(mavis);
    expect(provider.activePet?.name, 'Maviş');
  });

  test('when the active pet is deleted, the first pet becomes active',
      () async {
    service.seed('userA', [casper, mavis]);
    provider.setUser('userA');
    await pumpEventQueue();
    provider.selectPet(mavis);

    await provider.deletePet(mavis);
    await pumpEventQueue();

    expect(provider.pets.map((p) => p.name), ['Casper']);
    expect(provider.activePet?.name, 'Casper');
  });

  test('a new pet is added and becomes the active pet', () async {
    service.seed('userA', [casper]);
    provider.setUser('userA');
    await pumpEventQueue();

    final result = await provider.addPet(
      const Pet(id: '', name: 'Tarçın', species: PetSpecies.hamster),
    );
    await pumpEventQueue();

    expect(result, isNull);
    expect(provider.pets.length, 2);
    expect(provider.activePet?.name, 'Tarçın');
  });

  test('a failed save returns an error key and changes nothing', () async {
    service.seed('userA', [casper]);
    provider.setUser('userA');
    await pumpEventQueue();
    service.failWrites = true;

    final result = await provider.addPet(
      const Pet(id: '', name: 'Tarçın', species: PetSpecies.hamster),
    );
    await pumpEventQueue();

    expect(result, 'petSaveError');
    expect(provider.pets.length, 1);
    expect(provider.activePet?.name, 'Casper');
  });

  test('offline, a new pet is saved on the phone and becomes active',
      () async {
    service.seed('userA', [casper]);
    provider.setUser('userA');
    await pumpEventQueue();
    service.hangWrites = true;

    final result = await provider.addPet(
      const Pet(id: '', name: 'Tarçın', species: PetSpecies.hamster),
    );
    await pumpEventQueue();

    expect(result, 'savedOffline');
    expect(provider.activePet?.name, 'Tarçın');
  });

  test('saving without a signed-in user returns an error key', () async {
    final result = await provider.addPet(casper);

    expect(result, 'petSaveError');
  });

  test('a stream error sets the error key and stops loading', () async {
    provider.setUser('userA');
    await pumpEventQueue();

    service.emitError('userA');
    await pumpEventQueue();

    expect(provider.error, 'petsLoadError');
    expect(provider.isLoading, isFalse);
  });

  test('signing out clears the pets and the active pet', () async {
    service.seed('userA', [casper, mavis]);
    provider.setUser('userA');
    await pumpEventQueue();
    provider.selectPet(mavis);

    provider.setUser(null);

    expect(provider.pets, isEmpty);
    expect(provider.activePet, isNull);
    expect(provider.activePetId, isNull);
  });

  test('a new user does not see the pets of the previous user', () async {
    service.seed('userA', [casper]);
    service.seed('userB', [mavis]);

    provider.setUser('userA');
    await pumpEventQueue();
    provider.setUser('userB');
    await pumpEventQueue();

    expect(provider.pets.map((p) => p.name), ['Maviş']);
    expect(service.watchedUids, ['userA', 'userB']);
  });

  test('syncWeight updates the pet weight', () async {
    service.seed('userA', [casper]);
    provider.setUser('userA');
    await pumpEventQueue();

    await provider.syncWeight('p1', 4.8);
    await pumpEventQueue();

    expect(provider.pets.single.weightKg, 4.8);
  });

  test('syncWeight does not write when the weight is already the same',
      () async {
    service.seed('userA', [
      const Pet(id: 'p1', name: 'Casper', species: PetSpecies.cat, weightKg: 4.8),
    ]);
    provider.setUser('userA');
    await pumpEventQueue();

    await provider.syncWeight('p1', 4.8);

    expect(service.setWeightCalls, 0);
  });

  test('syncWeight with null clears the weight', () async {
    service.seed('userA', [
      const Pet(id: 'p1', name: 'Casper', species: PetSpecies.cat, weightKg: 4.8),
    ]);
    provider.setUser('userA');
    await pumpEventQueue();

    await provider.syncWeight('p1', null);
    await pumpEventQueue();

    expect(provider.pets.single.weightKg, isNull);
  });


  group('remembering the active pet', () {
    test('the saved active pet comes back after a restart', () async {
      SharedPreferences.setMockInitialValues({'activePetId_userA': 'p2'});
      service.seed('userA', [casper, mavis]);

      provider.setUser('userA');
      await pumpEventQueue();

      expect(provider.activePet?.name, 'Maviş');
    });

    test('selecting a pet saves it for this user', () async {
      service.seed('userA', [casper, mavis]);
      provider.setUser('userA');
      await pumpEventQueue();

      provider.selectPet(mavis);
      await pumpEventQueue();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('activePetId_userA'), 'p2');
    });

    test('another user does not get the saved pet of the previous user',
        () async {
      SharedPreferences.setMockInitialValues({'activePetId_userA': 'p2'});
      service.seed('userB', [casper, mavis]);

      provider.setUser('userB');
      await pumpEventQueue();

      expect(provider.activePet?.name, 'Casper');
    });

    test('a saved pet that was deleted falls back to the first pet', () async {
      SharedPreferences.setMockInitialValues({'activePetId_userA': 'gone'});
      service.seed('userA', [casper, mavis]);

      provider.setUser('userA');
      await pumpEventQueue();

      expect(provider.activePet?.name, 'Casper');
    });

    test('signing out removes the saved active pet', () async {
      service.seed('userA', [casper, mavis]);
      provider.setUser('userA');
      await pumpEventQueue();
      provider.selectPet(mavis);
      await pumpEventQueue();

      provider.setUser(null);
      await pumpEventQueue();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('activePetId_userA'), isNull);
    });
  });
}