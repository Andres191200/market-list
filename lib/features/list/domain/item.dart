/// One thing to buy on a List: a free-text name and an optional free-text
/// quantity, unchecked or checked.
class Item {
  const Item({
    required this.id,
    required this.name,
    this.quantity,
    this.checked = false,
    required this.uncheckedAt,
    this.checkedAt,
    required this.createdBy,
  });

  /// The Item's document ID, generated on the device that added it.
  final String id;

  /// What to buy, e.g. "Leche". Trimmed and never empty.
  final String name;

  /// How much of it, e.g. "2 litros", or `null` when the amount doesn't
  /// matter. Trimmed and never empty.
  final String? quantity;

  /// Whether the Item is a Checked Item.
  final bool checked;

  /// When the Item was added or last unchecked; orders the unchecked section.
  final DateTime uncheckedAt;

  /// When the Item was last checked, or `null` if it never was; orders the
  /// checked section.
  final DateTime? checkedAt;

  /// The uid of the user who added the Item.
  final String createdBy;

  @override
  bool operator ==(Object other) =>
      other is Item &&
      other.id == id &&
      other.name == name &&
      other.quantity == quantity &&
      other.checked == checked &&
      other.uncheckedAt == uncheckedAt &&
      other.checkedAt == checkedAt &&
      other.createdBy == createdBy;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    quantity,
    checked,
    uncheckedAt,
    checkedAt,
    createdBy,
  );

  @override
  String toString() =>
      'Item(id: $id, name: $name, quantity: $quantity, checked: $checked, '
      'uncheckedAt: $uncheckedAt, checkedAt: $checkedAt, '
      'createdBy: $createdBy)';
}
