import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cs310_project/data/app_state.dart';
import 'package:cs310_project/providers/settings_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The settings live in global variables (app_state.dart),
  // so put them back to their defaults before every test.
  setUp(() {
    appLanguage = 'en';
    appAppearance = 'light';
    notificationsEnabled = true;
  });

  test('uses the defaults when nothing is saved', () async {
    SharedPreferences.setMockInitialValues({});

    await SettingsProvider().load();

    expect(appLanguage, 'en');
    expect(appAppearance, 'light');
    expect(notificationsEnabled, isTrue);
  });

  test('restores the saved settings after a restart', () async {
    SharedPreferences.setMockInitialValues({
      'language': 'tr',
      'appearance': 'dark',
      'notifications': false,
    });

    final settings = SettingsProvider();
    await settings.load();

    expect(settings.language, 'tr');
    expect(settings.appearance, 'dark');
    expect(settings.isDark, isTrue);
    expect(settings.notificationsOn, isFalse);
  });

  test('unknown saved values fall back to the defaults', () async {
    SharedPreferences.setMockInitialValues({
      'language': 'fr',
      'appearance': 'purple',
    });

    await SettingsProvider().load();

    expect(appLanguage, 'en');
    expect(appAppearance, 'light');
  });

  test('wrongly typed saved values do not crash and use the defaults',
      () async {
    SharedPreferences.setMockInitialValues({
      'language': 42,
      'appearance': true,
      'notifications': 'yes',
    });

    await SettingsProvider().load();

    expect(appLanguage, 'en');
    expect(appAppearance, 'light');
    expect(notificationsEnabled, isTrue);
  });

  test('a changed setting is saved and comes back after a restart', () async {
    SharedPreferences.setMockInitialValues({});

    await SettingsProvider().setLanguage('tr');
    await SettingsProvider().setAppearance('dark');

    // Simulate a restart: reset the globals and load again.
    appLanguage = 'en';
    appAppearance = 'light';
    await SettingsProvider().load();

    expect(appLanguage, 'tr');
    expect(appAppearance, 'dark');
  });

  test('an invalid value is not saved', () async {
    SharedPreferences.setMockInitialValues({});

    await SettingsProvider().setAppearance('neon');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('appearance'), isNull);
    expect(appAppearance, 'light');
  });

  test('load notifies the listeners so the app redraws', () async {
    SharedPreferences.setMockInitialValues({'language': 'tr'});
    final settings = SettingsProvider();
    var notified = 0;
    settings.addListener(() => notified++);

    await settings.load();

    expect(notified, 1);
  });
}