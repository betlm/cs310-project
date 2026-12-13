import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/weight_entry.dart';

/// Reads and writes the signed-in user's weight entries in Firestore.
///
/// Path: users/{uid}/weights/{entryId}  (each one has a 'petId' field)
/// Screens never use this class directly; they go through WeightProvider
class WeightService {
  WeightService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// users/{uid}/weights
  CollectionReference<Map<String, dynamic>> _weights(String uid) {
    return _db.collection('users').doc(uid).collection('weights');
  }

  /// Live list of all weight entries, oldest date first (for the chart).
  Stream<List<WeightEntry>> watchWeights(String uid) {
    return _weights(uid)
        .orderBy('date')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => WeightEntry.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> addWeight(String uid, WeightEntry entry) {
    return _weights(uid).add(entry.toMap());
  }

  Future<void> updateWeight(String uid, WeightEntry entry) {
    return _weights(uid).doc(entry.id).update(entry.toMap());
  }

  Future<void> deleteWeight(String uid, String entryId) {
    return _weights(uid).doc(entryId).delete();
  }
}