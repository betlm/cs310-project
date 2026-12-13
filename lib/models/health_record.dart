import 'package:cloud_firestore/cloud_firestore.dart';

/// Record types from the Create / edit record dropdown
/// The Health history filter chips use the same list
enum HealthRecordType {
  vaccination,
  vetVisit,
  checkUp,
  medication,
  parasiteTreatment,
  feedingNote,
  other,
}

/// A dated health record for one pet
class HealthRecord {
  final String id;
  final String petId;
  final HealthRecordType type;
  final String title;
  final DateTime date;
  final String? notes;
  final String? attachmentUrl; // optional JPG/PNG photo

  const HealthRecord({
    required this.id,
    required this.petId,
    required this.type,
    required this.title,
    required this.date,
    this.notes,
    this.attachmentUrl,
  });

  // ---------- Firestore ----------

  /// Converts the record to a map for Firestore.
  /// The id is the document id, so it is not stored in the map.
  Map<String, dynamic> toMap() {
    return {
      'petId': petId,
      'type': type.name,
      'title': title,
      'date': Timestamp.fromDate(date),
      'notes': notes,
      'attachmentUrl': attachmentUrl,
    };
  }

  /// Builds a record from a Firestore document.
  /// Missing or null fields get a safe default instead of crashing.
  factory HealthRecord.fromMap(String id, Map<String, dynamic> map) {
    return HealthRecord(
      id: id,
      petId: map['petId'] as String? ?? '',
      type: HealthRecordType.values.firstWhere(
        (t) => t.name == map['type'],
        orElse: () => HealthRecordType.other,
      ),
      title: map['title'] as String? ?? '',
      date: (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      notes: map['notes'] as String?,
      attachmentUrl: map['attachmentUrl'] as String?,
    );
  }
}
