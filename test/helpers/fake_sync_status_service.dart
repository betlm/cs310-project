import 'dart:async';

import 'package:cs310_project/services/sync_status_service.dart';

/// In-memory stand-in for SyncStatusService.
/// Tests decide what "Firestore" says with [emit].
class FakeSyncStatusService implements SyncStatusService {
  final Map<String, StreamController<SyncInfo>> _controllers = {};

  /// Uids that watch was called with, in order.
  final List<String> watchedUids = [];

  StreamController<SyncInfo> _controller(String uid) {
    return _controllers.putIfAbsent(
      uid,
      () => StreamController<SyncInfo>.broadcast(),
    );
  }

  /// Simulates a snapshot: from the saved copy (offline) or from the server.
  void emit(
    String uid, {
    required bool isFromCache,
    bool hasPendingWrites = false,
  }) {
    _controller(uid).add(
      SyncInfo(isFromCache: isFromCache, hasPendingWrites: hasPendingWrites),
    );
  }

  @override
  Stream<SyncInfo> watch(String uid) {
    watchedUids.add(uid);
    return _controller(uid).stream;
  }
}