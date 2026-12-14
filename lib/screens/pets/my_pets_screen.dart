import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/pet.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/empty_state.dart';
import 'pet_details_sheet.dart';
import 'widgets/rescue_home_section.dart';
import 'widgets/pet_list_card.dart';
import '../../l10n/app_strings.dart';
import 'package:provider/provider.dart';
import '../../providers/pet_provider.dart';

/// Kurtaran Ev pages opened by the Adopt and Donate buttons.
const String kurtaranEvAdoptUrl = 'https://www.kurtaranev.org/sahiplendirme';
const String kurtaranEvDonateUrl = 'https://fonzip.com/kurtaranev/genelbagis';

/// Bottom navigation tab: Pets
/// Lists all pets as cards, pet can be opened, edited, added or deleted
class MyPetsScreen extends StatefulWidget {
  const MyPetsScreen({super.key});

  @override
  State<MyPetsScreen> createState() => _MyPetsScreenState();
}

class _MyPetsScreenState extends State<MyPetsScreen> {
  /// opens another screen and refreshes this list when we come back because a pet can be added or changed there
  Future<void> _openScreen(String routeName, {Object? arguments}) async {
    await Navigator.pushNamed(context, routeName, arguments: arguments);
    if (!mounted) return;
    setState(() {});
  }

    void _selectPet(Pet pet) {
    // Shared state: Home and the other tabs see the new active pet too.
    context.read<PetProvider>().selectPet(pet);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${AppStrings.get('activeProfile')}: ${pet.name}',
        ),
        // A short info message: 2 seconds instead of the default 4.
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Asks for confirmation and deletes the pet (shared with the
  /// details sheet), then refreshes the list
  Future<void> _confirmDelete(Pet pet) async {
    await confirmAndDeletePet(context, pet);
    if (!mounted) return;
    setState(() {});
  }

    /// Opens a Kurtaran Ev page in the phone's browser.
  Future<void> _openLink(String url) async {
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (e) {
      opened = false;
    }

    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.get('kurtaranEvError')),
        ),
      );
    }
  }

    @override
  Widget build(BuildContext context) {
    final petProvider = context.watch<PetProvider>();
    final pets = petProvider.pets;
    final activePetId = petProvider.activePet?.id;

    Widget body;

    if (petProvider.isLoading) {
      // Loading state: waiting for the first answer from Firestore.
      body = Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    } else if (petProvider.error != null) {
      // Error state: e.g. no internet or no permission.
      body = EmptyState(
        icon: Icons.cloud_off,
        title: AppStrings.get('petsLoadErrorTitle'),
        message: AppStrings.get(petProvider.error!),
      );
    } else if (pets.isEmpty) {
      body = EmptyState(
        icon: Icons.pets,
        title: AppStrings.get('noPetsYet'),
        message: AppStrings.get('noPetsMessage'),
        buttonText: AppStrings.get('addPet'),
        onButtonPressed: () => _openScreen(AppRoutes.petForm),
      );
    } else {
      body = ListView.builder(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        // the text at the top and the "Add" card at the bottom.
        itemCount: pets.length + 3,
        itemBuilder: (context, index) {
          // First row - the short explanation
          if (index == 0) {
            return Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.md),
              child: Text(
                AppStrings.get('selectProfile'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondaryText,
                ),
              ),
            );
          }

          // Last row-the dashed "Add a new profile" card
          if (index == pets.length + 1) {
            return _AddPetCard(onTap: () => _openScreen(AppRoutes.petForm));
          }
          // Kurtaran Ev section
          if (index == pets.length + 2) {
            return RescueHomeSection(
              onAdopt: () => _openLink(kurtaranEvAdoptUrl),
              onDonate: () => _openLink(kurtaranEvDonateUrl),
            );
          }

          // Rows in between- one card per pet
          final pet = pets[index - 1];
          return PetListCard(
            pet: pet,
            isActive: pet.id == activePetId,
            onTap: () => _selectPet(pet),
            onEdit: () => _openScreen(AppRoutes.petForm, arguments: pet),
            onDelete: () => _confirmDelete(pet),
          );
        },
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.appBar,
        foregroundColor: AppColors.darkGreen,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        // Thin grey line under the app bar.
        shape: Border(bottom: BorderSide(color: AppColors.cardBorder)),
        title: Text(
          AppStrings.get('myPetsTitle'),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.darkGreen,
          ),
        ),
      ),
      body: body,
    );
  }
}

/// Dashed card at the bottom of the list that opens the Create pet form
class _AddPetCard extends StatelessWidget {
  final VoidCallback onTap;

  const _AddPetCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        foregroundPainter: _DashedBorderPainter(
          color: AppColors.dashedBorder,
          radius: 16,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.lightMint,
                child: Icon(Icons.add, color: AppColors.darkGreen, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.get('addNewProfile'),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkGreen,
                      ),
                    ),
                    SizedBox(height: AppSpacing.xs),
                    Text(
                      AppStrings.get('addAnotherCompanion'),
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
        ),
      ),
    );
  }
}

/// used also home page  it is func for dash lines
/// Draws a dashed, rounded border: short lines with gaps
/// along the edge of the "Add a new profile" card.
class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 1.5;
    const dashLength = 6.0;
    const gapLength = 4.0;

    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    // The rounded rectangle along the edge of the card.
    // It is moved in by half the line width so the line is not cut off.
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final path = Path();
    path.addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));

    // Walk along the outline: draw a dash, skip a gap, draw a dash...
    for (final outline in path.computeMetrics()) {
      double distance = 0;
      while (distance < outline.length) {
        final dash = outline.extractPath(distance, distance + dashLength);
        canvas.drawPath(dash, paint);
        distance = distance + dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}

/// mounted -> still on screen? bool
///snack bar -> temporal message
