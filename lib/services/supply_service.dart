import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/supply_item.dart';

/// Reads and writes the signed in user's supply items in Firestore
///
/// Path: users/{uid}/supplies/{itemId}  (each one has a 'petId' field)
/// Screens never use this class directly; they go through SupplyProvider
class SupplyService {
  SupplyService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// users/{uid}/supplies
  CollectionReference<Map<String, dynamic>> _supplies(String uid) {
    return _db.collection('users').doc(uid).collection('supplies');
  }

  /// Live list of all of the user's supply items, oldest first
  Stream<List<SupplyItem>> watchSupplies(String uid) {
    return _supplies(uid)
        .orderBy('createdAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => SupplyItem.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  /// Creates a new item and returns its Firestore id
  Future<String> addSupply(String uid, SupplyItem item) async {
    final doc = await _supplies(uid).add({
      ...item.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  /// Saves the changes 
  Future<void> updateSupply(String uid, SupplyItem item) {
    return _supplies(uid).doc(item.id).update(item.toMap());
  }

  /// Changes only the 'bought' field (checkbox on the list)
  Future<void> setBought(String uid, String itemId, bool bought) {
    return _supplies(uid).doc(itemId).update({'bought': bought});
  }

  /// Deletes one item
  Future<void> deleteSupply(String uid, String itemId) {
    return _supplies(uid).doc(itemId).delete();
  }

  /// Deletes every bought item of one pet in a single batch
  /// ("Clear purchased" button)
  Future<void> clearPurchased(String uid, String petId) async {
    final snapshot =
        await _supplies(uid).where('petId', isEqualTo: petId).get();

    final batch = _db.batch();
    for (final doc in snapshot.docs) {
      if (doc.data()['bought'] == true) {
        batch.delete(doc.reference);
      }
    }
    await batch.commit();
  }
}