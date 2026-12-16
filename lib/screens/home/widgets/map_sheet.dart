import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_strings.dart';
import '../../../theme/app_colors.dart';

/// Opens the map sheet from the map button on Home
Future<void> showMapSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.background,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const MapSheet(),
  );
}

/// Lists nearby vets and pet shops. Each row opens Google Maps with a
/// search around the user. Google Maps uses the phone's location itself
class MapSheet extends StatelessWidget {
  const MapSheet({super.key});

  /// Closes the sheet and opens Google Maps with [query] (e.g. "veteriner")
  /// Opens the Google Maps app if it is installed, otherwise the browser
  Future<void> _openMaps(BuildContext context, String query) async {
    // Taken before closing the sheet, so the error can still be shown
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);

    final url = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
    );

    var opened = false;
    try {
      opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      opened = false;
    }

    if (!opened) {
      messenger.showSnackBar(
        SnackBar(content: Text(AppStrings.get('mapOpenError'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.get('mapSheetTitle'),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.darkGreen,
              ),
            ),
            const SizedBox(height: 16),

            // The two places in one card, with a line between them
            Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  _MapPlaceRow(
                    icon: Icons.pets,
                    label: AppStrings.get('mapVets'),
                    onTap: () =>
                        _openMaps(context, AppStrings.get('mapVetsQuery')),
                  ),
                  Divider(height: 1, color: AppColors.cardBorder),
                  _MapPlaceRow(
                    icon: Icons.shopping_bag_outlined,
                    label: AppStrings.get('mapPetShops'),
                    onTap: () =>
                        _openMaps(context, AppStrings.get('mapPetShopsQuery')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            Center(
              child: Text(
                AppStrings.get('mapOpensInGoogleMaps'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondaryText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One tappable row: icon, name and an "opens outside the app" icon
class _MapPlaceRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MapPlaceRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      // The whole row is tappable, not only the text and icons
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 26),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.darkGreen,
                ),
              ),
            ),
            Icon(Icons.open_in_new, color: AppColors.secondaryText, size: 20),
          ],
        ),
      ),
    );
  }
}