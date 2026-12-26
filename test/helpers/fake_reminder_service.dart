import 'dart:async';

import 'package:cs310_project/models/reminder.dart';
import 'package:cs310_project/services/reminder_service.dart';

/// In-memory stand-in for ReminderService.
/// `implements` does not run the real constructor, so Firebase never starts.
class FakeReminderService implements ReminderService {
  final Map<String, List<Reminder>> _store = {};
  final Map<String, StreamController<List<Reminder>>> _controllers = {};
  int _nextId = 1;

  /// Uids that watchReminders was called with, in order.
  final List<String> watchedUids = [];

  /// When true, add / update / delete throw (simulates a failed write).
  bool failWrites = false;

  /// When true, add / update / delete never finish (simulates being offline:
  /// Firestore keeps the change on the phone and does not answer).
  bool hangWrites = false;

  StreamController<List<Reminder>> _controller(String uid) {
    return _controllers.putIfAbsent(
      uid,
      () => StreamController<List<Reminder>>.broadcast(),
    );
  }

  /// Puts reminders into a user's "database" and notifies listeners.
  void seed(String uid, List<Reminder> reminders) {
    _store[uid] = List.of(reminders);
    _controller(uid).add(List.of(_store[uid]!));
  }

  /// Makes the stream of a user emit an error (simulates a read failure).
  void emitError(String uid) {
    _controller(uid).addError(Exception('fake load error'));
  }

  @override
  Stream<List<Reminder>> watchReminders(String uid) async* {
    watchedUids.add(uid);
    yield List.of(_store[uid] ?? const <Reminder>[]);
    yield* _controller(uid).stream;
  }

  @override
  Future<String> addReminder(String uid, Reminder reminder) async {
    if (failWrites) throw Exception('fake write error');
    if (hangWrites) await Completer<void>().future;
    final id = 'fake-${_nextId++}';
    final saved = Reminder(
      id: id,
      petId: reminder.petId,
      title: reminder.title,
      category: reminder.category,
      repeat: reminder.repeat,
      date: reminder.date,
      hour: reminder.hour,
      minute: reminder.minute,
      sendNotification: reminder.sendNotification,
      note: reminder.note,
      isCompleted: reminder.isCompleted,
    );
    seed(uid, [...?_store[uid], saved]);
    return id;
  }

  @override
  Future<void> updateReminder(String uid, Reminder reminder) async {
    if (failWrites) throw Exception('fake write error');
    if (hangWrites) await Completer<void>().future;
    seed(uid, [
      for (final r in _store[uid] ?? const <Reminder>[])
        if (r.id == reminder.id) reminder else r,
    ]);
  }

  @override
  Future<void> deleteReminder(String uid, String reminderId) async {
    if (failWrites) throw Exception('fake write error');
    if (hangWrites) await Completer<void>().future;
    seed(uid, [
      for (final r in _store[uid] ?? const <Reminder>[])
        if (r.id != reminderId) r,
    ]);
  }
}