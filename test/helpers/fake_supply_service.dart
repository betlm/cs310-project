import 'dart:async';

import 'package:cs310_project/models/supply_item.dart';
import 'package:cs310_project/services/supply_service.dart';

/// In-memory stand-in for SupplyService.
/// `implements` does not run the real constructor, so Firebase never starts.
class FakeSupplyService implements SupplyService {
  final Map<String, List<SupplyItem>> _store = {};
  final Map<String, StreamController<List<SupplyItem>>> _controllers = {};
  int _nextId = 1;

  /// Uids that watchSupplies was called with, in order.
  final List<String> watchedUids = [];

  /// When true, every write throws (simulates a failed write).
  bool failWrites = false;

  StreamController<List<SupplyItem>> _controller(String uid) {
    return _controllers.putIfAbsent(
      uid,
      () => StreamController<List<SupplyItem>>.broadcast(),
    );
  }

  /// Puts items into a user's "database" and notifies listeners.
  /// Order is kept, like orderBy('createdAt').
  void seed(String uid, List<SupplyItem> items) {
    _store[uid] = List.of(items);
    _controller(uid).add(List.of(_store[uid]!));
  }

  /// Makes the stream of a user emit an error (simulates a read failure).
  void emitError(String uid) {
    _controller(uid).addError(Exception('fake load error'));
  }

  List<SupplyItem> _items(String uid) => _store[uid] ?? const <SupplyItem>[];

  @override
  Stream<List<SupplyItem>> watchSupplies(String uid) async* {
    watchedUids.add(uid);
    yield List.of(_items(uid));
    yield* _controller(uid).stream;
  }

  @override
  Future<String> addSupply(String uid, SupplyItem item) async {
    if (failWrites) throw Exception('fake write error');
    final id = 'fake-supply-${_nextId++}';
    seed(uid, [..._items(uid), _copy(item, id: id)]);
    return id;
  }

  @override
  Future<void> updateSupply(String uid, SupplyItem item) async {
    if (failWrites) throw Exception('fake write error');
    seed(uid, [
      for (final s in _items(uid))
        if (s.id == item.id) item else s,
    ]);
  }

  @override
  Future<void> setBought(String uid, String itemId, bool bought) async {
    if (failWrites) throw Exception('fake write error');
    seed(uid, [
      for (final s in _items(uid))
        if (s.id == itemId) _copy(s, bought: bought) else s,
    ]);
  }

  @override
  Future<void> deleteSupply(String uid, String itemId) async {
    if (failWrites) throw Exception('fake write error');
    seed(uid, [
      for (final s in _items(uid))
        if (s.id != itemId) s,
    ]);
  }

  /// Removes the bought items of one pet, like the real batch delete.
  @override
  Future<void> clearPurchased(String uid, String petId) async {
    if (failWrites) throw Exception('fake write error');
    seed(uid, [
      for (final s in _items(uid))
        if (!(s.petId == petId && s.bought)) s,
    ]);
  }

  static SupplyItem _copy(SupplyItem item, {String? id, bool? bought}) {
    return SupplyItem(
      id: id ?? item.id,
      petId: item.petId,
      name: item.name,
      quantity: item.quantity,
      unit: item.unit,
      note: item.note,
      bought: bought ?? item.bought,
    );
  }
}