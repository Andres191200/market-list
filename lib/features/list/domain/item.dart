import 'package:characters/characters.dart';

/// One thing to buy on a List: a free-text name of at most [maxNameLength]
/// characters and an optional quantity from [minQuantity] to [maxQuantity],
/// unchecked or checked.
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

  /// The most characters a name can have, counted as the user sees them
  /// (an emoji is one).
  static const maxNameLength = 30;

  /// The smallest quantity an Item can have.
  static const minQuantity = 1;

  /// The largest quantity an Item can have: two digits.
  static const maxQuantity = 99;

  /// The most UTF-16 code units a name can have, as the security rules count
  /// it. A name within [maxNameLength] only goes past it with many composed
  /// emoji.
  static const _maxNameCodeUnits = 120;

  /// [name] trimmed, or `null` when that is empty or too long to be an
  /// Item's name.
  static String? validName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty ||
        trimmed.characters.length > maxNameLength ||
        trimmed.length > _maxNameCodeUnits) {
      return null;
    }
    return trimmed;
  }

  /// Whether [quantity] is one an Item can have.
  static bool isValidQuantity(int quantity) =>
      quantity >= minQuantity && quantity <= maxQuantity;

  /// The Item's document ID, generated on the device that added it.
  final String id;

  /// What to buy, e.g. "Leche". Trimmed, never empty, and at most
  /// [maxNameLength] characters.
  final String name;

  /// How many, from [minQuantity] to [maxQuantity], or `null` when the amount
  /// doesn't matter.
  final int? quantity;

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
