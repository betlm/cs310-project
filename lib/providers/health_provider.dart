import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/health_record.dart';
import '../services/health_service.dart';
import '../utils/offline_write.dart';

/// Shared health state: all health records of the signed-in user.
///
/// Gets the uid from AuthProvider (see main.dart) and listens to
/// users/{uid}/healthRecords through HealthService. Screens read this
/// provider; they never talk to Firestore directly.
class HealthProvider extends ChangeNotifier {
  HealthProvider({
    HealthService? service,
    this.writeTimeout = defaultWriteTimeout,
  }) : _service = service ?? HealthService();

  final HealthService _service;

  /// How long a write waits before it is reported as saved offline.
  final Duration writeTimeout;
  StreamSubscription<List<HealthRecord>>? _sub;

  String? _uid;
  List<HealthRecord> _records = [];
  bool _isLoading = false;
  String? _error; // AppStrings key, or null

  // ---------- Read ----------

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Records of one pet, newest first.
  /// Sorted here in Dart, so Firestore needs no index.
  List<HealthRecord> recordsFor(String petId) {
    final records = _records.where((r) => r.petId == petId).toList();
    records.sort((a, b) => b.date.compareTo(a.date));
    return records;
  }

  /// Number of records of one pet (shown on Home).
  int countFor(String petId) {
    return _records.where((r) => r.petId == petId).length;
  }

  // ---------- User ----------

  /// Called from main.dart every time AuthProvider changes.
  /// Starts listening to the new user's records, or clears them on sign out.
  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;

    _sub?.cancel();
    _records = [];
    _error = null;

    if (uid == null) {
      _isLoading = false;
      return;
    }

    _isLoading = true;
    _sub = _service
        .watchRecords(uid)
        .listen(
          (records) {
            _records = records;
            _isLoading = false;
            _error = null;
            notifyListeners();
          },
          onError: (Object e) {
            debugPrint('HealthProvider load error: $e');
            _isLoading = false;
            _error = 'healthLoadError';
            notifyListeners();
          },
        );
  }

  // ---------- Write ----------
  // Each method returns null on success, or an AppStrings key on failure
  // so the screen can show the right SnackBar.

  Future<String?> addRecord(HealthRecord record) {
    return _run('healthSaveError', (uid) => _service.addRecord(uid, record));
  }

  Future<String?> updateRecord(HealthRecord record) {
    return _run('healthSaveError', (uid) => _service.updateRecord(uid, record));
  }

  Future<String?> deleteRecord(HealthRecord record) {
    return _run(
      'healthDeleteError',
      (uid) => _service.deleteRecord(uid, record.id),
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
      debugPrint('HealthProvider error: $e');
      return errorKey;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}