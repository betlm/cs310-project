import 'package:flutter_test/flutter_test.dart';

import 'package:cs310_project/models/pet_photo.dart';
import 'package:cs310_project/providers/photo_provider.dart';

import '../helpers/fake_photo_service.dart';

PetPhoto makePhoto({
  String id = 'ph1',
  String petId = 'p1',
  DateTime? addedAt,
}) {
  return PetPhoto(
    id: id,
    petId: petId,
    imageUrl: 'data:image/jpeg;base64,AAAA',
    addedAt: addedAt ?? DateTime(2026, 1, 1),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakePhotoService service;
  late PhotoProvider provider;

  setUp(() {
    service = FakePhotoService();
    provider = PhotoProvider(service: service);
  });

  tearDown(() => provider.dispose());

  test('loads the photos of one pet, oldest first', () async {
    service.seed('userA', [
      makePhoto(id: 'new', addedAt: DateTime(2026, 6, 1)),
      makePhoto(id: 'old', addedAt: DateTime(2025, 1, 1)),
      makePhoto(id: 'other', petId: 'p2'),
    ]);

    provider.setUser('userA');
    await pumpEventQueue();

    expect(provider.isLoading, isFalse);
    expect(provider.photosFor('p1').map((p) => p.id), ['old', 'new']);
    expect(provider.countFor('p1'), 2);
    expect(provider.countFor('p2'), 1);
  });

  test('signing out clears the photos (nothing left for the next user)',
      () async {
    service.seed('userA', [makePhoto()]);
    provider.setUser('userA');
    await pumpEventQueue();
    expect(provider.photosFor('p1'), isNotEmpty);

    provider.setUser(null);
    await pumpEventQueue();

    expect(provider.photosFor('p1'), isEmpty);
    expect(provider.countFor('p1'), 0);
  });

  test('switching users never mixes their photos', () async {
    service.seed('userA', [makePhoto(id: 'a1')]);
    service.seed('userB', [makePhoto(id: 'b1')]);

    provider.setUser('userA');
    await pumpEventQueue();
    provider.setUser('userB');
    await pumpEventQueue();

    expect(provider.photosFor('p1').map((p) => p.id), ['b1']);
  });

  test('a stream error sets the error key and stops loading', () async {
    provider.setUser('userA');
    await pumpEventQueue();

    service.emitError('userA');
    await pumpEventQueue();

    expect(provider.error, 'photosLoadError');
    expect(provider.isLoading, isFalse);
  });

  test('addPhoto saves and the new photo shows up', () async {
    provider.setUser('userA');
    await pumpEventQueue();

    final error = await provider.addPhoto(makePhoto(id: ''));
    await pumpEventQueue();

    expect(error, isNull);
    expect(provider.countFor('p1'), 1);
  });

  test('a failed save returns an error key', () async {
    provider.setUser('userA');
    await pumpEventQueue();
    service.failWrites = true;

    expect(await provider.addPhoto(makePhoto()), 'couldNotAddPhoto');
    expect(await provider.deletePhoto(makePhoto()), 'photoDeleteError');
    expect(await provider.deletePhotos(['ph1']), 'photoDeleteError');
  });

  test('saving without a signed-in user returns an error key', () async {
    expect(await provider.addPhoto(makePhoto()), 'couldNotAddPhoto');
  });

  test('deletePhotos removes only the selected photos', () async {
    service.seed('userA', [
      makePhoto(id: 'a'),
      makePhoto(id: 'b'),
      makePhoto(id: 'c'),
    ]);
    provider.setUser('userA');
    await pumpEventQueue();

    final error = await provider.deletePhotos(['a', 'c']);
    await pumpEventQueue();

    expect(error, isNull);
    expect(provider.photosFor('p1').map((p) => p.id), ['b']);
  });

  group('when the phone is offline', () {
    late PhotoProvider offlineProvider;

    setUp(() {
      service.hangWrites = true;
      // Short timeout so the tests do not wait 3 seconds.
      offlineProvider = PhotoProvider(
        service: service,
        writeTimeout: const Duration(milliseconds: 20),
      );
      offlineProvider.setUser('userA');
    });

    tearDown(() => offlineProvider.dispose());

    test('addPhoto does not wait forever and reports savedOffline', () async {
      expect(await offlineProvider.addPhoto(makePhoto()), 'savedOffline');
    });

    test('deletePhoto reports savedOffline', () async {
      expect(await offlineProvider.deletePhoto(makePhoto()), 'savedOffline');
    });

    test('deletePhotos reports savedOffline', () async {
      expect(await offlineProvider.deletePhotos(['ph1']), 'savedOffline');
    });
  });
}