import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/weight_entry.dart';
import '../services/weight_service.dart';
import '../utils/offline_write.dart';

/// Shared weight state: all weight entries of the signed in user
///
/// Gets the uid from AuthProvider (see main.dart) and listens to
/// users/{uid}/weights through WeightService
class WeightProvider extends ChangeNotifier {
  WeightProvider({
    WeightService? service,
    this.writeTimeout = defaultWriteTimeout,
  }) : _service = service ?? WeightService();

  final WeightService _service;

  /// How long a write waits before it is reported as saved offline.
  final Duration writeTimeout;
  StreamSubscription<List<WeightEntry>>? _sub;

  String? _uid;
  List<WeightEntry> _entries = [];
  bool _isLoading = false;
  String? _error; // AppStrings key, or null

  // ---------- Read ----------

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Entries of one pet, oldest first (already sorted by Firestore)
  List<WeightEntry> entriesFor(String petId) {
    return _entries.where((w) => w.petId == petId).toList();
  }

  /// The newest entry of one pet (by date), or null if there are none.
  WeightEntry? latestFor(String petId) {
    final entries = entriesFor(petId);
    return entries.isEmpty ? null : entries.last;
  }

  // ---------- User ----------

  /// Called from main.dart every time AuthProvider changes
  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;

    _sub?.cancel();
    _entries = [];
    _error = null;

    if (uid == null) {
      _isLoading = false;
      return;
    }

    _isLoading = true;
    _sub = _service.watchWeights(uid).listen(
      (entries) {
        _entries = entries;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('WeightProvider load error: $e');
        _isLoading = false;
        _error = 'weightsLoadError';
        notifyListeners();
      },
    );
  }

  // ---------- Write ----------
  // null = success, otherwise an AppStrings key for the SnackBar

  Future<String?> addWeight(WeightEntry entry) {
    return _run('weightSaveError', (uid) => _service.addWeight(uid, entry));
  }

  Future<String?> updateWeight(WeightEntry entry) {
    return _run('weightSaveError', (uid) => _service.updateWeight(uid, entry));
  }

  Future<String?> deleteWeight(WeightEntry entry) {
    return _run(
      'weightDeleteError',
      (uid) => _service.deleteWeight(uid, entry.id),
    );
  }

  /// Runs a Firestore action with the current uid and turns any error
  /// into the given AppStrings key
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
      debugPrint('WeightProvider error: $e');
      return errorKey;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}