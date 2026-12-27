import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/app_state.dart' as app_state;
import '../models/reminder.dart';
import '../services/reminder_service.dart';
import '../services/notification_service.dart';
import '../utils/offline_write.dart';

/// Shared reminder state: all reminders of the signed-in user.
///
/// Gets the uid from AuthProvider (see main.dart) and listens to
/// users/{uid}/reminders through ReminderService. Screens read this
/// provider; they never talk to Firestore directly.
class ReminderProvider extends ChangeNotifier {
    ReminderProvider({
    ReminderService? service,
    this.writeTimeout = defaultWriteTimeout,
  }) : _service = service ?? ReminderService();

  final ReminderService _service;
  /// How long a write waits before it is reported as saved offline.
  final Duration writeTimeout;
  StreamSubscription<List<Reminder>>? _sub;

  String? _uid;
  List<Reminder> _reminders = [];
  bool _isLoading = false;
  String? _error; // AppStrings key, or null

  // ---------- Read ----------

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Reminders of one pet.
  List<Reminder> remindersFor(String petId) {
    return _reminders.where((r) => r.petId == petId).toList();
  }

  /// Number of upcoming reminders of one pet (shown on Home).
  int upcomingCountFor(String petId) {
    return remindersFor(petId).where(app_state.isUpcoming).length;
  }

  /// The upcoming reminder of a pet that is due first, or null.
  Reminder? nextReminderFor(String petId) {
    final upcoming = remindersFor(petId).where(app_state.isUpcoming).toList();
    if (upcoming.isEmpty) return null;

    upcoming.sort(
      (a, b) =>
          app_state.nextOccurrence(a).compareTo(app_state.nextOccurrence(b)),
    );
    return upcoming.first;
  }

  // ---------- User ----------

  /// Called from main.dart every time AuthProvider changes.
  /// Starts listening to the new user's reminders, or clears them on sign out.
  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;

    _sub?.cancel();
    _reminders = [];
    _error = null;

    if (uid == null) {
      _isLoading = false;
      // Signed out: no reminders should ring on this phone
      NotificationService.instance.cancelAll();
      return;
    }

    _isLoading = true;
    _sub = _service
        .watchReminders(uid)
        .listen(
          (reminders) {
            _reminders = reminders;
            // Keep the phone's notifications equal to this list.
            NotificationService.instance.syncReminders(reminders);
            _isLoading = false;
            _error = null;
            notifyListeners();
          },
          onError: (Object e) {
            debugPrint('ReminderProvider load error: $e');
            _isLoading = false;
            _error = 'remindersLoadError';
            notifyListeners();
          },
        );
  }

  // ---------- Write ----------
  // Each method returns null on success, 'savedOffline' when the change was
  // saved on this phone and will be sent later, or an AppStrings key on
  // failure, so the screen can show the right SnackBar.

  Future<String?> addReminder(Reminder reminder) {
    final uid = _uid;
    if (uid == null) return Future.value('reminderSaveError');
    return _write(
      () => _service.addReminder(uid, reminder),
      'reminderSaveError',
      'add',
    );
  }

  Future<String?> updateReminder(Reminder reminder) {
    final uid = _uid;
    if (uid == null) return Future.value('reminderSaveError');
    return _write(
      () => _service.updateReminder(uid, reminder),
      'reminderSaveError',
      'update',
    );
  }

  Future<String?> deleteReminder(Reminder reminder) {
    final uid = _uid;
    if (uid == null) return Future.value('reminderDeleteError');
    return _write(
      () => _service.deleteReminder(uid, reminder.id),
      'reminderDeleteError',
      'delete',
    );
  }

  /// Runs one write. It does not wait forever when the phone is offline.
  Future<String?> _write(
    Future<Object?> Function() write,
    String errorKey,
    String name,
  ) async {
    try {
      final result = await writeWithOfflineFallback(
        write,
        timeout: writeTimeout,
      );
      return result == WriteResult.savedOffline ? 'savedOffline' : null;
    } catch (e) {
      debugPrint('ReminderProvider $name error: $e');
      return errorKey;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}