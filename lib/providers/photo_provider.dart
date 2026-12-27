import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/pet_photo.dart';
import '../services/photo_service.dart';
import '../utils/offline_write.dart';

/// Shared photo state: all pet photos of the signed-in user.
///
/// Gets the uid from AuthProvider (see main.dart) and listens to
/// users/{uid}/photos through PhotoService. Screens read this provider;
/// they never talk to Firestore directly.
class PhotoProvider extends ChangeNotifier {
  PhotoProvider({
    PhotoService? service,
    this.writeTimeout = defaultWriteTimeout,
  }) : _service = service ?? PhotoService();

  final PhotoService _service;

  /// How long a write waits before it is reported as saved offline.
  final Duration writeTimeout;
  StreamSubscription<List<PetPhoto>>? _sub;

  String? _uid;
  List<PetPhoto> _photos = [];
  bool _isLoading = false;
  String? _error; // AppStrings key, or null

  // ---------- Read ----------

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Photos of one pet, oldest first.
  /// Sorted here in Dart, so Firestore needs no index.
  List<PetPhoto> photosFor(String petId) {
    final photos = _photos.where((p) => p.petId == petId).toList();
    photos.sort((a, b) => a.addedAt.compareTo(b.addedAt));
    return photos;
  }

  /// Number of photos of one pet (shown on Home).
  int countFor(String petId) {
    return _photos.where((p) => p.petId == petId).length;
  }

  // ---------- User ----------

  /// Called from main.dart every time AuthProvider changes.
  /// Starts listening to the new user's photos, or clears them on sign out.
  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;

    _sub?.cancel();
    _photos = [];
    _error = null;

    if (uid == null) {
      _isLoading = false;
      return;
    }

    _isLoading = true;
    _sub = _service
        .watchPhotos(uid)
        .listen(
          (photos) {
            _photos = photos;
            _isLoading = false;
            _error = null;
            notifyListeners();
          },
          onError: (Object e) {
            debugPrint('PhotoProvider load error: $e');
            _isLoading = false;
            _error = 'photosLoadError';
            notifyListeners();
          },
        );
  }

  // ---------- Write ----------
  // Each method returns null on success, or an AppStrings key on failure
  // so the screen can show the right SnackBar.

  Future<String?> addPhoto(PetPhoto photo) {
    return _run('couldNotAddPhoto', (uid) => _service.addPhoto(uid, photo));
  }

  Future<String?> deletePhoto(PetPhoto photo) {
    return _run(
      'photoDeleteError',
      (uid) => _service.deletePhoto(uid, photo.id),
    );
  }

  Future<String?> deletePhotos(List<String> photoIds) {
    return _run(
      'photoDeleteError',
      (uid) => _service.deletePhotos(uid, photoIds),
    );
  }

  /// Runs a Firestore action with the current uid and turns any error
  /// into the given AppStrings key.
  Future<String?> _run(
    String errorKey,
    Future<void> Function(String uid) action,
  ) async {
    final uid = _uid;
    if (uid == null) return errorKey;
    try {
      final result = await writeWithOfflineFallback(
        () => action(uid),
        timeout: writeTimeout,
      );
      return result == WriteResult.savedOffline ? 'savedOffline' : null;
    } catch (e) {
      debugPrint('PhotoProvider error: $e');
      return errorKey;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}