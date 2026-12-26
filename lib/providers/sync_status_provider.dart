import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/sync_status_service.dart';

/// Tells the screens if the app is offline (showing saved data).
///
/// Gets the uid from AuthProvider (see main.dart), like the other providers.
/// The "offline" state starts only after [offlineDelay], because every start
/// shows saved data for a moment before the server answers. Without the
/// delay the offline banner would flash on every launch.
class SyncStatusProvider extends ChangeNotifier {
  SyncStatusProvider({
    SyncStatusService? service,
    this.offlineDelay = const Duration(seconds: 2),
  }) : _service = service ?? SyncStatusService();

  final SyncStatusService _service;
  final Duration offlineDelay;

  StreamSubscription<SyncInfo>? _sub;
  Timer? _timer;
  String? _uid;

  bool _isOffline = false;
  bool _hasPendingWrites = false;
  DateTime? _lastSynced;

  /// True when the data on screen is the saved copy and the server
  /// could not be reached.
  bool get isOffline => _isOffline;

  /// True when some changes are waiting on the phone to be sent.
  bool get hasPendingWrites => _hasPendingWrites;

  /// The last time fresh data from the server arrived (since the app started).
  DateTime? get lastSynced => _lastSynced;

  /// Called from main.dart every time AuthProvider changes.
  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;

    _sub?.cancel();
    _sub = null;
    _timer?.cancel();
    _timer = null;
    _isOffline = false;
    _hasPendingWrites = false;
    _lastSynced = null;

    if (uid == null) return;

    _sub = _service
        .watch(uid)
        .listen(
          _onInfo,
          // If the status cannot be read, just do not show a banner.
          onError: (Object e) => debugPrint('SyncStatusProvider error: $e'),
        );
  }

  void _onInfo(SyncInfo info) {
    _hasPendingWrites = info.hasPendingWrites;

    if (info.isFromCache) {
      // Wait a little before saying "offline". If the server answers
      // within the delay, the timer is cancelled below.
      if (!_isOffline && _timer == null) {
        _timer = Timer(offlineDelay, () {
          _timer = null;
          _isOffline = true;
          notifyListeners();
        });
      }
    } else {
      _timer?.cancel();
      _timer = null;
      _isOffline = false;
      _lastSynced = DateTime.now();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _timer?.cancel();
    super.dispose();
  }
}