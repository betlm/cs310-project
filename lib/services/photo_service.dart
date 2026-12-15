import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/pet_photo.dart';

/// Reads and writes the signed-in user's pet photos in Firestore.
/// This is the only place that talks to the database for photos.
///
/// Path: users/{uid}/photos/{photoId}  (each one has a 'petId' field)
/// The image itself is a small compressed picture saved as text
/// ("data:image/jpeg;base64,...") in the 'imageUrl' field.
/// Screens never use this class directly; they go through PhotoProvider.
class PhotoService {
  PhotoService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// users/{uid}/photos
  CollectionReference<Map<String, dynamic>> _photos(String uid) {
    return _db.collection('users').doc(uid).collection('photos');
  }

  /// Live list of all of the user's photos.
  /// Emits again every time a photo is added or deleted.
  Stream<List<PetPhoto>> watchPhotos(String uid) {
    return _photos(uid).snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => PetPhoto.fromMap(doc.id, doc.data()))
          .toList(),
    );
  }

  /// Saves a new photo and returns its Firestore id.
  Future<String> addPhoto(String uid, PetPhoto photo) async {
    final doc = await _photos(uid).add(photo.toMap());
    return doc.id;
  }

  /// Deletes one photo.
  Future<void> deletePhoto(String uid, String photoId) {
    return _photos(uid).doc(photoId).delete();
  }

  /// Deletes several photos in a single batch (selection mode).
  Future<void> deletePhotos(String uid, List<String> photoIds) async {
    final batch = _db.batch();
    for (final id in photoIds) {
      batch.delete(_photos(uid).doc(id));
    }
    await batch.commit();
  }
}