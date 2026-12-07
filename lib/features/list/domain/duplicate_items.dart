import 'item.dart';

/// Accented vowels and what they compare as, once lowercased.
const _plainVowels = {
  'á': 'a',
  'é': 'e',
  'í': 'i',
  'ó': 'o',
  'ú': 'u',
  'ü': 'u',
};
final _accentedVowel = RegExp('[${_plainVowels.keys.join()}]');

/// The form of an Item name used to tell whether two names are the same
/// Item: trimmed, lowercased and with the accents and diaeresis taken off its
/// vowels, so " Léche " and "LECHE" both become "leche".
///
/// "ñ" stays its own letter: "año" and "ano" are different names.
String normalizeItemName(String name) {
  return name.trim().toLowerCase().replaceAllMapped(
    _accentedVowel,
    (match) => _plainVowels[match[0]]!,
  );
}

/// The Item among [items] whose name is the same as [name] once both are
/// normalized (see [normalizeItemName]), or `null` when there is none.
///
/// Checked Items count too. [excluding] is left out of the comparison, so an
/// Item being edited doesn't count as a duplicate of itself.
Item? findDuplicateItem(String name, Iterable<Item> items, {Item? excluding}) {
  final normalized = normalizeItemName(name);
  for (final item in items) {
    if (item.id == excluding?.id) continue;
    if (normalizeItemName(item.name) == normalized) return item;
  }
  return null;
}
