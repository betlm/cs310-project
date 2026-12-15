import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/app_state.dart' as app_state;
import '../models/pet.dart';
import '../services/pet_service.dart';

/// Shared pet state: the user's pet list and the active pet
///
/// Gets the uid from AuthProvider (see main.dart) and listens to
/// users/{uid}/pets through PetService, Screens read this provider;
/// they never talk to Firestore directly
class PetProvider extends ChangeNotifier {
  PetProvider({PetService? service}) : _service = service ?? PetService();

  final PetService _service;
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
    _uid = uid;

    _sub?.cancel();
    _pets = [];
    _activePetId = null;
    _error = null;

    if (uid == null) {
      _isLoading = false;
      return;
    }

    _isLoading = true;
    _sub = _service.watchPets(uid).listen(
      (pets) {
        _pets = pets;
        _isLoading = false;
        _error = null;
        _syncGlobalActivePet();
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

  // ---------- Write ----------
  // Each method returns null on success, or an AppStrings key on failure
  // so the screen can show the right SnackBar

  /// Makes [pet] the active pet everywhere in the app
  void selectPet(Pet pet) {
    _activePetId = pet.id;
    _syncGlobalActivePet();
    notifyListeners();
  }

  /// Adds a new pet and makes it the active pet
  Future<String?> addPet(Pet pet) async {
    final uid = _uid;
    if (uid == null) return 'petSaveError';
    try {
      _activePetId = await _service.addPet(uid, pet);
      _syncGlobalActivePet();
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('PetProvider add error: $e');
      return 'petSaveError';
    }
  }

  Future<String?> updatePet(Pet pet) async {
    final uid = _uid;
    if (uid == null) return 'petSaveError';
    try {
      await _service.updatePet(uid, pet);
      return null;
    } catch (e) {
      debugPrint('PetProvider update error: $e');
      return 'petSaveError';
    }
  }


  /// Sets the pet's current weight to its latest weight entry
  /// Skips the write if the value is already the same
  Future<void> syncWeight(String petId, double? weightKg) async {
    final uid = _uid;
    if (uid == null) return;

    final index = _pets.indexWhere((p) => p.id == petId);
    if (index == -1 || _pets[index].weightKg == weightKg) return;

    try {
      await _service.setWeight(uid, petId, weightKg);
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
    try {
      await _service.deletePet(uid, pet.id);
      return null;
    } catch (e) {
      debugPrint('PetProvider delete error: $e');
      return 'petDeleteError';
    }
  }

  // ---------- Bridge ----------

  /// Some screens (Reminders, Health, Photos) still read the global
  /// activePet from app_state.dart. Keep it in sync until they move
  /// to PetProvider too.
  void _syncGlobalActivePet() {
    final pet = activePet;
    if (pet != null) {
      app_state.activePet = pet;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}