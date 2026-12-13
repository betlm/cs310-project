import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../home/main_shell.dart';
import 'welcome_screen.dart';

/// Decides the first screen: Home if a user is signed in, Welcome otherwise.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Firebase has not reported the saved session yet.
    if (!auth.initialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return auth.isSignedIn ? const MainShell() : const WelcomeScreen();
  }
}
