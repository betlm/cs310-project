import 'package:flutter/material.dart';

import '../../models/pet.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/species_colors.dart';
import '../../widgets/confirm_dialog.dart';
import '../../l10n/app_strings.dart';
import '../../utils/pet_format.dart';
import '../../utils/sample_localization.dart';
import 'package:provider/provider.dart';
import '../../providers/pet_provider.dart';

/// pet's profile in sheet from the bottom
/// avatar, name, species and breed, age, weight, microchip, tag,
/// and Edit / Delete buttons
///
/// the pet may have been edited or deleted:
///   await showPetDetails(context, pet);
///   if (!mounted) return;
///   setState(() {});
Future<void> showPetDetails(BuildContext context, Pet pet) async {
  // Which button was pressed: 'edit', 'delete' or null (sheet closed)
  String? action;

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.white,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return _PetDetailsContent(
        pet: pet,
        onEdit: () {
          action = 'edit';
          Navigator.pop(sheetContext);
        },
        onDelete: () {
          action = 'delete';
          Navigator.pop(sheetContext);
        },
      );
    },
  );

  // The sheet is closed now; do what the button asked for
  if (!context.mounted) return;

  if (action == 'edit') {
    await Navigator.pushNamed(context, AppRoutes.petForm, arguments: pet);
  } else if (action == 'delete') {
    await confirmAndDeletePet(context, pet);
  }
}

/// Asks for confirmation, then deletes the pet with all its records
/// (PetService removes the linked records in one batch)
/// The last pet cannot be deleted, because Home always needs one
Future<void> confirmAndDeletePet(BuildContext context, Pet pet) async {
  final petProvider = context.read<PetProvider>();

  if (petProvider.pets.length == 1) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(AppStrings.get('needOnePet'))));
    return;
  }
  final ok = await showConfirmDialog(
    context: context,
    title: AppStrings.get('deletePetNameTitle').replaceAll('{name}', pet.name),
    message: AppStrings.get('deletePetNameRecords')
        .replaceAll('{name}', pet.name),
    confirmText: AppStrings.get('delete'),
  );

  if (!ok || !context.mounted) return;

  // null = deleted, otherwise an AppStrings error key
  final error = await petProvider.deletePet(pet);
  if (!context.mounted) return;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        error == null
            ? AppStrings.get('petNameDeleted').replaceAll('{name}', pet.name)
            : AppStrings.get(error),
      ),
    ),
  );
}

/// class
class _PetDetailsContent extends StatelessWidget {
  final Pet pet;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _PetDetailsContent({
    required this.pet,
    required this.onEdit,
    required this.onDelete,
  });

  /// "Cat · Tabby cat", or just "Cat" if there is no breed
  static String _speciesAndBreed(Pet pet) {
    final species = localizedSpeciesLabel(pet.species);
    final breed = pet.breed?.trim() ?? '';

    if (breed.isEmpty) {
      return species;
    }

    final localizedBreed = SampleLocalization.text(
      id: pet.id,
      field: 'breed',
      value: breed,
    );

    return '$species · $localizedBreed';
  }

  /// "3 years", "1 year" or "Not set"
  static String _ageText(Pet pet) {
    final age = pet.ageInYears;

    if (age == null) return AppStrings.get('notSet');
    if (age == 1) return AppStrings.get('oneYear');

    return '$age ${AppStrings.get('years')}';
  }

  /// Shows "Not set" for empty optional values
  static String _orNotSet(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return AppStrings.get('notSet');

    return text;
  }

  @override
  Widget build(BuildContext context) {
    String weightText = AppStrings.get('notSet');
    if (pet.weightKg != null) {
      weightText = '${pet.weightKg} kg';
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar, name and species / breed
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.lightMint,
                  ),
                  child: CircleAvatar(
                    radius: 32,
                    backgroundColor: speciesColor(pet.species),
                    backgroundImage: pet.avatarImage,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pet.name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkGreen,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _speciesAndBreed(pet),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // 2 x 2 info boxes
            Row(
              children: [
                Expanded(
                  child: _InfoBox(
                    label: AppStrings.get('petDetailsAge'),
                    value: _ageText(pet),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _InfoBox(
                    label: AppStrings.get('petDetailsWeight'),
                    value: weightText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _InfoBox(
                    label: AppStrings.get('petDetailsMicrochip'),
                    value: _orNotSet(pet.microchipNumber),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _InfoBox(
                    label: AppStrings.get('petDetailsTag'),
                    value: _orNotSet(pet.tagInfo),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Edit and Delete buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(AppStrings.get('edit')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.darkGreen,
                      minimumSize: const Size(0, 46),
                      side: BorderSide(color: AppColors.mintBorder, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: Text(AppStrings.get('delete')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      minimumSize: const Size(0, 46),
                      side: BorderSide(
                        color: AppColors.dangerLight,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Small grey box with a label ("Age") and a value ("3 years").
class _InfoBox extends StatelessWidget {
  final String label;
  final String value;

  const _InfoBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.secondaryText,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.darkGreen,
            ),
          ),
        ],
      ),
    );
  }
}
