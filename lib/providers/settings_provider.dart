import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_state.dart';

/// Theme and language 
/// Saved with SharedPreferences
class SettingsProvider extends ChangeNotifier {
  static const String _languageKey = 'language';
  static const String _appearanceKey = 'appearance';

  String get language => appLanguage;
  String get appearance => appAppearance;
  bool get isDark => isDarkMode();

  /// Reads the saved settings 
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    appLanguage = prefs.getString(_languageKey) ?? 'en';
    appAppearance = prefs.getString(_appearanceKey) ?? 'light';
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
}