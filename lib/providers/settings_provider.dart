import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_state.dart';
import '../services/notification_service.dart';

/// Theme and language
/// Saved with SharedPreferences
class SettingsProvider extends ChangeNotifier {
  static const String _languageKey = 'language';
  static const String _appearanceKey = 'appearance';
  static const String _notificationsKey = 'notifications';

  String get language => appLanguage;
  String get appearance => appAppearance;
  bool get isDark => isDarkMode();
  bool get notificationsOn => notificationsEnabled;

  /// Reads the saved settings
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    appLanguage = prefs.getString(_languageKey) ?? 'en';
    appAppearance = prefs.getString(_appearanceKey) ?? 'light';
    notificationsEnabled = prefs.getBool(_notificationsKey) ?? true;
    notifyListeners();
  }

  /// 'en' or 'tr'
  Future<void> setLanguage(String value) async {
    appLanguage = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, value);
  }

  /// 'light', 'dark' or 'system'
  Future<void> setAppearance(String value) async {
    appAppearance = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_appearanceKey, value);
  }


  /// Turns reminder notifications on or off for the whole app.
  Future<void> setNotificationsOn(bool value) async {
    notificationsEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notificationsKey, value);
    // Off: cancels every notification. On: schedules them again.
    await NotificationService.instance.resync();
  }
}
