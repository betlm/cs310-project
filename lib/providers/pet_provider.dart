import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/pet.dart';
import '../services/pet_service.dart';
import '../services/last_selection_service.dart';
import '../utils/offline_write.dart';


/// Shared pet state: the user's pet list and the active pet
///
/// Gets the uid from AuthProvider (see main.dart) and listens to
/// users/{uid}/pets through PetService, Screens read this provider;
/// they never talk to Firestore directly
class PetProvider extends ChangeNotifier {
  PetProvider({
    PetService? service,
    LastSelectionService? lastSelection,
    this.writeTimeout = defaultWriteTimeout,
  }) : _service = service ?? PetService(),
       _lastSelection = lastSelection ?? LastSelectionService();

  final PetService _service;

  /// Saves the active pet on the phone, per user
  final LastSelectionService _lastSelection;

  /// True after dispose, so a late restore does not notify
  bool _disposed = false;

  /// How long a write waits before it is reported as saved offline.
  final Duration writeTimeout;
  StreamSubscription<List<Pet>>? _sub;

  String? _uid;
  List<Pet> _pets = [];
  String? _activePetId;
  bool _isLoading = false;
  String? _error; // AppStrings key, or null

  // ---------- Read ----------

  List<Pet> get pets => List.unmodifiable(_pets);
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasPets => _pets.isNotEmpty;

  /// Id of the selected pet. Right after addPet it is the new pet's id.
  String? get activePetId => _activePetId;

  /// The selected pet. If none was chosen (or it was deleted)
  /// the first pet is used. Null only when the user has no pets
  Pet? get activePet {
    if (_pets.isEmpty) return null;
    return _pets.firstWhere(
      (p) => p.id == _activePetId,
      orElse: () => _pets.first,
    );
  }

  // ---------- User ----------

  /// Called from main.dart every time AuthProvider changes
  /// Starts listening to the new user's pets, or clears them on sign out
  void setUser(String? uid) {
    if (uid == _uid) return;
    final previousUid = _uid;
    _uid = uid;

    _sub?.cancel();
    _pets = [];
    _activePetId = null;
    _error = null;

    if (uid == null) {
      // Signed out: forget this user's active pet on the phone
      if (previousUid != null) _lastSelection.clearActivePetId(previousUid);
      _isLoading = false;
      return;
    }

    _isLoading = true;
    _restoreActivePet(uid);
    _sub = _service.watchPets(uid).listen(
      (pets) {
        _pets = pets;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('PetProvider load error: $e');
        _isLoading = false;
        _error = 'petsLoadError';
        notifyListeners();
      },
    );
  }

    /// Brings back the pet this user selected last time.
  /// If that pet no longer exists, activePet falls back to the first pet.
  Future<void> _restoreActivePet(String uid) async {
    final savedId = await _lastSelection.loadActivePetId(uid);
    // Skip if the user changed or already picked a pet in the meantime.
    if (_disposed || savedId == null || _uid != uid || _activePetId != null) {
      return;
    }
    _activePetId = savedId;
    notifyListeners();
  }

  /// Saves the active pet of the signed-in user.
  void _saveActivePet(String petId) {
    final uid = _uid;
    if (uid != null) _lastSelection.saveActivePetId(uid, petId);
  }

  // ---------- Write ----------
  // Each method returns null on success, 'savedOffline' when the change is
  // saved on this phone and will be sent later, or an AppStrings key on
  // failure, so the screen can show the right SnackBar.

  /// Makes [pet] the active pet everywhere in the app
  void selectPet(Pet pet) {
    _activePetId = pet.id;
    notifyListeners();
    _saveActivePet(pet.id);
  }

  /// Adds a new pet and makes it the active pet.
  /// The id is made on the phone, so this also works offline.
  Future<String?> addPet(Pet pet) async {
    final uid = _uid;
    if (uid == null) return 'petSaveError';
    final id = _service.newPetId(uid);
    final result = await _write(
      () => _service.addPet(uid, id, pet),
      'petSaveError',
      'add',
    );
    // Saved online or on the phone: the new pet becomes the active pet.
    if (result == null || result == 'savedOffline') {
      _activePetId = id;
      notifyListeners();
      _saveActivePet(id);
    }
    return result;
  }

  Future<String?> updatePet(Pet pet) async {
    final uid = _uid;
    if (uid == null) return 'petSaveError';
    return _write(
      () => _service.updatePet(uid, pet),
      'petSaveError',
      'update',
    );
  }


  /// Sets the pet's current weight to its latest weight entry
  /// Skips the write if the value is already the same
  Future<void> syncWeight(String petId, double? weightKg) async {
    final uid = _uid;
    if (uid == null) return;

    final index = _pets.indexWhere((p) => p.id == petId);
    if (index == -1 || _pets[index].weightKg == weightKg) return;

    try {
      await writeWithOfflineFallback(
        () => _service.setWeight(uid, petId, weightKg),
        timeout: writeTimeout,
      );
    } catch (e) {
      // The weight entry itself is saved; only the pet's summary
      // value could not be updated, so no SnackBar here.
      debugPrint('PetProvider syncWeight error: $e');
    }
  }

    /// Deletes the pet and all its linked records (see PetService)
  Future<String?> deletePet(Pet pet) async {
    final uid = _uid;
    if (uid == null) return 'petDeleteError';
    return _write(
      () => _service.deletePet(uid, pet.id),
      'petDeleteError',
      'delete',
    );
  }

  /// Runs one write. It does not wait forever when the phone is offline.
  /// Returns null when the server confirmed it, 'savedOffline' when it is
  /// saved on the phone and will be sent later, or [errorKey] on failure.
  Future<String?> _write(
    Future<Object?> Function() write,
    String errorKey,
    String name,
  ) async {
    try {
      final result = await writeWithOfflineFallback(
        write,
        timeout: writeTimeout,
      );
      return result == WriteResult.savedOffline ? 'savedOffline' : null;
    } catch (e) {
      debugPrint('PetProvider $name error: $e');
      return errorKey;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}