import 'package:cloud_firestore/cloud_firestore.dart';

/// Category options from the Create / edit reminder dropdown
enum ReminderCategory { medication, appointment, feeding, other }

/// A reminder either happens once or repeats every day
enum RepeatType { oneTime, daily }

/// A named reminder for one pet.
class Reminder {
  final String id;
  final String petId;
  final String title;
  final ReminderCategory category;
  final RepeatType repeat;
  final DateTime? date; // only used for one time reminders
  final int hour;
  final int minute;
  final bool sendNotification;
  final String? note;
  final bool isCompleted; // completed reminders

  const Reminder({
    required this.id,
    required this.petId,
    required this.title,
    required this.category,
    required this.repeat,
    this.date,
    required this.hour,
    required this.minute,
    this.sendNotification = true,
    this.note,
    this.isCompleted = false,
  });

  // ---------- Firestore ----------

  /// Converts the reminder to a map for Firestore.
  /// The id is the document id, so it is not stored in the map.
  /// Enums are saved as text and the date as a Timestamp.
  Map<String, dynamic> toMap() {
    return {
      'petId': petId,
      'title': title,
      'category': category.name,
      'repeat': repeat.name,
      'date': date == null ? null : Timestamp.fromDate(date!),
      'hour': hour,
      'minute': minute,
      'sendNotification': sendNotification,
      'note': note,
      'isCompleted': isCompleted,
    };
  }

  /// Builds a reminder from a Firestore document.
  /// Missing or null fields get a safe default instead of crashing.
  factory Reminder.fromMap(String id, Map<String, dynamic> map) {
    return Reminder(
      id: id,
      petId: map['petId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      category: ReminderCategory.values.firstWhere(
        (c) => c.name == map['category'],
        orElse: () => ReminderCategory.other,
      ),
      repeat: RepeatType.values.firstWhere(
        (r) => r.name == map['repeat'],
        orElse: () => RepeatType.oneTime,
      ),
      date: (map['date'] as Timestamp?)?.toDate(),
      hour: (map['hour'] as num?)?.toInt() ?? 0,
      minute: (map['minute'] as num?)?.toInt() ?? 0,
      sendNotification: map['sendNotification'] as bool? ?? true,
      note: map['note'] as String?,
      isCompleted: map['isCompleted'] as bool? ?? false,
    );
  }
}
