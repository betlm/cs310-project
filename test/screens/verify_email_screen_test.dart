import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:cs310_project/data/app_state.dart';
import 'package:cs310_project/providers/auth_provider.dart';
import 'package:cs310_project/screens/auth/verify_email_screen.dart';
import 'package:cs310_project/services/auth_service.dart';

import '../helpers/fake_auth_service.dart';

void main() {
  late FakeAuthService service;
  late AuthProvider auth;

  setUp(() {
    appLanguage = 'en';
    service = FakeAuthService();
    auth = AuthProvider(service: service);
  });

  tearDown(() {
    auth.dispose();
    service.dispose();
  });

  Future<void> openScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: const MaterialApp(home: VerifyEmailScreen()),
      ),
    );
  }

  testWidgets('checking before clicking the link shows a message',
      (tester) async {
    await openScreen(tester);

    await tester.tap(find.text("I've verified my email"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.text(
        'Your email is not verified yet. Click the link in the email first.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('send again sends a new email and says so', (tester) async {
    await openScreen(tester);

    await tester.tap(find.text('Send the email again'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(service.verificationEmailsSent, 1);
    expect(
      find.text('Verification email sent. Check your inbox and spam folder.'),
      findsOneWidget,
    );
  });

  testWidgets('a failed resend shows the error from the service',
      (tester) async {
    service.failWith = const AuthFailure('authErrorTooManyRequests');
    await openScreen(tester);

    await tester.tap(find.text('Send the email again'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Too many attempts. Try again later.'), findsOneWidget);
    expect(service.verificationEmailsSent, 0);
  });
}