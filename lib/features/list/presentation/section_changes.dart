/// How a section of the List gets from the Items it shows to the ones it
/// should show, using only removals and insertions (an animated list can't
/// move a row).
///
/// [removed] holds indices into the shown IDs, highest first, so removing
/// them one by one in that order never shifts an index still to come.
/// [inserted] holds indices into the new IDs, lowest first, to insert one by
/// one after the removals.
typedef SectionChanges = ({List<int> removed, List<int> inserted});

/// The removals and insertions that turn the [shown] Item IDs into [next].
///
/// Items in both keep their row unless their order changed: the largest set
/// of Items whose relative order is the same in both stays put, and every
/// other Item that is in both is removed and inserted again at its new
/// place. Items only in [shown] are removed; Items only in [next] are
/// inserted.
SectionChanges sectionChanges(List<String> shown, List<String> next) {
  final nextIndex = {for (final (index, id) in next.indexed) id: index};
  final kept = _longestIncreasing([for (final id in shown) ?nextIndex[id]]);
  return (
    removed: [
      for (var index = shown.length - 1; index >= 0; index--)
        if (!kept.contains(nextIndex[shown[index]])) index,
    ],
    inserted: [
      for (var index = 0; index < next.length; index++)
        if (!kept.contains(index)) index,
    ],
  );
}

/// The values of one longest strictly increasing subsequence of [values].
Set<int> _longestIncreasing(List<int> values) {
  // ends[k] is the position in [values] of the smallest value that ends an
  // increasing subsequence of length k + 1 found so far.
  final ends = <int>[];
  final previous = List.filled(values.length, -1);
  for (var i = 0; i < values.length; i++) {
    var low = 0;
    var high = ends.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (values[ends[middle]] < values[i]) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    if (low > 0) previous[i] = ends[low - 1];
    if (low == ends.length) {
      ends.add(i);
    } else {
      ends[low] = i;
    }
  }
  return {
    for (var i = ends.isEmpty ? -1 : ends.last; i != -1; i = previous[i])
      values[i],
  };
}
