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

  static const List<String> _languages = ['en', 'tr'];
  static const List<String> _appearances = ['light', 'dark', 'system'];

  String get language => appLanguage;
  String get appearance => appAppearance;
  bool get isDark => isDarkMode();
  bool get notificationsOn => notificationsEnabled;

  /// Reads the saved settings
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      appLanguage = _readChoice(prefs, _languageKey, _languages, 'en');
      appAppearance = _readChoice(prefs, _appearanceKey, _appearances, 'light');
      notificationsEnabled = _readBool(prefs, _notificationsKey, true);
    } catch (_) {
      // Storage could not be read: start with the defaults.
      appLanguage = 'en';
      appAppearance = 'light';
      notificationsEnabled = true;
    }
    notifyListeners();
  }

  /// Returns the saved text if it is one of [allowed], otherwise [fallback].
  static String _readChoice(
    SharedPreferences prefs,
    String key,
    List<String> allowed,
    String fallback,
  ) {
    final value = prefs.get(key);
    if (value is String && allowed.contains(value)) return value;
    return fallback;
  }

  /// Returns the saved bool, or [fallback] if it is missing or not a bool.
  static bool _readBool(SharedPreferences prefs, String key, bool fallback) {
    final value = prefs.get(key);
    return value is bool ? value : fallback;
  }

  /// 'en' or 'tr'
  Future<void> setLanguage(String value) async {
    if (!_languages.contains(value)) return;
    appLanguage = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, value);
  }

  /// 'light', 'dark' or 'system'
  Future<void> setAppearance(String value) async {
    if (!_appearances.contains(value)) return;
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
