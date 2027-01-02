import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';
import '../services/reminder_draft_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? service, ReminderDraftService? draftService})
    : _service = service ?? AuthService(),
      _drafts = draftService ?? ReminderDraftService() {
    _user = _service.currentUser;
    _sub = _service.authStateChanges.listen((u) {
      _user = u;
      _initialized = true;
      notifyListeners();
    });
  }

  final AuthService _service;
  final ReminderDraftService _drafts;
  StreamSubscription<User?>? _sub;

  User? _user;
  bool _initialized = false;
  bool _isLoading = false;

  User? get user => _user;
  String? get uid => _user?.uid;
  String get displayName => _user?.displayName ?? '';
  String get email => _user?.email ?? '';
  bool get isSignedIn => _user != null;
  bool get isEmailVerified => _user?.emailVerified ?? false;
  bool get initialized => _initialized;
  bool get isLoading => _isLoading;

  /// Each method returns null on success, or an AppStrings key on failure.
  Future<String?> signIn(String email, String password) =>
      _guard(() => _service.signIn(email, password));

  Future<String?> signUp(String name, String email, String password) =>
      _guard(() => _service.signUp(name, email, password));

  Future<String?> sendPasswordReset(String email) =>
      _guard(() => _service.sendPasswordReset(email));

  
  Future<String?> resendVerificationEmail() =>
      _guard(() => _service.sendEmailVerification());

  /// Asks Firebase again whether the email is verified.
  /// Returns 'emailNotVerifiedYet' if the link was not clicked yet.
  Future<String?> checkEmailVerified() => _guard(() async {
    final verified = await _service.reloadUser();
    if (!verified) throw const AuthFailure('emailNotVerifiedYet');
    // The reloaded user is verified now, so AuthGate opens Home.
    _user = _service.currentUser ?? _user;
  });

  
  Future<String?> updateDisplayName(String name) =>
      _guard(() => _service.updateDisplayName(name));

  Future<String?> changePassword(String currentPassword, String newPassword) =>
      _guard(() => _service.changePassword(currentPassword, newPassword));

  Future<void> signOut() async {
    // The unfinished reminder form of this user is removed on logout
    final uid = _user?.uid;
    if (uid != null) await _drafts.clear(uid);
    await _service.signOut();
  }

  Future<String?> _guard(Future<void> Function() action) async {
    _isLoading = true;
    notifyListeners();
    try {
      await action();
      return null;
    } on AuthFailure catch (e) {
      return e.key;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}