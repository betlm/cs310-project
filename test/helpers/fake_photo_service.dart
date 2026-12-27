import 'dart:async';

import 'package:cs310_project/models/pet_photo.dart';
import 'package:cs310_project/services/photo_service.dart';

/// In-memory stand-in for PhotoService.
/// `implements` does not run the real constructor, so Firebase never starts.
class FakePhotoService implements PhotoService {
  final Map<String, List<PetPhoto>> _store = {};
  final Map<String, StreamController<List<PetPhoto>>> _controllers = {};
  int _nextId = 1;

  /// When true, add / delete throw (simulates a failed write).
  bool failWrites = false;

  /// When true, add / delete never finish (simulates being offline:
  /// Firestore keeps the change on the phone and does not answer).
  bool hangWrites = false;

  StreamController<List<PetPhoto>> _controller(String uid) {
    return _controllers.putIfAbsent(
      uid,
      () => StreamController<List<PetPhoto>>.broadcast(),
    );
  }

  /// Puts photos into a user's "database" and notifies listeners.
  void seed(String uid, List<PetPhoto> photos) {
    _store[uid] = List.of(photos);
    _controller(uid).add(List.of(_store[uid]!));
  }

  /// Makes the stream of a user emit an error (simulates a read failure).
  void emitError(String uid) {
    _controller(uid).addError(Exception('fake load error'));
  }

  @override
  Stream<List<PetPhoto>> watchPhotos(String uid) async* {
    yield List.of(_store[uid] ?? const <PetPhoto>[]);
    yield* _controller(uid).stream;
  }

  @override
  Future<String> addPhoto(String uid, PetPhoto photo) async {
    if (failWrites) throw Exception('fake write error');
    if (hangWrites) await Completer<void>().future;
    final id = 'fake-${_nextId++}';
    final saved = PetPhoto(
      id: id,
      petId: photo.petId,
      imageUrl: photo.imageUrl,
      addedAt: photo.addedAt,
    );
    seed(uid, [...?_store[uid], saved]);
    return id;
  }

  @override
  Future<void> deletePhoto(String uid, String photoId) async {
    if (failWrites) throw Exception('fake write error');
    if (hangWrites) await Completer<void>().future;
    seed(uid, [
      for (final p in _store[uid] ?? const <PetPhoto>[])
        if (p.id != photoId) p,
    ]);
  }

  @override
  Future<void> deletePhotos(String uid, List<String> photoIds) async {
    if (failWrites) throw Exception('fake write error');
    if (hangWrites) await Completer<void>().future;
    seed(uid, [
      for (final p in _store[uid] ?? const <PetPhoto>[])
        if (!photoIds.contains(p.id)) p,
    ]);
  }
}