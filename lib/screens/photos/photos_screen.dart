
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:provider/provider.dart';
import '../../providers/pet_provider.dart';
import '../../providers/photo_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/empty_state.dart';
import '../../models/pet.dart';
import '../../models/pet_photo.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/active_pet_bar.dart';
import '../home/widgets/pet_chips_row.dart';
import 'photo_detail_screen.dart';
import 'photo_selection.dart';
import '../../l10n/app_strings.dart';

class PhotosScreen extends StatefulWidget {
  const PhotosScreen({super.key});

  @override
  State<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends State<PhotosScreen> {
  final ImagePicker _picker = ImagePicker();

  bool _isSelectionMode = false;

  /// True while a photo is being saved
  bool _isSaving = false;

  /// Largest photo we accept. One Firestore document can hold 1 MB, and the
  /// text version of an image is about a third bigger than the image.
  static const int _maxPhotoBytes = 650 * 1024;

  /// The selected pet (PetProvider). build() checks that there is one
  /// before any of the album screen is shown.
  Pet get activePet => context.read<PetProvider>().activePet!;

  List<PetPhoto> get _photos =>
      context.read<PhotoProvider>().photosFor(activePet.id);

  void _startSelection() {
    if (_photos.isEmpty) return;

    setState(() {
      _isSelectionMode = true;
    });
  }

  void _cancelSelection() {
    setState(() {
      _isSelectionMode = false;
    });
  }

  Future<void> _selectPet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.background,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.get('selectPet'),
                  style: AppTextStyles.headingSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.get('chooseAlbum'),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 20),
                PetChipsRow(
                  selectedPet: activePet,
                  onPetSelected: (Pet pet) {
                    context.read<PetProvider>().selectPet(pet);
                    setState(() {
                      _isSelectionMode = false;
                    });

                    Navigator.pop(sheetContext);
                  },
                  onAddPet: () {
                    Navigator.pop(sheetContext);

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          AppStrings.get('addPetFromPetsTab'),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Shows a short message at the bottom (AppStrings key).
  void _showMessage(String key) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(AppStrings.get(key))));
  }

  Future<void> _addPhoto(ImageSource source) async {
    if (_isSaving) return;

    final petId = activePet.id;
    final photoProvider = context.read<PhotoProvider>();

    try {
      // A small, compressed copy: the picture is saved inside Firestore,
      // and one Firestore document can hold at most 1 MB.
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 60,
      );

      if (image == null || !mounted) return;

      final bytes = await image.readAsBytes();
      if (bytes.length > _maxPhotoBytes) {
        _showMessage('photoTooLarge');
        return;
      }

      setState(() => _isSaving = true);

      final errorKey = await photoProvider.addPhoto(
        PetPhoto(
          id: '',
          petId: petId,
          imageUrl: 'data:image/jpeg;base64,${base64Encode(bytes)}',
          addedAt: DateTime.now(),
        ),
      );

      if (!mounted) return;
      setState(() => _isSaving = false);
      _showMessage(errorKey ?? 'photoAdded');
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showMessage('couldNotAddPhoto');
    }
  }

  Widget _imageFallback() {
    return Container(
      color: AppColors.lightMint,
      child:  Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: AppColors.secondaryText,
          size: 32,
        ),
      ),
    );
  }

  Widget _photoImage(PetPhoto photo) {
    final path = photo.imageUrl;

    // A photo saved in Firestore: decode the text back into an image.
    if (path.startsWith('data:image')) {
      return Image.memory(
        base64Decode(path.substring(path.indexOf(',') + 1)),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) {
          return _imageFallback();
        },
      );
    }

    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) {
          return _imageFallback();
        },
      );
    }

    if (path.startsWith('http://') ||
        path.startsWith('https://')) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) {
          return _imageFallback();
        },
      );
    }

    return Image.file(
      File(path),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (context, error, stackTrace) {
        return _imageFallback();
      },
    );
  }

  // Single photo deletion.
  // The confirmation is handled by PhotoDetailScreen.
  Future<void> _deletePhoto(PetPhoto photo, BuildContext dialogContext) async {
    final errorKey = await context.read<PhotoProvider>().deletePhoto(photo);

    if (dialogContext.mounted) {
      Navigator.pop(dialogContext);
    }

    _showMessage(errorKey ?? 'photoDeleted');
  }

  Future<void> _openPhoto(PetPhoto photo) async {
    final photoNumber = _photos.indexOf(photo) + 1;
    final petName = activePet.name;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return PhotoDetailScreen(
          photo: photo,
          photoNumber: photoNumber,
          petName: petName,
          onDelete: () {
            _deletePhoto(photo, dialogContext);
          },
        );
      },
    );
  }

  // Delete only selected photos from the current pet's album.
  Future<void> _deleteSelectedPhotos(Set<String> selectedIds) async {
    if (selectedIds.isEmpty) return;

    final count = selectedIds.length;

    final errorKey = await context.read<PhotoProvider>().deletePhotos(
      selectedIds.toList(),
    );
    if (!mounted) return;

    setState(() {
      _isSelectionMode = false;
    });

    // 'savedOffline' counts as success: the delete is saved on this phone.
    if (errorKey != null && errorKey != 'savedOffline') {
      _showMessage(errorKey);
      return;
    }

    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.lightMint,
        elevation: 2,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side:  BorderSide(
            color: AppColors.fieldBorder,
          ),
        ),
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
             Icon(
              Icons.check_circle_outline,
              color: AppColors.darkGreen,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                AppStrings.get('photosDeleted')
                    .replaceAll('{count}', count.toString()),
                style: TextStyle(
                  fontFamily: 'DM Sans',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.darkGreen,
                ),
              ),
            ),
          ],
        ),
      ),
    );

  }

  Widget _albumHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.get('petAlbum')
                    .replaceAll('{name}', activePet.name),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.darkGreen,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.get('photoCount')
                    .replaceAll('{count}', _photos.length.toString()),
                style: TextStyle(
                  fontFamily: 'DM Sans',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),
        ),

        if (_isSelectionMode)
          TextButton(
            onPressed: _cancelSelection,
            child:  Text(
              AppStrings.get('cancel'),
              style: TextStyle(
                fontFamily: 'DM Sans',
                fontWeight: FontWeight.w700,
                color: AppColors.darkGreen,
              ),
            ),
          )
        else
          PopupMenuButton<String>(
            icon:  Icon(
              Icons.more_horiz,
              color: AppColors.darkGreen,
            ),
            color: AppColors.background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            onSelected: (value) {
              if (value == 'select') {
                _startSelection();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                value: 'select',
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      color: AppColors.darkGreen,
                      size: 21,
                    ),
                    SizedBox(width: 12),
                    Text(
                      AppStrings.get('selectPhotos'),
                      
                      style: TextStyle(
                        fontFamily: 'DM Sans',
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _photoGrid() {
    final photos = _photos;

    if (photos.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          children: [
             Icon(
              Icons.photo_library_outlined,
              size: 56,
              color: AppColors.secondaryText,
            ),
            const SizedBox(height: 14),
            Text(
              AppStrings.get('noPhotosYet'),
              style: AppTextStyles.headingSmall,
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.get('noPhotosMessage'),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.secondaryText,
              ),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - 14) / 3;

        return Wrap(
          spacing: 7,
          runSpacing: 7,
          children: photos.map((photo) {
            return SizedBox(
              width: itemWidth,
              height: itemWidth,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Material(
                  color: AppColors.lightMint,
                  child: InkWell(
                    onTap: () => _openPhoto(photo),
                    child: _photoImage(photo),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _bottomButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 25),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkGreen,
          backgroundColor: AppColors.white,
          side:  BorderSide(
            color: AppColors.fieldBorder,
            width: 1.5,
          ),
          minimumSize: const Size(0, 62),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'DM Sans',
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final petProvider = context.watch<PetProvider>();
    final photoProvider = context.watch<PhotoProvider>();

    final stateAppBar = AppBar(
      backgroundColor: AppColors.appBar,
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      title: Text(
        AppStrings.get('photos'),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: AppColors.darkGreen,
        ),
      ),
    );

    // Loading state
    if (petProvider.isLoading || photoProvider.isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: stateAppBar,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    // Error state
    final errorKey = petProvider.error ?? photoProvider.error;
    if (errorKey != null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: stateAppBar,
        body: EmptyState(
          icon: Icons.cloud_off,
          title: AppStrings.get('photosLoadErrorTitle'),
          message: AppStrings.get(errorKey),
        ),
      );
    }

    // Empty state: no pet yet, so there is no album to show
    if (petProvider.activePet == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: stateAppBar,
        body: EmptyState(
          icon: Icons.pets,
          title: AppStrings.get('noPetsYet'),
          message: AppStrings.get('addPetFirst'),
          buttonText: AppStrings.get('addPet'),
          onButtonPressed: () =>
              Navigator.pushNamed(context, AppRoutes.petForm),
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.appBar,
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape:  Border(
          bottom: BorderSide(
            color: AppColors.cardBorder,
          ),
        ),
        title:  Text(
          AppStrings.get('photos'),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.darkGreen,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                20,
                18,
                20,
                24,
              ),
              children: [
                ActivePetBar(
                  pet: activePet,
                  onTap: _selectPet,
                ),
                const SizedBox(height: 24),
                _albumHeader(),
                const SizedBox(height: 20),

                // Show selection UI or regular photo grid.
                if (_isSelectionMode)
                  PhotoSelection(
                    key: ValueKey(activePet.id),
                    photos: _photos,
                    imageBuilder: _photoImage,
                    onDelete: _deleteSelectedPhotos,
                    onCancel: _cancelSelection,
                  )
                else
                  _photoGrid(),
              ],
            ),
          ),

          // Camera and Gallery remain available
          // outside selection mode.
          if (!_isSelectionMode)
            Container(
              padding: const EdgeInsets.fromLTRB(
                20,
                16,
                20,
                16,
              ),
              decoration:  BoxDecoration(
                color: AppColors.white,
                border: Border(
                  top: BorderSide(
                    color: AppColors.fieldBorder,
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    _bottomButton(
                      label: AppStrings.get('camera'),
                      icon: Icons.camera_alt_outlined,
                      onPressed: () {
                        _addPhoto(ImageSource.camera);
                      },
                    ),
                    const SizedBox(width: 12),
                    _bottomButton(
                      label: AppStrings.get('gallery'),
                      icon: Icons.image_outlined,
                      onPressed: () {
                        _addPhoto(ImageSource.gallery);
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
