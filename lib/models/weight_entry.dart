import 'package:cloud_firestore/cloud_firestore.dart';
/// One weight measurement it is used in the weight chart
/// /// Stored at users/{uid}/weights/{id}, linked to a pet with 'petId'.

class WeightEntry {
  final String id;
  final String petId;
  final double weightKg;
  final DateTime date;

  const WeightEntry({
    required this.id,
    required this.petId,
    required this.weightKg,
    required this.date,
  });

  /// The id is not stored inside the map: it is the document id.
  Map<String, dynamic> toMap() {
    return {
      'petId': petId,
      'weightKg': weightKg,
      'date': Timestamp.fromDate(date),
    };
  }

  /// Builds an entry from a Firestore document.
  /// Missing values fall back to safe defaults.
  factory WeightEntry.fromMap(String id, Map<String, dynamic> map) {
    return WeightEntry(
      id: id,
      petId: map['petId'] as String? ?? '',
      // Firestore may return 5 (int) instead of 5.0 (double)
      weightKg: (map['weightKg'] as num?)?.toDouble() ?? 0,
      date: (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}