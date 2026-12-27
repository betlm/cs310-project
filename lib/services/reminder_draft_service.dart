import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/reminder.dart';

/// An unfinished "new reminder" form.
/// Saved on the phone so it is not lost when the app is closed.
class ReminderDraft {
  const ReminderDraft({
    this.title = '',
    this.note = '',
    this.category = ReminderCategory.appointment,
    this.isDaily = false,
    this.date,
    this.hour,
    this.minute,
    this.sendNotification = true,
  });

  final String title;
  final String note;
  final ReminderCategory category;
  final bool isDaily;
  final DateTime? date;
  final int? hour;
  final int? minute;
  final bool sendNotification;

  /// A draft with nothing typed or picked is not worth saving.
  bool get isEmpty =>
      title.trim().isEmpty &&
      note.trim().isEmpty &&
      date == null &&
      hour == null;

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'note': note,
      'category': category.name,
      'isDaily': isDaily,
      'date': date?.toIso8601String(),
      'hour': hour,
      'minute': minute,
      'sendNotification': sendNotification,
    };
  }

  /// Builds a draft from saved data.
  /// Wrong or missing values get a safe default instead of crashing.
  factory ReminderDraft.fromMap(Map<String, dynamic> map) {
    final hour = map['hour'];
    final minute = map['minute'];
    final timeIsValid =
        hour is int && hour >= 0 && hour <= 23 &&
        minute is int && minute >= 0 && minute <= 59;
    final date = map['date'];

    return ReminderDraft(
      title: map['title'] is String ? map['title'] as String : '',
      note: map['note'] is String ? map['note'] as String : '',
      category: ReminderCategory.values.firstWhere(
        (c) => c.name == map['category'],
        orElse: () => ReminderCategory.appointment,
      ),
      isDaily: map['isDaily'] == true,
      date: date is String ? DateTime.tryParse(date) : null,
      hour: timeIsValid ? hour : null,
      minute: timeIsValid ? minute : null,
      sendNotification: map['sendNotification'] != false,
    );
  }
}

/// Saves and loads the unfinished reminder form with SharedPreferences.
/// The key contains the user id, so another user on the same phone
/// never sees this user's draft.
/// Saving is best effort: a failure here must never break the form.
class ReminderDraftService {
  static String keyFor(String uid) => 'reminderDraft_$uid';

  /// Returns the saved draft, or null when there is none or it is unreadable.
  Future<ReminderDraft?> load(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(keyFor(uid));
      if (raw == null) return null;

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;

      final draft = ReminderDraft.fromMap(decoded);
      return draft.isEmpty ? null : draft;
    } catch (_) {
      return null;
    }
  }

  /// Saves the draft. An empty draft removes the saved one.
  Future<void> save(String uid, ReminderDraft draft) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (draft.isEmpty) {
        await prefs.remove(keyFor(uid));
      } else {
        await prefs.setString(keyFor(uid), jsonEncode(draft.toMap()));
      }
    } catch (_) {
      // Best effort: the form still works without a saved draft.
    }
  }

  /// Removes the saved draft (after saving the reminder, or on logout).
  Future<void> clear(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(keyFor(uid));
    } catch (_) {
      // Best effort.
    }
  }
}