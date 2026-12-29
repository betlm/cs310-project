import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/pet.dart';

/// Reads and writes the signed-in user's pets in Firestore.
/// The only class that talks to Firestore about pets.
///
/// Path: users/{uid}/pets/{petId}
/// Screens never use this class directly; they go through PetProvider
class PetService {
  PetService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Collections that hold records linked to a pet with a 'petId' field
  /// They are cleaned up when the pet is deleted
  static const List<String> _linkedCollections = [
    'reminders',
    'healthRecords',
    'weights',
    'supplies',
    'photos',
  ];

  /// users/{uid}/pets
  CollectionReference<Map<String, dynamic>> _pets(String uid) {
    return _db.collection('users').doc(uid).collection('pets');
  }

  /// Live list of the user's pets, oldest first
  /// Emits again every time a pet is added, edited or deleted
  Stream<List<Pet>> watchPets(String uid) {
    return _pets(uid)
        .orderBy('createdAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Pet.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  /// Makes a new pet id on the phone, without the network,
  /// so a pet added offline gets its id right away.
  String newPetId(String uid) => _pets(uid).doc().id;

   /// Creates a new pet with the id from [newPetId].
  /// createdAt is set by the server and is used for ordering
  Future<void> addPet(String uid, String id, Pet pet) {
    return _pets(uid).doc(id).set({
      ...pet.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Saves the changes to an existing pet (createdAt stays the same)
  Future<void> updatePet(String uid, Pet pet) {
    return _pets(uid).doc(pet.id).update(pet.toMap());
  }

  /// Changes only the pet's current weight.
  /// Kept equal to the pet's latest weight entry. (null = no entries)
  Future<void> setWeight(String uid, String petId, double? weightKg) {
    return _pets(uid).doc(petId).update({'weightKg': weightKg});
  }

  /// Deletes the pet and every record linked to it
  /// (reminders, health records, weights, supplies, photos)
  /// in one batch, so nothing is left without an owner
  Future<void> deletePet(String uid, String petId) async {
    final batch = _db.batch();
    final userDoc = _db.collection('users').doc(uid);

    for (final name in _linkedCollections) {
      final linked = await userDoc
          .collection(name)
          .where('petId', isEqualTo: petId)
          .get();
      for (final doc in linked.docs) {
        batch.delete(doc.reference);
      }
    }

    batch.delete(_pets(uid).doc(petId));
    await batch.commit();
  }
}