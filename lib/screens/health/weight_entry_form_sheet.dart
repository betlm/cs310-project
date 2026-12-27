import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/weight_entry.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/date_format.dart';
import '../../widgets/form_field_decoration.dart';
import '../../widgets/primary_button.dart';
import '../../l10n/app_strings.dart';
import 'package:provider/provider.dart';
import '../../providers/weight_provider.dart';
import '../../providers/pet_provider.dart';



class WeightEntryFormSheet extends StatefulWidget {
  final String petId;
  final WeightEntry? entry;

  const WeightEntryFormSheet({super.key, required this.petId, this.entry});

  @override
  State<WeightEntryFormSheet> createState() => _WeightEntryFormSheetState();
}

class _WeightEntryFormSheetState extends State<WeightEntryFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController();

  late DateTime _selectedDate;
  /// True while the entry is being saved (Save button is disabled).
  bool _isSaving = false;

  /// Error shown inside the sheet (AppStrings key), null = no error.
  /// A SnackBar would be hidden behind the sheet.
  String? _errorKey;

  bool get _isEditing => widget.entry != null;

  @override
  void initState() {
    super.initState();

    _selectedDate = widget.entry?.date ?? DateTime.now();

    if (widget.entry != null) {
      _weightController.text = widget.entry!.weightKg.toString();
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (selected != null && mounted) {
      setState(() {
        _selectedDate = selected;
      });
    }
  }

  Future<void> _saveWeight() async {
    if (!_formKey.currentState!.validate()) return;

    final value = double.tryParse(
      _weightController.text.trim().replaceAll(',', '.'),
    );

    if (value == null || !value.isFinite || value <= 0) {
      return;
    }

    final existingEntry = widget.entry;

    final savedEntry = WeightEntry(
      // New entry: Firestore gives the id. Edit: keep the same id
      id: existingEntry?.id ?? '',
      petId: widget.petId,
      weightKg: value,
      date: _selectedDate,
    );

    final weightProvider = context.read<WeightProvider>();
    final petProvider = context.read<PetProvider>();
    // Taken before closing the sheet, so the SnackBar shows on the
    // weight screen and not behind the sheet
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _isSaving = true;
      _errorKey = null;
    });

    final error = existingEntry == null
        ? await weightProvider.addWeight(savedEntry)
        : await weightProvider.updateWeight(savedEntry);

    // 'savedOffline' is not an error: the entry is saved on this phone.
    final savedOffline = error == 'savedOffline';
    final saved = error == null || savedOffline;

    // Keep the pet's current weight equal to its newest entry.
    // (An old date may have been added, so we look for the newest one.)
    if (saved) {
      final latest = weightProvider.latestFor(widget.petId);
      await petProvider.syncWeight(widget.petId, latest?.weightKg);
    }

    if (!mounted) return;

    if (!saved) {
      // Stay open so the typed weight is not lost.
      setState(() {
        _isSaving = false;
        _errorKey = error;
      });
      return;
    }

    Navigator.pop(context, true);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.get(savedOffline ? 'savedOffline' : 'weightSaved'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardHeight),
      child: Container(
        decoration:  BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 60,
                      height: 5,
                      decoration: BoxDecoration(
                        color: AppColors.fieldBorder,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    AppStrings.get('weightTrackingLabel'),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isEditing
                              ? AppStrings.get('editWeightEntryTitle')
                              : AppStrings.get('addWeightEntryTitle'),
                          style: AppTextStyles.headingMedium.copyWith(
                            fontSize: 24,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.lightMint,
                          foregroundColor: AppColors.darkGreen,
                        ),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Weight field
                  fieldLabel(AppStrings.get('weightKg')),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _weightController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    style: AppTextStyles.bodyLarge.copyWith(
                      fontSize: 14,
                    ),
                    decoration: fieldDecoration(hint: '4.8').copyWith(
                      suffixText: 'kg',
                      suffixStyle: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return AppStrings.get('enterWeight');
                      }

                      final number = double.tryParse(
                        value.trim().replaceAll(',', '.'),
                      );

                      if (number == null || !number.isFinite || number <= 0) {
                        return AppStrings.get('validWeight');
                      }
                      if (number > 200) {
                        return AppStrings.get('petRealisticWeight');
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 22),

                  // Date field
                  fieldLabel(AppStrings.get('date')),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(
                      AppSpacing.radiusMedium,
                    ),
                    child: InputDecorator(
                      decoration: fieldDecoration(
                        icon: Icons.calendar_today_outlined,
                      ),
                      child: Text(
                        formatDate(_selectedDate),
                        style: AppTextStyles.bodyLarge.copyWith(
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  // Save error, shown above the buttons
                  if (_errorKey != null) ...[
                    Text(
                      AppStrings.get(_errorKey!),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Action buttons
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 52,
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.darkGreen,
                              backgroundColor: AppColors.white,
                              side:  BorderSide(
                                color: AppColors.fieldBorder,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusMedium,
                                ),
                              ),
                            ),
                            child: Text(
                              AppStrings.get('cancel'),
                              style: AppTextStyles.button.copyWith(
                                color: AppColors.darkGreen,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 3,
                        child: PrimaryButton(
                          text: _isEditing
                              ? AppStrings.get('saveChanges')
                              : AppStrings.get('saveWeight'),
                          onPressed: _isSaving ? null : _saveWeight,
                        ),
                      ),
                    ],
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
