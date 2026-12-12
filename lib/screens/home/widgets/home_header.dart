import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../l10n/app_strings.dart';

import 'package:provider/provider.dart';

import '../../../providers/settings_provider.dart';

/// Logo, app name, subtitle and the Light/Dark toggle at the top of Home.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Image.asset('assets/images/logo.png', width: 52, height: 52),
        const SizedBox(width: AppSpacing.sm + AppSpacing.xs), // 12
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // FittedBox: shrinks the title on small screens instead of
              // breaking "PetPocket" into two lines.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  AppStrings.get('appName'),
                  style: textTheme.headlineLarge?.copyWith(
                    fontSize: 30,
                    height: 1.1,
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  AppStrings.get('appSubtitle'),
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        const _ThemeToggle(),
      ],
    );
  }
}

/// Light / Dark segmented toggle. Uses the same setting as Preferences so both always show the same choice.
class _ThemeToggle extends StatelessWidget {
  const _ThemeToggle();

  /// Saves the choice; SettingsProvider updates every screen.
  void _select(BuildContext context, String value) {
    context.read<SettingsProvider>().setAppearance(value);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<SettingsProvider>().isDark;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppColors.lightMint,
        border: Border.all(color: AppColors.mintBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _option(
            AppStrings.get('light'),
            selected: !isDark,
            onTap: () => _select(context, 'light'),
          ),
          const SizedBox(width: 2),
          _option(
            AppStrings.get('dark'),
            selected: isDark,
            onTap: () => _select(context, 'dark'),
          ),
        ],
      ),
    );
  }

  /// One side of the toggle; the selected side gets a cream background
  /// and a small shadow.
  Widget _option(
    String label, {
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.background : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.cardShadow,
                    blurRadius: 7,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'DM Sans',
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: selected ? AppColors.darkGreen : AppColors.secondaryText,
          ),
        ),
      ),
    );
  }
}
