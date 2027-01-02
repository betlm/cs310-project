import 'dart:async';

import 'package:cs310_project/models/pet.dart';
import 'package:cs310_project/services/pet_service.dart';

/// In-memory stand-in for PetService.
/// `implements` does not run the real constructor, so Firebase never starts.
class FakePetService implements PetService {
  final Map<String, List<Pet>> _store = {};
  final Map<String, StreamController<List<Pet>>> _controllers = {};
  int _nextId = 1;

  /// Uids that watchPets was called with, in order.
  final List<String> watchedUids = [];

  /// When true, every write throws (simulates a failed write).
  bool failWrites = false;

  /// When true, writes change the data at once but never finish,
  /// like Firestore while the phone is offline.
  bool hangWrites = false;

  /// How many times setWeight was called.
  int setWeightCalls = 0;

  /// Waits forever when [hangWrites] is on.
  Future<void> _finish() async {
    if (hangWrites) await Completer<void>().future;
  }

  StreamController<List<Pet>> _controller(String uid) {
    return _controllers.putIfAbsent(
      uid,
      () => StreamController<List<Pet>>.broadcast(),
    );
  }

  /// Puts pets into a user's "database" and notifies listeners.
  /// Order is kept, like orderBy('createdAt').
  void seed(String uid, List<Pet> pets) {
    _store[uid] = List.of(pets);
    _controller(uid).add(List.of(_store[uid]!));
  }

  /// Makes the stream of a user emit an error (simulates a read failure).
  void emitError(String uid) {
    _controller(uid).addError(Exception('fake load error'));
  }

  List<Pet> _pets(String uid) => _store[uid] ?? const <Pet>[];

  @override
  Stream<List<Pet>> watchPets(String uid) async* {
    watchedUids.add(uid);
    yield List.of(_pets(uid));
    yield* _controller(uid).stream;
  }

  @override
  String newPetId(String uid) => 'fake-pet-${_nextId++}';

  @override
  Future<void> addPet(String uid, String id, Pet pet) async {
    if (failWrites) throw Exception('fake write error');
    seed(uid, [..._pets(uid), _copy(pet, id: id)]);
    await _finish();
  }

  @override
  Future<void> updatePet(String uid, Pet pet) async {
    if (failWrites) throw Exception('fake write error');
    seed(uid, [
      for (final p in _pets(uid))
        if (p.id == pet.id) pet else p,
    ]);
    await _finish();
  }

  @override
  Future<void> setWeight(String uid, String petId, double? weightKg) async {
    setWeightCalls++;
    if (failWrites) throw Exception('fake write error');
    seed(uid, [
      for (final p in _pets(uid))
        if (p.id == petId) _copy(p, weightKg: weightKg, setWeight: true) else p,
    ]);
    await _finish();
  }

  /// Deletes only the pet. Its reminders, weights and other records live
  /// in the other fakes, so the cascade delete is not tested here.
  @override
  Future<void> deletePet(String uid, String petId) async {
    if (failWrites) throw Exception('fake write error');
    seed(uid, [
      for (final p in _pets(uid))
        if (p.id != petId) p,
    ]);
    await _finish();
  }

  static Pet _copy(
    Pet pet, {
    String? id,
    double? weightKg,
    bool setWeight = false,
  }) {
    return Pet(
      id: id ?? pet.id,
      name: pet.name,
      species: pet.species,
      breed: pet.breed,
      birthDate: pet.birthDate,
      approximateAgeYears: pet.approximateAgeYears,
      approximateAgeYear: pet.approximateAgeYear,
      sex: pet.sex,
      weightKg: setWeight ? weightKg : pet.weightKg,
      microchipNumber: pet.microchipNumber,
      tagInfo: pet.tagInfo,
      avatarAsset: pet.avatarAsset,
      photoBytes: pet.photoBytes,
    );
  }
}