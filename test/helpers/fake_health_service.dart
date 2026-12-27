import 'dart:async';

import 'package:cs310_project/models/health_record.dart';
import 'package:cs310_project/services/health_service.dart';

/// In-memory stand-in for HealthService.
/// `implements` does not run the real constructor, so Firebase never starts.
class FakeHealthService implements HealthService {
  final Map<String, List<HealthRecord>> _store = {};
  final Map<String, StreamController<List<HealthRecord>>> _controllers = {};
  int _nextId = 1;

  /// When true, add / update / delete throw (simulates a failed write).
  bool failWrites = false;

  /// When true, add / update / delete never finish (simulates being offline:
  /// Firestore keeps the change on the phone and does not answer).
  bool hangWrites = false;

  StreamController<List<HealthRecord>> _controller(String uid) {
    return _controllers.putIfAbsent(
      uid,
      () => StreamController<List<HealthRecord>>.broadcast(),
    );
  }

  /// Puts records into a user's "database" and notifies listeners.
  void seed(String uid, List<HealthRecord> records) {
    _store[uid] = List.of(records);
    _controller(uid).add(List.of(_store[uid]!));
  }

  /// Makes the stream of a user emit an error (simulates a read failure).
  void emitError(String uid) {
    _controller(uid).addError(Exception('fake load error'));
  }

  @override
  Stream<List<HealthRecord>> watchRecords(String uid) async* {
    yield List.of(_store[uid] ?? const <HealthRecord>[]);
    yield* _controller(uid).stream;
  }

  @override
  Future<String> addRecord(String uid, HealthRecord record) async {
    if (failWrites) throw Exception('fake write error');
    if (hangWrites) await Completer<void>().future;
    final id = 'fake-${_nextId++}';
    final saved = HealthRecord(
      id: id,
      petId: record.petId,
      type: record.type,
      title: record.title,
      date: record.date,
      notes: record.notes,
      attachmentUrl: record.attachmentUrl,
    );
    seed(uid, [...?_store[uid], saved]);
    return id;
  }

  @override
  Future<void> updateRecord(String uid, HealthRecord record) async {
    if (failWrites) throw Exception('fake write error');
    if (hangWrites) await Completer<void>().future;
    seed(uid, [
      for (final r in _store[uid] ?? const <HealthRecord>[])
        if (r.id == record.id) record else r,
    ]);
  }

  @override
  Future<void> deleteRecord(String uid, String recordId) async {
    if (failWrites) throw Exception('fake write error');
    if (hangWrites) await Completer<void>().future;
    seed(uid, [
      for (final r in _store[uid] ?? const <HealthRecord>[])
        if (r.id != recordId) r,
    ]);
  }
}