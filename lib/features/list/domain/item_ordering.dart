import 'item.dart';

/// A List's Items split into the two sections the List screen shows: the
/// unchecked Items on top and the Checked Items below them.
typedef ItemSections = ({List<Item> unchecked, List<Item> checked});

/// Splits [items] into their sections, newest first: the unchecked section
/// by `uncheckedAt` descending (the most recently added or unchecked Item on
/// top) and the checked section by `checkedAt` descending (the most recently
/// checked Item on top).
///
/// Items with the same timestamp are ordered by ID, so the order is stable
/// across rebuilds and devices.
ItemSections orderItems(Iterable<Item> items) {
  final unchecked = [
    for (final item in items)
      if (!item.checked) item,
  ]..sort((a, b) => _newestFirst(a.uncheckedAt, b.uncheckedAt, a, b));
  final checked = [
    for (final item in items)
      if (item.checked) item,
  ]..sort((a, b) => _newestFirst(a.checkedAt, b.checkedAt, a, b));
  return (unchecked: unchecked, checked: checked);
}

/// Orders the later of [timeA] and [timeB] first (a missing time counts as
/// the oldest), falling back to the IDs of [a] and [b].
int _newestFirst(DateTime? timeA, DateTime? timeB, Item a, Item b) {
  final byTime = switch ((timeA, timeB)) {
    (null, null) => 0,
    (null, _) => 1,
    (_, null) => -1,
    (final timeA?, final timeB?) => timeB.compareTo(timeA),
  };
  return byTime != 0 ? byTime : a.id.compareTo(b.id);
}
