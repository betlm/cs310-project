import 'package:firebase_auth/firebase_auth.dart';

import '../data/app_state.dart';

/// Thrown by AuthService; [key] is an AppStrings key.
class AuthFailure implements Exception {
  final String key;
  const AuthFailure(this.key);
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<User?> get authStateChanges => _auth.userChanges();
  User? get currentUser => _auth.currentUser;

  Future<void> signIn(String email, String password) => _run(
    () => _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
  );

  Future<void> signUp(String name, String email, String password) =>
      _run(() async {
        final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        await cred.user?.updateDisplayName(name.trim());
        // Verification email. A failure here must not block the sign-up.
        try {
          await _auth.setLanguageCode(appLanguage);
          await cred.user?.sendEmailVerification();
        } catch (_) {}
      });

  Future<void> sendPasswordReset(String email) => _run(() async {
    await _auth.setLanguageCode(appLanguage);
    await _auth.sendPasswordResetEmail(email: email.trim());
  });
    /// Sends the verification email again (used by the Verify email screen).
  Future<void> sendEmailVerification() => _run(() async {
    final user = _auth.currentUser;
    if (user == null) throw const AuthFailure('authErrorGeneric');
    await _auth.setLanguageCode(appLanguage);
    await user.sendEmailVerification();
  });

  /// Gets the latest user data from Firebase and tells whether the
  /// email is verified (the link in the email was clicked).
  Future<bool> reloadUser() async {
    await _run(() async => _auth.currentUser?.reload());
    return _auth.currentUser?.emailVerified ?? false;
  }

  Future<void> signOut() => _auth.signOut();

  /// Changes the signed-in user's name (shown on the Profile card).
  Future<void> updateDisplayName(String name) => _run(() async {
    final user = _auth.currentUser;
    if (user == null) throw const AuthFailure('authErrorGeneric');
    await user.updateDisplayName(name.trim());
    // Reload so userChanges() sends the new name to AuthProvider.
    await user.reload();
  });

  /// Changes the password. Firebase asks for a recent sign-in first,
  /// so the current password is checked again (re-authentication).
  Future<void> changePassword(String currentPassword, String newPassword) =>
      _run(() async {
        final user = _auth.currentUser;
        final email = user?.email;
        if (user == null || email == null) {
          throw const AuthFailure('authErrorGeneric');
        }

        final credential = EmailAuthProvider.credential(
          email: email,
          password: currentPassword,
        );
        try {
          await user.reauthenticateWithCredential(credential);
        } on FirebaseAuthException catch (e) {
          if (e.code == 'invalid-credential' || e.code == 'wrong-password') {
            throw const AuthFailure('authErrorWrongCurrentPassword');
          }
          rethrow;
        }

        await user.updatePassword(newPassword);
      });

    Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on AuthFailure {
      // Already has the right message key: pass it on unchanged.
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_keyFor(e.code));
    } catch (_) {
      throw const AuthFailure('authErrorGeneric');
    }
  }

  String _keyFor(String code) {
    switch (code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'authErrorInvalidCredential';
      case 'email-already-in-use':
        return 'authErrorEmailInUse';
      case 'weak-password':
        return 'authErrorWeakPassword';
      case 'invalid-email':
        return 'authErrorInvalidEmail';
      case 'network-request-failed':
        return 'authErrorNetwork';
      case 'too-many-requests':
        return 'authErrorTooManyRequests';
      case 'user-disabled':
        return 'authErrorUserDisabled';
      default:
        return 'authErrorGeneric';
    }
  }
}
