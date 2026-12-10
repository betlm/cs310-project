import 'package:firebase_auth/firebase_auth.dart';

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
      });

  Future<void> sendPasswordReset(String email) =>
      _run(() => _auth.sendPasswordResetEmail(email: email.trim()));

  Future<void> signOut() => _auth.signOut();

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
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
