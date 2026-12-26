import 'package:flutter/material.dart';

import 'routes/app_routes.dart';
import 'theme/app_theme.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';

import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/pet_provider.dart';
import 'providers/reminder_provider.dart';
import 'providers/supply_provider.dart';
import 'providers/weight_provider.dart';
import 'providers/health_provider.dart';
import 'providers/photo_provider.dart';
import 'providers/sync_status_provider.dart';
import 'services/notification_service.dart';
import 'widgets/offline_banner.dart';

/// Starts Firebase before the app is shown.
/// Gives the app one place to reach its SnackBars (see builder below).
final GlobalKey<ScaffoldMessengerState> messengerKey =
    GlobalKey<ScaffoldMessengerState>();
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    // Offline cache: loaded data stays on the device, so the lists still
  // show without a connection. Writes made offline are sent when the
  // connection is back. Must be set before Firestore is used.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: 100 * 1024 * 1024, // 100 MB
  );
  // Saved theme and language (SharedPreferences)
  final settings = SettingsProvider();
  await settings.load();
  // Reminder notifications (flutter_local_notifications)
  await NotificationService.instance.init();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider.value(value: settings),
        // PetProvider follows the signed-in user: AuthProvider gives it the uid.
        ChangeNotifierProxyProvider<AuthProvider, PetProvider>(
          create: (_) => PetProvider(),
          update: (_, auth, pets) => pets!..setUser(auth.uid),
        ),
        // ReminderProvider also follows the signed-in user.
        ChangeNotifierProxyProvider<AuthProvider, ReminderProvider>(
          create: (_) => ReminderProvider(),
          update: (_, auth, reminders) => reminders!..setUser(auth.uid),
        ),
        // SupplyProvider also follows the signed-in user.
        ChangeNotifierProxyProvider<AuthProvider, SupplyProvider>(
          create: (_) => SupplyProvider(),
          update: (_, auth, supplies) => supplies!..setUser(auth.uid),
        ),
        // WeightProvider also follows the signed-in user
        ChangeNotifierProxyProvider<AuthProvider, WeightProvider>(
          create: (_) => WeightProvider(),
          update: (_, auth, weights) => weights!..setUser(auth.uid),
        ),
        // HealthProvider also follows the signed-in user
        ChangeNotifierProxyProvider<AuthProvider, HealthProvider>(
          create: (_) => HealthProvider(),
          update: (_, auth, health) => health!..setUser(auth.uid),
        ),
        // PhotoProvider also follows the signed-in user
        ChangeNotifierProxyProvider<AuthProvider, PhotoProvider>(
          create: (_) => PhotoProvider(),
          update: (_, auth, photos) => photos!..setUser(auth.uid),
        ),
        // SyncStatusProvider tells if the app shows saved (offline) data
        ChangeNotifierProxyProvider<AuthProvider, SyncStatusProvider>(
          create: (_) => SyncStatusProvider(),
          update: (_, auth, sync) => sync!..setUser(auth.uid),
        ),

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
            scaffoldMessengerKey: messengerKey,
      // Any touch on the screen closes the current SnackBar and the ones
      // waiting in the queue, so old messages never pile up.
      builder: (context, child) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => messengerKey.currentState?.clearSnackBars(),
        child: OfflineScope(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}