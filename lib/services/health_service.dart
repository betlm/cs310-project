import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/health_record.dart';

/// Reads and writes the signed-in user's health records in Firestore.
/// This is the only place that talks to the database for health records.
///
/// Path: users/{uid}/healthRecords/{recordId}  (each one has a 'petId' field)
/// Screens never use this class directly; they go through HealthProvider.
class HealthService {
  HealthService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// users/{uid}/healthRecords
  CollectionReference<Map<String, dynamic>> _records(String uid) {
    return _db.collection('users').doc(uid).collection('healthRecords');
  }

  /// Live list of all of the user's health records.
  /// Emits again every time a record is added, edited or deleted.
  Stream<List<HealthRecord>> watchRecords(String uid) {
    return _records(uid).snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => HealthRecord.fromMap(doc.id, doc.data()))
          .toList(),
    );
  }

  /// Creates a new record and returns its Firestore id.
  Future<String> addRecord(String uid, HealthRecord record) async {
    final doc = await _records(uid).add({
      ...record.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  /// Saves the changes to an existing record.
  Future<void> updateRecord(String uid, HealthRecord record) {
    return _records(uid).doc(record.id).update(record.toMap());
  }

  /// Deletes one record.
  Future<void> deleteRecord(String uid, String recordId) {
    return _records(uid).doc(recordId).delete();
  }
}