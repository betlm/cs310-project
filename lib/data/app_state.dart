import 'package:flutter/widgets.dart';
import '../models/reminder.dart';

/// 'en' or 'tr'
String appLanguage = 'en';

/// 'light', 'dark' or 'system'
String appAppearance = 'light';
/// True when the app should use dark colors
/// 'system' follows the phone's own light / dark setting
bool isDarkMode() {
  if (appAppearance == 'dark') {
    return true;
  }
  if (appAppearance == 'system') {
    final brightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    return brightness == Brightness.dark;
  }
  return false;
}



/// Whether local reminder notifications are allowed.
bool notificationsEnabled = true;

/// The next time a reminder is due.
///
/// One-time reminders use their own date. Daily reminders use today at
/// their time, or tomorrow if that time has already passed.
DateTime nextOccurrence(Reminder reminder) {
  if (reminder.repeat == RepeatType.oneTime && reminder.date != null) {
    final d = reminder.date!;
    return DateTime(d.year, d.month, d.day, reminder.hour, reminder.minute);
  }

  final now = DateTime.now();
  var next =
      DateTime(now.year, now.month, now.day, reminder.hour, reminder.minute);
  if (next.isBefore(now)) {
    next = next.add(const Duration(days: 1));
  }
  return next;
}

/// A reminder is upcoming if it is not completed and, for one-time
/// reminders, its date and time have not passed yet.
/// The same rule is used on Home and on the Reminders screen.
bool isUpcoming(Reminder reminder) {
  if (reminder.isCompleted) return false;
  if (reminder.repeat == RepeatType.daily) return true;
  return !nextOccurrence(reminder).isBefore(DateTime.now());
}