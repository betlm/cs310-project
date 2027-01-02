import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_strings.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/primary_button.dart';

/// Shown by AuthGate when the user is signed in but has not clicked
/// the link in the verification email yet. Home opens only after that.
class VerifyEmailScreen extends StatelessWidget {
  const VerifyEmailScreen({super.key});

  Future<void> _check(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading) return;
    final messenger = ScaffoldMessenger.of(context);

    final errorKey = await auth.checkEmailVerified();
    // On success AuthGate replaces this screen with Home by itself.
    if (errorKey != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(AppStrings.get(errorKey))),
      );
    }
  }

  Future<void> _resend(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading) return;
    final messenger = ScaffoldMessenger.of(context);

    final errorKey = await auth.resendVerificationEmail();
    messenger.showSnackBar(
      SnackBar(content: Text(AppStrings.get(errorKey ?? 'verifyEmailSent'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  const Icon(
                    Icons.mark_email_unread_outlined,
                    size: 72,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    AppStrings.get('verifyEmailTitle'),
                    style: AppTextStyles.headingMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    AppStrings.get('verifyEmailMessage'),
                    style: AppTextStyles.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    auth.email,
                    style: AppTextStyles.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  PrimaryButton(
                    text: AppStrings.get('verifyEmailCheck'),
                    onPressed: auth.isLoading ? null : () => _check(context),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: auth.isLoading ? null : () => _resend(context),
                    child: Text(AppStrings.get('verifyEmailResend')),
                  ),
                  TextButton(
                    onPressed: auth.isLoading ? null : () => auth.signOut(),
                    child: Text(AppStrings.get('signOut')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}