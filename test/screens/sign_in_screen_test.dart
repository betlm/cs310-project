import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:cs310_project/data/app_state.dart';
import 'package:cs310_project/providers/auth_provider.dart';
import 'package:cs310_project/screens/auth/sign_in_screen.dart';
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

  /// Opens the sign-in screen on a tall phone screen, so every field
  /// and the button are visible without scrolling.
  Future<void> openScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: const MaterialApp(home: SignInScreen()),
      ),
    );
  }

  Future<void> fillForm(
    WidgetTester tester, {
    required String email,
    required String password,
  }) async {
    await tester.enterText(find.byType(TextFormField).first, email);
    await tester.enterText(find.byType(TextFormField).last, password);
  }

  testWidgets('an empty form shows both errors and does not sign in',
      (tester) async {
    await openScreen(tester);

    await tester.tap(find.text('Sign in'));
    await tester.pump();

    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
    expect(service.signInEmails, isEmpty);
  });

  testWidgets('a password shorter than 8 characters is rejected',
      (tester) async {
    await openScreen(tester);
    await fillForm(tester, email: 'ayca@example.com', password: 'short');

    await tester.tap(find.text('Sign in'));
    await tester.pump();

    expect(
      find.text('Password must be at least 8 characters'),
      findsOneWidget,
    );
    expect(service.signInEmails, isEmpty);
  });

  testWidgets('a wrong password shows the error message from the service',
      (tester) async {
    service.failWith = const AuthFailure('authErrorInvalidCredential');
    await openScreen(tester);
    await fillForm(tester, email: 'ayca@example.com', password: 'wrongpass1');

    await tester.tap(find.text('Sign in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Incorrect email or password.'), findsOneWidget);
    expect(service.signInEmails, ['ayca@example.com']);
  });
}