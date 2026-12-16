import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/app_state.dart' as app_state;
import '../l10n/app_strings.dart';
import '../models/reminder.dart';

/// Shows reminder notifications on the phone at the reminder's time,
/// also when the app is closed or the phone is locked
///
/// The rule is simple: every time the reminder list changes,
/// syncReminders() cancels all notifications and schedules them again
/// from the list so adding, editing, deleting, completing, signing in
/// and signing out all work the same way
class NotificationService {
  NotificationService._();

  /// One shared instance for the whole app.
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;

  /// The last list we got, so we can schedule again when the
  /// Notifications setting is turned back on
  List<Reminder> _lastReminders = [];

  /// How a reminder notification looks (Android channel + iOS)
  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'reminders',
      'Reminders',
      channelDescription: 'Pet care reminders from PetPocket',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  /// Called once in main() before the app starts
  Future<void> init() async {
    tz_data.initializeTimeZones();

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      // Permission is asked later (MainShell), not at startup
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await _plugin.initialize(settings);
    _ready = true;
  }

  /// Asks the user to allow notifications
  /// (Android 13+ and iOS show a system dialog once)
  Future<void> requestPermission() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  /// Makes the phone's scheduled notifications match [reminders].
  Future<void> syncReminders(List<Reminder> reminders) async {
    _lastReminders = reminders;
    if (!_ready) return;

    await _plugin.cancelAll();

    // Turned off in Profile -> Notifications
    if (!app_state.notificationsEnabled) return;

    for (final reminder in reminders) {
      // Skipped: "Send notification" off, completed, or a past one-time reminder
      if (!reminder.sendNotification || !app_state.isUpcoming(reminder)) {
        continue;
      }
      await _schedule(reminder);
    }
  }

  /// Schedules the last list again (used by the Notifications setting)
  Future<void> resync() => syncReminders(_lastReminders);

  /// Removes every notification (used on sign out)
  Future<void> cancelAll() async {
    _lastReminders = [];
    if (_ready) await _plugin.cancelAll();
  }

  Future<void> _schedule(Reminder reminder) async {
    // nextOccurrence gives the local date and time (app_state.dart)
    // Converting it to UTC gives the exact moment for the phone
    final when = tz.TZDateTime.from(app_state.nextOccurrence(reminder), tz.UTC);

    final note = reminder.note?.trim() ?? '';
    final body = note.isNotEmpty ? note : AppStrings.get('notificationBody');

    // Daily reminders repeat every day at the same time.
    final repeat = reminder.repeat == RepeatType.daily
        ? DateTimeComponents.time
        : null;

    try {
      await _plugin.zonedSchedule(
        _idFor(reminder),
        reminder.title,
        body,
        when,
        _details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: repeat,
      );
    } catch (e) {
      // If exact alarms are not allowed, show it a few minutes late
      // instead of not at all.
      debugPrint('Exact notification failed, using inexact: $e');
      await _plugin.zonedSchedule(
        _idFor(reminder),
        reminder.title,
        body,
        when,
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: repeat,
      );
    }
  }

  /// Notifications need a number id; Firestore ids are text,
  /// so we turn the text into a positive number
  int _idFor(Reminder reminder) => reminder.id.hashCode & 0x7fffffff;
}