import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../l10n/app_strings.dart';
import 'map_sheet.dart';

import 'package:provider/provider.dart';

import '../../../providers/settings_provider.dart';

/// Logo, app name, subtitle and the map button at the top of Home.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuild when theme or language changes (HomeHeader is const)
    context.watch<SettingsProvider>();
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
        const _MapButton(),
      ],
    );
  }
}

/// Map button at the top right of Home: opens the map sheet
/// (nearby vets and pet shops on Google Maps)
class _MapButton extends StatelessWidget {
  const _MapButton();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => showMapSheet(context),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.lightMint,
          border: Border.all(color: AppColors.mintBorder),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Image.asset(
            'assets/images/icon_map_pin.png',
            color: AppColors.mapIcon,
          ),
        ),
      ),
    );
  }
}