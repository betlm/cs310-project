import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:provider/provider.dart';
import '../../providers/pet_provider.dart';
import '../../providers/health_provider.dart';
import '../../services/ocr_service.dart';
import '../../models/health_record.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/attachment_image.dart';
import '../../utils/date_format.dart';
import '../../widgets/app_form_field.dart';
import '../../widgets/form_field_decoration.dart';
import '../../widgets/primary_button.dart';
import '../../l10n/app_strings.dart';
import '../../utils/sample_localization.dart';
import '../../theme/health_record_colors.dart';

class HealthRecordFormScreen extends StatefulWidget {
  final HealthRecord? record;

  const HealthRecordFormScreen({super.key, this.record});

  @override
  State<HealthRecordFormScreen> createState() => _HealthRecordFormScreenState();
}

class _HealthRecordFormScreenState extends State<HealthRecordFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  final _imagePicker = ImagePicker();

  /// True while the record is being saved (disables the Save button)
  bool _isSaving = false;

  static const int _maxImageBytes = 10 * 1024 * 1024;
  // Photos are saved inside the Firestore document (limit about 1 MiB).
  static const int _maxStoredBytes = 700 * 1024;

  HealthRecordType _selectedType = HealthRecordType.vaccination;
  DateTime _selectedDate = DateTime.now();
  bool _isTypeMenuOpen = false;
  bool _isPickingPhoto = false;
  XFile? _selectedPhoto;
  // What gets saved: "data:image/...;base64,..." (or an old file path).
  String? _attachment;

  /// Reads the text of the chosen photo (on the phone, no internet needed)
  final _ocr = OcrService();
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();

    final record = widget.record;

    if (record != null) {
      _selectedType = record.type;
      _selectedDate = record.date;

      _titleController.text = SampleLocalization.text(
        id: record.id,
        field: 'title',
        value: record.title,
      );

      _notesController.text = record.notes == null
          ? ''
          : SampleLocalization.text(
              id: record.id,
              field: 'notes',
              value: record.notes!,
            );

      // Show the saved attachment in the photo box
      if (record.attachmentUrl != null) {
        _attachment = record.attachmentUrl;
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _typeLabel(HealthRecordType type) {
    return switch (type) {
      HealthRecordType.vaccination => AppStrings.get('vaccination'),
      HealthRecordType.vetVisit => AppStrings.get('vetVisit'),
      HealthRecordType.checkUp => AppStrings.get('checkUp'),
      HealthRecordType.medication => AppStrings.get('medication'),
      HealthRecordType.parasiteTreatment => AppStrings.get('parasiteTreatment'),
      HealthRecordType.feedingNote => AppStrings.get('feedingNote'),
      HealthRecordType.other => AppStrings.get('other'),
    };
  }



  Widget _recordTypeField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        fieldLabel(AppStrings.get('recordType')),
        const SizedBox(height: AppSpacing.sm),
        InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
          onTap: () {
            setState(() {
              _isTypeMenuOpen = !_isTypeMenuOpen;
            });
          },
          child: Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
              border: Border.all(color: AppColors.primary, width: 1.2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _typeLabel(_selectedType),
                    style: AppTextStyles.bodyLarge.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                Icon(
                  _isTypeMenuOpen
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: AppColors.darkGreen,
                ),
              ],
            ),
          ),
        ),
        if (_isTypeMenuOpen) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
              border: Border.all(color: AppColors.fieldBorder),
              boxShadow: [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: HealthRecordType.values.map((type) {
                final isSelected = _selectedType == type;

                return InkWell(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
                  onTap: () {
                    setState(() {
                      _selectedType = type;
                      _isTypeMenuOpen = false;
                    });
                  },
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.lightMint : AppColors.white,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusSmall,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            color: healthRecordColor(type),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            _typeLabel(type),
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.darkGreen,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (isSelected)
                          Icon(
                            Icons.check,
                            size: 19,
                            color: AppColors.darkGreen,
                          ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (!mounted || pickedDate == null) return;

    setState(() {
      _selectedDate = pickedDate;
    });
  }

  Widget _dateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        fieldLabel(AppStrings.get('date')),
        const SizedBox(height: AppSpacing.sm),
        InkWell(
          onTap: _pickDate,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
          child: InputDecorator(
            decoration: fieldDecoration(icon: Icons.calendar_today_outlined),
            child: Text(
              formatDate(_selectedDate),
              style: AppTextStyles.bodyLarge.copyWith(fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickPhoto() async {
    if (_isPickingPhoto) return;

    setState(() {
      _isPickingPhoto = true;
    });

    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 70,
      );

      if (photo == null) return;

      final extension = photo.name.split('.').last.toLowerCase();

      if (!['jpg', 'jpeg', 'png'].contains(extension)) {
        _showMessage(AppStrings.get('invalidImageFormat'));
        return;
      }

      final imageSize = await photo.length();

      if (imageSize > _maxImageBytes) {
        _showMessage(AppStrings.get('imageTooLarge'));
        return;
      }

      final bytes = await photo.readAsBytes();

      if (bytes.length > _maxStoredBytes) {
        _showMessage(AppStrings.get('photoSelectionFailed'));
        return;
      }

      if (!mounted) return;

      setState(() {
        _selectedPhoto = photo;
        _attachment = attachmentDataUrl(bytes, photo.name);
      });
    } catch (_) {
      _showMessage(AppStrings.get('photoSelectionFailed'));
    } finally {
      if (mounted) {
        setState(() {
          _isPickingPhoto = false;
        });
      }
    }
  }
  
  /// Reads the chosen photo and fills the form with what it finds.
  /// The user can still change everything before saving.
  Future<void> _scanPhoto() async {
    final photo = _selectedPhoto;
    if (photo == null || _isScanning) return;

    setState(() => _isScanning = true);

    try {
      final result = await _ocr.scan(photo.path);
      if (!mounted) return;

      if (result.isEmpty) {
        _showMessage(AppStrings.get('ocrNothingFound'));
        return;
      }

      setState(() {
        if (result.type != null) {
          // Title follows the app language (e.g. "Vaccination" / "Aşı")
          _selectedType = result.type!;
          _titleController.text = _typeLabel(result.type!);
        } else if (result.title != null) {
          _titleController.text = result.title!;
        }
        if (result.date != null) _selectedDate = result.date!;

        // When the type is known the title no longer comes from the photo,
        // so the whole text from the photo goes into the notes.
        final text = result.type != null
            ? result.rawText.trim()
            : (result.notes ?? '');
        if (text.isNotEmpty) {
          _notesController.text =
              text.length > 400 ? text.substring(0, 400) : text;
        }
      });
      _showMessage(AppStrings.get('ocrFilled'));
    } catch (_) {
      _showMessage(AppStrings.get('ocrFailed'));
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Widget _photoField() {
    return CustomPaint(
      painter: _DashedBorderPainter(
        color: AppColors.dashedBorder,
        radius: AppSpacing.radiusMedium,
      ),
      child: Material(
        color: AppColors.lightMint.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
        child: InkWell(
          // No photo yet: open the gallery. Photo selected: show it big.
          onTap: _isPickingPhoto
              ? null
              : _attachment == null
                  ? _pickPhoto
                  : _showPhoto,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.lg,
            ),
            child: _attachment == null
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.image_outlined,
                        size: 28,
                        color: AppColors.darkGreen,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isPickingPhoto
                                ? AppStrings.get('openingGallery')
                                : AppStrings.get('addAPhoto'),
                            style: AppTextStyles.bodyLarge.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            AppStrings.get('photoLimits'),
                            style: AppTextStyles.caption.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusSmall,
                        ),
                        child: Image(
                          image: attachmentImage(_attachment!),
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          const Icon(
                            Icons.check_circle_outline,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              _selectedPhoto?.name ?? AppStrings.get('photo'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodyMedium,
                            ),
                          ),
                          IconButton(
                            tooltip: AppStrings.get('removePhoto'),
                            onPressed: () {
                              setState(() {
                                _selectedPhoto = null;
                                _attachment = null;
                              });
                            },
                            icon: const Icon(
                              Icons.close,
                              color: AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

    /// Shows the selected photo full size in a dialog, without cropping.
  void _showPhoto() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppColors.background,
          insetPadding: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Flexible lets a tall image shrink to fit the screen.
                Flexible(
                  child: Image(
                    image: attachmentImage(_attachment!),
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: Text(AppStrings.get('close')),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }


  Future<void> _saveRecord() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    final enteredTitle = _titleController.text.trim();
    final enteredNotes = _notesController.text.trim();
    final existingRecord = widget.record;

    final originalDisplayedTitle = existingRecord == null
        ? null
        : SampleLocalization.text(
            id: existingRecord.id,
            field: 'title',
            value: existingRecord.title,
          );

    final originalDisplayedNotes =
        existingRecord == null || existingRecord.notes == null
        ? null
        : SampleLocalization.text(
            id: existingRecord.id,
            field: 'notes',
            value: existingRecord.notes!,
          );

    final titleToSave =
        existingRecord != null && enteredTitle == originalDisplayedTitle
        ? existingRecord.title
        : enteredTitle;

    final notesToSave =
        existingRecord != null && enteredNotes == originalDisplayedNotes
        ? existingRecord.notes
        : enteredNotes.isEmpty
        ? null
        : enteredNotes;

    final pet = context.read<PetProvider>().activePet;
    if (existingRecord == null && pet == null) {
      _showMessage(AppStrings.get('addPetFirst'));
      return;
    }

    final updatedRecord = HealthRecord(
      // New record: Firestore gives the id. Edit: keep the same id
      id: existingRecord?.id ?? '',
      petId: existingRecord?.petId ?? pet!.id,
      type: _selectedType,
      title: titleToSave,
      date: _selectedDate,
      notes: notesToSave,
      attachmentUrl: _attachment,
    );

    final healthProvider = context.read<HealthProvider>();
    setState(() => _isSaving = true);

    final errorKey = existingRecord == null
        ? await healthProvider.addRecord(updatedRecord)
        : await healthProvider.updateRecord(updatedRecord);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (errorKey != null) {
      // Stay on the form so the user does not lose what they typed
      _showMessage(AppStrings.get(errorKey));
      return;
    }

    // Close the form first, then show the message on the Health screen
    // (same order as the weight sheet), so it is never hidden.
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context, true);
    messenger.showSnackBar(
      SnackBar(content: Text(AppStrings.get('healthSaved'))),
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        centerTitle: true,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.darkGreen),
        title: Text(
          AppStrings.get('createEditRecord'),
          style: AppTextStyles.headingSmall.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            _recordTypeField(),
            const SizedBox(height: AppSpacing.lg),
            AppFormField(
              label: AppStrings.get('title'),
              hintText: AppStrings.get('titleHint'),
              controller: _titleController,
              labelAbove: true,
              isRequired: true,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return AppStrings.get('enterTitle');
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _dateField(),
            const SizedBox(height: AppSpacing.lg),
            AppFormField(
              label: AppStrings.get('notesOptional'),
              hintText: AppStrings.get('notesHint'),
              controller: _notesController,
              labelAbove: true,
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.md),
            _photoField(),
            if (_selectedPhoto != null) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: _isScanning ? null : _scanPhoto,
                icon: _isScanning
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.document_scanner_outlined),
                label: Text(
                  AppStrings.get(
                    _isScanning ? 'ocrScanning' : 'ocrFillFromPhoto',
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.darkGreen,
                  side: BorderSide(color: AppColors.fieldBorder, width: 1.5),
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppSpacing.radiusMedium,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: AppColors.white,
          border: Border(top: BorderSide(color: AppColors.navBorder)),
        ),
        child: SafeArea(
          top: false,
          child: PrimaryButton(
            text: widget.record == null
                ? AppStrings.get('createRecord')
                : AppStrings.get('saveChanges'),
            onPressed: _isSaving ? null : _saveRecord,
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height),
          Radius.circular(radius),
        ),
      );

    for (final metric in path.computeMetrics()) {
      double distance = 0;

      while (distance < metric.length) {
        final end = (distance + 6).clamp(0.0, metric.length);

        canvas.drawPath(metric.extractPath(distance, end), paint);

        distance += 11;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
