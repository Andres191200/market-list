import 'package:flutter_test/flutter_test.dart';
import 'package:market_list/features/list/presentation/section_changes.dart';

/// Applies [changes] to [shown] the way the List screen does: the removals
/// in order, then the insertions in order, taking inserted IDs from [next].
List<String> _apply(
  List<String> shown,
  List<String> next,
  SectionChanges changes,
) {
  final ids = [...shown];
  for (final index in changes.removed) {
    ids.removeAt(index);
  }
  for (final index in changes.inserted) {
    ids.insert(index, next[index]);
  }
  return ids;
}

void main() {
  test('nothing changes when the IDs are the same', () {
    final changes = sectionChanges(['a', 'b', 'c'], ['a', 'b', 'c']);

    expect(changes.removed, isEmpty);
    expect(changes.inserted, isEmpty);
  });

  test('an added Item is inserted at its place', () {
    final changes = sectionChanges(['a', 'b'], ['new', 'a', 'b']);

    expect(changes.removed, isEmpty);
    expect(changes.inserted, [0]);
  });

  test('an Item that left is removed from its place', () {
    final changes = sectionChanges(['a', 'b', 'c'], ['a', 'c']);

    expect(changes.removed, [1]);
    expect(changes.inserted, isEmpty);
  });

  test('an Item that moved is removed and inserted again, the others stay', () {
    final changes = sectionChanges(['a', 'b', 'c', 'd'], ['d', 'a', 'b', 'c']);

    expect(changes.removed, [3]);
    expect(changes.inserted, [0]);
  });

  test('removals come highest index first, insertions lowest first', () {
    final changes = sectionChanges(
      ['a', 'b', 'c', 'd', 'e'],
      ['x', 'b', 'y', 'd', 'z'],
    );

    expect(changes.removed, [4, 2, 0]);
    expect(changes.inserted, [0, 2, 4]);
  });

  test('from and to an empty section', () {
    final filling = sectionChanges([], ['a', 'b']);
    expect(filling.removed, isEmpty);
    expect(filling.inserted, [0, 1]);

    final emptying = sectionChanges(['a', 'b'], []);
    expect(emptying.removed, [1, 0]);
    expect(emptying.inserted, isEmpty);
  });

  test('applying the changes always gives the new IDs, keeping as many rows '
      'as possible', () {
    final cases = [
      (['a', 'b', 'c'], ['c', 'b', 'a'], 1),
      (['a', 'b', 'c', 'd'], ['b', 'x', 'd', 'a'], 2),
      (['a', 'b', 'c', 'd', 'e'], ['e', 'a', 'f', 'c', 'b'], 2),
      (['a', 'b', 'c', 'd', 'e', 'f'], ['b', 'a', 'd', 'c', 'f', 'e'], 3),
      (['a'], ['b'], 0),
    ];
    for (final (shown, next, keptCount) in cases) {
      final changes = sectionChanges(shown, next);

      expect(_apply(shown, next, changes), next, reason: '$shown -> $next');
      expect(
        shown.length - changes.removed.length,
        keptCount,
        reason: '$shown -> $next',
      );
    }
  });
}
