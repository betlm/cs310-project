import 'package:flutter/material.dart';

import 'routes/app_routes.dart';
import 'theme/app_theme.dart';

import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/settings_provider.dart';

/// Starts Firebase before the app is shown.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Saved theme and language (SharedPreferences)
  final settings = SettingsProvider();
  await settings.load();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider.value(value: settings),
      ],
      child: const PetPocketApp(),
    ),
  );
}

/// Root widget: applies the shared themes and the named routes
/// Rebuilds when the theme or language changes in SettingsProvider
class PetPocketApp extends StatelessWidget {
  const PetPocketApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return MaterialApp(
      title: 'PetPocket',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: settings.isDark ? ThemeMode.dark : ThemeMode.light,
      themeAnimationDuration: Duration.zero,
      initialRoute: AppRoutes.welcome,
      routes: AppRoutes.routes,
    );
  }
}
