import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/supply_item.dart';
import '../services/supply_service.dart';
import '../utils/offline_write.dart';

/// Shared supply state: all supply items of the signed in user
///
/// Gets the uid from AuthProvider (see main.dart) and listens to
/// users/{uid}/supplies through SupplyService
class SupplyProvider extends ChangeNotifier {
    SupplyProvider({
    SupplyService? service,
    this.writeTimeout = defaultWriteTimeout,
  }) : _service = service ?? SupplyService();

  final SupplyService _service;

  /// How long a write waits before it is reported as saved offline.
  final Duration writeTimeout;
  StreamSubscription<List<SupplyItem>>? _sub;

  String? _uid;
  List<SupplyItem> _supplies = [];
  bool _isLoading = false;
  String? _error; 

  // ---------- Read ----------

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Items of one pet
  List<SupplyItem> suppliesFor(String petId) {
    return _supplies.where((s) => s.petId == petId).toList();
  }

  /// Items of one pet not bought yet 
  int pendingCountFor(String petId) {
    return suppliesFor(petId).where((s) => !s.bought).length;
  }

  // ---------- User ----------

  /// Called from main.dart every time AuthProvider changes
  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;

    _sub?.cancel();
    _supplies = [];
    _error = null;

    if (uid == null) {
      _isLoading = false;
      return;
    }

    _isLoading = true;
    _sub = _service.watchSupplies(uid).listen(
      (supplies) {
        _supplies = supplies;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('SupplyProvider load error: $e');
        _isLoading = false;
        _error = 'suppliesLoadError';
        notifyListeners();
      },
    );
  }

  // ---------- Write ----------
  // null = success, 'savedOffline' = saved on this phone and sent later,
  // otherwise an AppStrings key for the SnackBar

  Future<String?> addSupply(SupplyItem item) {
    return _run('supplySaveError', (uid) => _service.addSupply(uid, item));
  }

  Future<String?> updateSupply(SupplyItem item) {
    return _run('supplySaveError', (uid) => _service.updateSupply(uid, item));
  }

  /// Bought - not bought
  Future<String?> toggleBought(SupplyItem item) {
    return _run(
      'supplySaveError',
      (uid) => _service.setBought(uid, item.id, !item.bought),
    );
  }

  Future<String?> deleteSupply(SupplyItem item) {
    return _run('supplyDeleteError', (uid) => _service.deleteSupply(uid, item.id));
  }

  Future<String?> clearPurchased(String petId) {
    return _run('supplyDeleteError', (uid) => _service.clearPurchased(uid, petId));
  }

  /// Runs a Firestore action with the current uid and turns any error into the given AppStrings key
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
      debugPrint('SupplyProvider error: $e');
      return errorKey;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}