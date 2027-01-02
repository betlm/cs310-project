import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../home/main_shell.dart';
import 'welcome_screen.dart';
import 'verify_email_screen.dart';

/// Decides the first screen: Welcome if nobody is signed in,
/// Verify email if the email is not verified yet, Home otherwise.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Firebase has not reported the saved session yet.
    if (!auth.initialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!auth.isSignedIn) return const WelcomeScreen();
    // Signed in, but the link in the verification email was not clicked yet.
    if (!auth.isEmailVerified) return const VerifyEmailScreen();
    return const MainShell();
  }
}
