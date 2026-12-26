import 'package:cloud_firestore/cloud_firestore.dart';

/// What Firestore says about the data the app is showing right now.
class SyncInfo {
  const SyncInfo({required this.isFromCache, required this.hasPendingWrites});

  /// True when the data comes from the phone's saved copy and not from the
  /// server (for example when there is no connection).
  final bool isFromCache;

  /// True when there are changes on the phone that are not on the server yet.
  final bool hasPendingWrites;
}

/// Tells the app if it is showing saved data (offline) or fresh data.
///
/// It listens to one collection of the signed-in user, including the
/// metadata changes, so it also notices when the connection comes back.
/// Path: users/{uid}/pets
class SyncStatusService {
  SyncStatusService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<SyncInfo> watch(String uid) {
    return _db
        .collection('users')
        .doc(uid)
        .collection('pets')
        .snapshots(includeMetadataChanges: true)
        .map(
          (snapshot) => SyncInfo(
            isFromCache: snapshot.metadata.isFromCache,
            hasPendingWrites: snapshot.metadata.hasPendingWrites,
          ),
        );
  }
}