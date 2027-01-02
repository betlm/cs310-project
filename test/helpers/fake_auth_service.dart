import 'dart:async';

import 'package:cs310_project/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// In-memory stand-in for AuthService. No Firebase, no network.
/// Set [failWith] to make every call fail the way the real service does.
class FakeAuthService implements AuthService {
  final StreamController<User?> _controller =
      StreamController<User?>.broadcast();

  /// When set, every call throws it.
  AuthFailure? failWith;

  /// Emails that signIn was called with, in order.
  final List<String> signInEmails = [];


  /// What reloadUser returns: set it to true to act as if the link was clicked.
  bool emailVerified = false;

  /// How many times a verification email was sent.
  int verificationEmailsSent = 0;

  void _failIfNeeded() {
    final failure = failWith;
    if (failure != null) throw failure;
  }

  @override
  Stream<User?> get authStateChanges => _controller.stream;

  @override
  User? get currentUser => null;

  @override
  Future<void> signIn(String email, String password) async {
    signInEmails.add(email);
    _failIfNeeded();
  }

  @override
  Future<void> signUp(String name, String email, String password) async {
    _failIfNeeded();
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    _failIfNeeded();
  }

  @override
  Future<void> sendEmailVerification() async {
    _failIfNeeded();
    verificationEmailsSent++;
  }

  @override
  Future<bool> reloadUser() async {
    _failIfNeeded();
    return emailVerified;
  }
  @override
  Future<void> signOut() async {}

  @override
  Future<void> updateDisplayName(String name) async {
    _failIfNeeded();
  }

  @override
  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    _failIfNeeded();
  }

  void dispose() => _controller.close();
}