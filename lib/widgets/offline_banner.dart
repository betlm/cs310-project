import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/sync_status_provider.dart';
import '../theme/app_colors.dart';

/// A thin bar that says the data on screen is the copy saved on the phone.
/// It takes no space at all while the app is online.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final isOffline = context.select<SyncStatusProvider, bool>(
      (sync) => sync.isOffline,
    );
    if (!isOffline) return const SizedBox.shrink();

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: AppColors.peach,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            const Icon(Icons.cloud_off_outlined, size: 18, color: AppColors.ink),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                AppStrings.get('offlineBanner'),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
/// Puts the offline banner under every screen of the app.
/// It is used once, in MaterialApp.builder.
class OfflineScope extends StatelessWidget {
  const OfflineScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final offline = context.select<SyncStatusProvider, bool>(
      (s) => s.isOffline,
    );
    final media = MediaQuery.of(context);

    return Column(
      children: [
        Expanded(
          // While the banner is visible, it sits at the very bottom, so the
          // screens above it must not add the system bar space a second time.
          child: MediaQuery(
            data: offline
                ? media.copyWith(
                    padding: media.padding.copyWith(bottom: 0),
                    viewPadding: media.viewPadding.copyWith(bottom: 0),
                  )
                : media,
            child: child,
          ),
        ),
        if (offline)
          ColoredBox(
            color: AppColors.peach,
            child: const SafeArea(top: false, child: OfflineBanner()),
          ),
      ],
    );
  }
}