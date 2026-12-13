import 'package:flutter/material.dart';

import '../../models/pet.dart';
import '../../theme/app_spacing.dart';
import '../pets/pet_details_sheet.dart';
import 'widgets/active_pet_card.dart';
import 'widgets/home_header.dart';
import 'widgets/latest_weight_card.dart';
import 'widgets/pet_chips_row.dart';
import 'widgets/summary_grid.dart';
import 'widgets/upcoming_reminder_section.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';

import 'package:provider/provider.dart';

import '../../providers/settings_provider.dart';
import '../../providers/pet_provider.dart';
import '../../providers/reminder_provider.dart';
import '../../widgets/empty_state.dart';
import '../../l10n/app_strings.dart';
import '../../providers/weight_provider.dart';

/// Bottom navigation tab: Home.
/// Shown inside MainShell, so it has no back arrow.
///
/// Summarizes the active pet: profile, upcoming reminder,
/// health/supplies/photos/reminders counts and latest weight.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// Makes [pet] the active pet everywhere (shared PetProvider state).
  void _selectPet(Pet pet) {
    context.read<PetProvider>().selectPet(pet);
  }

  /// Opens another screen. When the user comes back, Home rebuilds,
  /// because something may have been added or deleted on that screen.
  Future<void> _openScreen(String routeName) async {
    await Navigator.pushNamed(context, routeName);
    // The screen may have been closed while we were waiting.
    if (!mounted) return;
    setState(() {});
  }

  /// Opens the pet's profile sheet. Edits and deletes go through
  /// PetProvider, so Home updates by itself
  Future<void> _openPetDetails(Pet pet) async {
    await showPetDetails(context, pet);
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild Home (header, cards) when theme or language changes.
    context.watch<SettingsProvider>();
    final petProvider = context.watch<PetProvider>();
    final pet = petProvider.activePet;

    Widget content;
    if (petProvider.isLoading) {
      // Loading state
      content = Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    } else if (petProvider.error != null) {
      // Error state
      content = EmptyState(
        icon: Icons.cloud_off,
        title: AppStrings.get('petsLoadErrorTitle'),
        message: AppStrings.get(petProvider.error!),
      );
    } else if (pet == null) {
      // Empty state: a new account has no pets yet.
      content = EmptyState(
        icon: Icons.pets,
        title: AppStrings.get('noPetsYet'),
        message: AppStrings.get('noPetsMessage'),
        buttonText: AppStrings.get('addPet'),
        onButtonPressed: () => _openScreen(AppRoutes.petForm),
      );
    } else {
      content = ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md + AppSpacing.xs, // 20
          vertical: AppSpacing.md,
        ),
        children: [
          PetChipsRow(
            selectedPet: pet,
            onPetSelected: _selectPet,
            onAddPet: () => _openScreen(AppRoutes.petForm),
          ),
          const SizedBox(height: AppSpacing.md),
          ActivePetCard(pet: pet, onTap: () => _openPetDetails(pet)),
          const SizedBox(height: AppSpacing.lg),
          UpcomingReminderSection(
            reminder: context.watch<ReminderProvider>().nextReminderFor(pet.id),
            onOpenReminders: () => _openScreen(AppRoutes.reminders),
          ),
          const SizedBox(height: AppSpacing.md),
          SummaryGrid(petId: pet.id, onOpenScreen: _openScreen),
          const SizedBox(height: AppSpacing.md),
          LatestWeightCard(
            entries: context.watch<WeightProvider>().entriesFor(pet.id),
            onTap: () => _openScreen(AppRoutes.weightTracking),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      );
    }
    return Scaffold(
      body: Column(
        children: [
          // Header band: separate from the list, dark like the bottom bar
          // in dark mode. SafeArea keeps it below the status bar.
          Container(
            color: AppColors.homeHeader,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: const HomeHeader(),
              ),
            ),
          ),
          Expanded(child: content),
        ],
      ),
    );
  }
}
