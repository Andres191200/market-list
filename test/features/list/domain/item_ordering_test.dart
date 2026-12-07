import 'package:flutter_test/flutter_test.dart';
import 'package:market_list/features/list/domain/item.dart';
import 'package:market_list/features/list/domain/item_ordering.dart';

final _base = DateTime(2026, 1, 1, 12);

DateTime _minute(int minute) => _base.add(Duration(minutes: minute));

Item _unchecked(String id, {required int addedAt}) =>
    Item(id: id, name: id, uncheckedAt: _minute(addedAt), createdBy: 'u');

Item _checked(String id, {required int checkedAt, int uncheckedAt = 0}) => Item(
  id: id,
  name: id,
  checked: true,
  uncheckedAt: _minute(uncheckedAt),
  checkedAt: _minute(checkedAt),
  createdBy: 'u',
);

List<String> _ids(List<Item> items) => [for (final item in items) item.id];

void main() {
  test('an empty List has two empty sections', () {
    final sections = orderItems([]);

    expect(sections.unchecked, isEmpty);
    expect(sections.checked, isEmpty);
  });

  test('unchecked Items come newest first by uncheckedAt', () {
    final sections = orderItems([
      _unchecked('leche', addedAt: 1),
      _unchecked('pan', addedAt: 3),
      _unchecked('huevos', addedAt: 2),
    ]);

    expect(_ids(sections.unchecked), ['pan', 'huevos', 'leche']);
    expect(sections.checked, isEmpty);
  });

  test('Checked Items go to their own section, most recently checked first, '
      'whenever they were added', () {
    final sections = orderItems([
      _checked('leche', checkedAt: 5, uncheckedAt: 9),
      _unchecked('pan', addedAt: 1),
      _checked('huevos', checkedAt: 7, uncheckedAt: 2),
      _checked('yerba', checkedAt: 6, uncheckedAt: 3),
    ]);

    expect(_ids(sections.unchecked), ['pan']);
    expect(_ids(sections.checked), ['huevos', 'yerba', 'leche']);
  });

  test('Items with the same timestamp are ordered by ID, whatever order they '
      'come in', () {
    final items = [
      _unchecked('c', addedAt: 1),
      _unchecked('a', addedAt: 1),
      _unchecked('b', addedAt: 1),
      _checked('z', checkedAt: 4),
      _checked('x', checkedAt: 4),
      _checked('y', checkedAt: 4),
    ];

    for (final order in [items, items.reversed]) {
      final sections = orderItems(order);
      expect(_ids(sections.unchecked), ['a', 'b', 'c']);
      expect(_ids(sections.checked), ['x', 'y', 'z']);
    }
  });

  test('the tiebreak only applies among equal timestamps', () {
    final sections = orderItems([
      _unchecked('a', addedAt: 1),
      _unchecked('b', addedAt: 2),
    ]);

    expect(_ids(sections.unchecked), ['b', 'a']);
  });
}
