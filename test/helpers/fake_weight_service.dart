import 'dart:async';

import 'package:cs310_project/models/weight_entry.dart';
import 'package:cs310_project/services/weight_service.dart';

/// In-memory stand-in for WeightService.
/// `implements` does not run the real constructor, so Firebase never starts.
///
/// Like the real orderBy('date'), entries always come sorted by date,
/// oldest first, so WeightProvider.latestFor works as in the app.
class FakeWeightService implements WeightService {
  final Map<String, List<WeightEntry>> _store = {};
  final Map<String, StreamController<List<WeightEntry>>> _controllers = {};
  int _nextId = 1;

  /// Uids that watchWeights was called with, in order.
  final List<String> watchedUids = [];

  /// When true, every write throws (simulates a failed write).
  bool failWrites = false;

  /// When true, writes change the data at once but never finish,
  /// like Firestore while the phone is offline.
  bool hangWrites = false;

  /// Waits forever when [hangWrites] is on.
  Future<void> _finish() async {
    if (hangWrites) await Completer<void>().future;
  }

  StreamController<List<WeightEntry>> _controller(String uid) {
    return _controllers.putIfAbsent(
      uid,
      () => StreamController<List<WeightEntry>>.broadcast(),
    );
  }

  /// Puts entries into a user's "database" and notifies listeners.
  void seed(String uid, List<WeightEntry> entries) {
    final sorted = List.of(entries);
    sorted.sort((a, b) => a.date.compareTo(b.date));
    _store[uid] = sorted;
    _controller(uid).add(List.of(sorted));
  }

  /// Makes the stream of a user emit an error (simulates a read failure).
  void emitError(String uid) {
    _controller(uid).addError(Exception('fake load error'));
  }

  List<WeightEntry> _entries(String uid) =>
      _store[uid] ?? const <WeightEntry>[];

  @override
  Stream<List<WeightEntry>> watchWeights(String uid) async* {
    watchedUids.add(uid);
    yield List.of(_entries(uid));
    yield* _controller(uid).stream;
  }

  @override
  Future<void> addWeight(String uid, WeightEntry entry) async {
    if (failWrites) throw Exception('fake write error');
    final saved = WeightEntry(
      id: 'fake-weight-${_nextId++}',
      petId: entry.petId,
      weightKg: entry.weightKg,
      date: entry.date,
    );
    seed(uid, [..._entries(uid), saved]);
    await _finish();
  }

  @override
  Future<void> updateWeight(String uid, WeightEntry entry) async {
    if (failWrites) throw Exception('fake write error');
    seed(uid, [
      for (final w in _entries(uid))
        if (w.id == entry.id) entry else w,
    ]);
    await _finish();
  }

  @override
  Future<void> deleteWeight(String uid, String entryId) async {
    if (failWrites) throw Exception('fake write error');
    seed(uid, [
      for (final w in _entries(uid))
        if (w.id != entryId) w,
    ]);
    await _finish();
  }
}