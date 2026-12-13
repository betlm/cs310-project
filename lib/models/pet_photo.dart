import 'package:cloud_firestore/cloud_firestore.dart';

/// A photo in a pet's album
class PetPhoto {
  final String id;
  final String petId;
  final String imageUrl; // link to the image
  final DateTime addedAt;

  const PetPhoto({
    required this.id,
    required this.petId,
    required this.imageUrl,
    required this.addedAt,
  });

  // ---------- Firestore ----------

  /// Converts the photo to a map for Firestore.
  /// The id is the document id, so it is not stored in the map.
  Map<String, dynamic> toMap() {
    return {
      'petId': petId,
      'imageUrl': imageUrl,
      'addedAt': Timestamp.fromDate(addedAt),
    };
  }

  /// Builds a photo from a Firestore document.
  /// Missing or null fields get a safe default instead of crashing.
  factory PetPhoto.fromMap(String id, Map<String, dynamic> map) {
    return PetPhoto(
      id: id,
      petId: map['petId'] as String? ?? '',
      imageUrl: map['imageUrl'] as String? ?? '',
      addedAt: (map['addedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
