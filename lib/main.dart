import 'package:flutter/material.dart';
import 'data/app_state.dart';
import 'routes/app_routes.dart';
import 'theme/app_theme.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';

/// Starts Firebase before the app is shown.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
    runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        // Betül'ün provider'ları buraya eklenecek (SettingsProvider, PetProvider)
      ],
      child: const PetPocketApp(),
    ),
  );
}
/// Root widget: applies the shared themes and the named routes
class PetPocketApp extends StatefulWidget {
  const PetPocketApp({super.key});

  @override
  State<PetPocketApp> createState() => _PetPocketAppState();
}

class _PetPocketAppState extends State<PetPocketApp> {
  @override
  void initState() {
    super.initState();
    // Screens call refreshApp() after changing appAppearance
    refreshApp = () {
      setState(() {});
    };
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PetPocket',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: isDarkMode() ? ThemeMode.dark : ThemeMode.light,
      themeAnimationDuration: Duration.zero,
      initialRoute: AppRoutes.welcome,
      routes: AppRoutes.routes,
    );
  }
}