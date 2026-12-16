import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/app_state.dart' as app_state;
import '../models/reminder.dart';
import '../services/reminder_service.dart';
import '../services/notification_service.dart';

/// Shared reminder state: all reminders of the signed-in user.
///
/// Gets the uid from AuthProvider (see main.dart) and listens to
/// users/{uid}/reminders through ReminderService. Screens read this
/// provider; they never talk to Firestore directly.
class ReminderProvider extends ChangeNotifier {
  ReminderProvider({ReminderService? service})
    : _service = service ?? ReminderService();

  final ReminderService _service;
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
  // Each method returns null on success, or an AppStrings key on failure
  // so the screen can show the right SnackBar.

  Future<String?> addReminder(Reminder reminder) async {
    final uid = _uid;
    if (uid == null) return 'reminderSaveError';
    try {
      await _service.addReminder(uid, reminder);
      return null;
    } catch (e) {
      debugPrint('ReminderProvider add error: $e');
      return 'reminderSaveError';
    }
  }

  Future<String?> updateReminder(Reminder reminder) async {
    final uid = _uid;
    if (uid == null) return 'reminderSaveError';
    try {
      await _service.updateReminder(uid, reminder);
      return null;
    } catch (e) {
      debugPrint('ReminderProvider update error: $e');
      return 'reminderSaveError';
    }
  }

  Future<String?> deleteReminder(Reminder reminder) async {
    final uid = _uid;
    if (uid == null) return 'reminderDeleteError';
    try {
      await _service.deleteReminder(uid, reminder.id);
      return null;
    } catch (e) {
      debugPrint('ReminderProvider delete error: $e');
      return 'reminderDeleteError';
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}