import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/reminder.dart';

/// Reads and writes the signed-in user's reminders in Firestore.
/// This is the only place that talks to the database for reminders.
///
/// Path: users/{uid}/reminders/{reminderId}  (each one has a 'petId' field)
/// Screens never use this class directly; they go through ReminderProvider.
class ReminderService {
  ReminderService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// users/{uid}/reminders
  CollectionReference<Map<String, dynamic>> _reminders(String uid) {
    return _db.collection('users').doc(uid).collection('reminders');
  }

  /// Live list of all of the user's reminders.
  /// Emits again every time a reminder is added, edited or deleted.
  Stream<List<Reminder>> watchReminders(String uid) {
    return _reminders(uid).snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => Reminder.fromMap(doc.id, doc.data()))
          .toList(),
    );
  }

  /// Creates a new reminder and returns its Firestore id.
  Future<String> addReminder(String uid, Reminder reminder) async {
    final doc = await _reminders(uid)
        .add({...reminder.toMap(), 'createdAt': FieldValue.serverTimestamp()});
    return doc.id;
  }

  /// Saves the changes to an existing reminder.
  Future<void> updateReminder(String uid, Reminder reminder) {
    return _reminders(uid).doc(reminder.id).update(reminder.toMap());
  }

  /// Deletes one reminder.
  Future<void> deleteReminder(String uid, String reminderId) {
    return _reminders(uid).doc(reminderId).delete();
  }
}
