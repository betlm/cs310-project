import 'package:flutter_test/flutter_test.dart';

import 'package:cs310_project/providers/auth_provider.dart';
import 'package:cs310_project/services/auth_service.dart';

import '../helpers/fake_auth_service.dart';

void main() {
  late FakeAuthService service;
  late AuthProvider auth;

  setUp(() {
    service = FakeAuthService();
    auth = AuthProvider(service: service);
  });

  tearDown(() {
    auth.dispose();
    service.dispose();
  });

  test('a signed-out user is never treated as verified', () {
    expect(auth.isEmailVerified, isFalse);
  });

  test('check returns a message while the link is not clicked', () async {
    expect(await auth.checkEmailVerified(), 'emailNotVerifiedYet');
  });

  test('check succeeds after the link was clicked', () async {
    service.emailVerified = true;

    expect(await auth.checkEmailVerified(), isNull);
  });

  test('resend sends one email and returns no error', () async {
    expect(await auth.resendVerificationEmail(), isNull);
    expect(service.verificationEmailsSent, 1);
  });

  test('resend passes on the error from the service', () async {
    service.failWith = const AuthFailure('authErrorTooManyRequests');

    expect(await auth.resendVerificationEmail(), 'authErrorTooManyRequests');
    expect(service.verificationEmailsSent, 0);
  });
}