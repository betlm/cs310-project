/// An item in a pet's shopping list
class SupplyItem {
  final String id;
  final String petId;
  final String name;
  final int quantity;
  final String? unit; // 'kg', 'pack'
  final String? note;
  final bool bought;

  const SupplyItem({
    required this.id,
    required this.petId,
    required this.name,
    required this.quantity,
    this.unit,
    this.note,
    this.bought = false,
  });

  SupplyItem copyWith({
    String? name,
    int? quantity,
    String? unit,
    String? note,
    bool? bought,
  }) {
    return SupplyItem(
      id: id,
      petId: petId,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      note: note ?? this.note,
      bought: bought ?? this.bought,
    );
  }


  // ---------- Firestore ----------
  /// The id is not stored inside the map: it is the document id
  Map<String, dynamic> toMap() {
    return {
      'petId': petId,
      'name': name,
      'quantity': quantity,
      'unit': unit,
      'note': note,
      'bought': bought,
    };
  }

  /// Builds an item from a Firestore document
  /// Missing values fall back to safe defaults
  factory SupplyItem.fromMap(String id, Map<String, dynamic> map) {
    return SupplyItem(
      id: id,
      petId: map['petId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      // Firestore numbers come back as num
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      unit: map['unit'] as String?,
      note: map['note'] as String?,
      bought: map['bought'] as bool? ?? false,
    );
  }
}