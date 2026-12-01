import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_list/features/list/presentation/item_row.dart';

/// The row on the List showing [text].
Finder itemRow(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(ItemRow));

/// The checkbox of the row on the List showing [text].
Finder checkboxOf(String text) =>
    find.descendant(of: itemRow(text), matching: find.byType(Checkbox));

/// The trash icon of the row on the List showing [text].
Finder trashOf(String text) =>
    find.descendant(of: itemRow(text), matching: find.byTooltip('Eliminar'));

/// The row [texts] on the List, from top to bottom.
List<String> rowsInOrder(WidgetTester tester, List<String> texts) {
  final sorted = [...texts]
    ..sort(
      (a, b) => tester
          .getTopLeft(find.text(a))
          .dy
          .compareTo(tester.getTopLeft(find.text(b)).dy),
    );
  return sorted;
}
