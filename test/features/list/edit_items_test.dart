import 'package:flutter_test/flutter_test.dart';
import 'package:market_list/features/list/presentation/item_row.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

const _leche = 'Leche · 2';
const _rows = [_leche, 'Pan', 'Huevos', 'Yerba'];

final _nameField = find.widgetWithText(TextField, 'Nombre');
final _quantityField = find.widgetWithText(TextField, 'Cantidad');
final _saveButton = find.byTooltip('Guardar');

/// Taps the pencil of the row showing [text].
Future<void> _startEditing(WidgetTester tester, String text) async {
  await tester.tap(
    find.descendant(of: itemRow(text), matching: find.byTooltip('Editar')),
  );
  await tester.pumpAndSettle();
}

/// Types [text] into whichever field has focus, as the keyboard does.
Future<void> _type(WidgetTester tester, String text) async {
  tester.testTextInput.enterText(text);
  await tester.pump();
}

Future<void> _pressEnter(WidgetTester tester) async {
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

Future<void> _tapSave(WidgetTester tester) async {
  await tester.tap(_saveButton);
  await tester.pumpAndSettle();
}

/// Whether the field found by [field] shows [text].
Finder _showing(Finder field, String text) =>
    find.descendant(of: field, matching: find.text(text));

void main() {
  testWidgets('the pencil turns the row into name and quantity fields, focus '
      'in the name, and shows a ✓ instead of the pencil', (tester) async {
    await pumpAppWithSampleItems(tester);

    await _startEditing(tester, _leche);

    expect(_showing(_nameField, 'Leche'), findsOneWidget);
    expect(_showing(_quantityField, '2'), findsOneWidget);
    expect(find.text(_leche), findsNothing);
    expect(_saveButton, findsOneWidget);
    expect(find.byTooltip('Editar'), findsNWidgets(3));

    await _type(tester, 'Leche entera');

    expect(_showing(_nameField, 'Leche entera'), findsOneWidget);
    expect(_showing(_quantityField, '2'), findsOneWidget);
  });

  for (final (how, save) in [('Enter', _pressEnter), ('the ✓', _tapSave)]) {
    testWidgets('$how saves the trimmed name and the quantity and leaves '
        'edit mode', (tester) async {
      final harness = await pumpAppWithSampleItems(tester);
      final before = (await storedItems(harness.firestore))['leche']!;
      await _startEditing(tester, _leche);

      await _type(tester, '  Leche entera ');
      await tester.enterText(_quantityField, '1');
      await save(tester);

      expect(find.text('Leche entera · 1'), findsOneWidget);
      expect(_nameField, findsNothing);
      expect(_saveButton, findsNothing);
      expect((await storedItems(harness.firestore))['leche'], {
        ...before,
        'name': 'Leche entera',
        'quantity': 1,
      });
    });
  }

  testWidgets('Enter in the name field saves too', (tester) async {
    final harness = await pumpAppWithSampleItems(tester);
    await _startEditing(tester, 'Pan');

    await _type(tester, 'Pan lactal');
    await _pressEnter(tester);

    expect(find.text('Pan lactal'), findsOneWidget);
    expect(
      (await storedItems(harness.firestore))['pan']!['name'],
      'Pan lactal',
    );
  });

  testWidgets('a quantity can be added to an Item that had none', (
    tester,
  ) async {
    final harness = await pumpAppWithSampleItems(tester);
    await _startEditing(tester, 'Pan');

    await tester.enterText(_quantityField, '3');
    await _tapSave(tester);

    expect(find.text('Pan · 3'), findsOneWidget);
    expect((await storedItems(harness.firestore))['pan']!['quantity'], 3);
  });

  testWidgets('clearing the quantity removes it, stored as null', (
    tester,
  ) async {
    final harness = await pumpAppWithSampleItems(tester);
    await _startEditing(tester, _leche);

    await tester.enterText(_quantityField, '');
    await _pressEnter(tester);

    expect(find.text('Leche'), findsOneWidget);
    expect(find.text(_leche), findsNothing);
    final stored = (await storedItems(harness.firestore))['leche']!;
    expect(stored['name'], 'Leche');
    expect(stored['quantity'], isNull);
  });

  for (final name in ['', '   ']) {
    testWidgets('emptying the name ("$name") reverts to the previous name and '
        'quantity instead of saving', (tester) async {
      final harness = await pumpAppWithSampleItems(tester);
      final before = await storedItems(harness.firestore);
      await _startEditing(tester, _leche);

      await _type(tester, name);
      await tester.enterText(_quantityField, '3');
      await _tapSave(tester);

      expect(find.text(_leche), findsOneWidget);
      expect(_nameField, findsNothing);
      expect(await storedItems(harness.firestore), before);
    });
  }

  group('renaming to a name already on the List', () {
    for (final (name, duplicateOf) in [
      ('leche', 'Leche'),
      (' Yérba ', 'Yerba'),
    ]) {
      testWidgets('"$name" shows the warning, saves nothing and stays in edit '
          'mode', (tester) async {
        final harness = await pumpAppWithSampleItems(tester);
        final before = await storedItems(harness.firestore);
        await _startEditing(tester, 'Pan');

        await _type(tester, name);
        await _pressEnter(tester);

        expect(find.text('$duplicateOf ya está en la lista'), findsOneWidget);
        expect(_showing(_nameField, name), findsOneWidget);
        expect(_saveButton, findsOneWidget);
        expect(await storedItems(harness.firestore), before);
      });
    }

    testWidgets('tweaking the name hides the warning and saves it', (
      tester,
    ) async {
      final harness = await pumpAppWithSampleItems(tester);
      await _startEditing(tester, 'Pan');
      await _type(tester, 'Huevos');
      await _tapSave(tester);

      await _type(tester, 'Huevos de campo');

      expect(find.text('Huevos ya está en la lista'), findsNothing);

      await _pressEnter(tester);

      expect(find.text('Huevos de campo'), findsOneWidget);
      expect(_nameField, findsNothing);
      expect(
        (await storedItems(harness.firestore))['pan']!['name'],
        'Huevos de campo',
      );
    });

    testWidgets("the Item's own name is not a duplicate", (tester) async {
      final harness = await pumpAppWithSampleItems(tester);
      await _startEditing(tester, _leche);

      await tester.enterText(_quantityField, '1');
      await _tapSave(tester);

      expect(find.textContaining('ya está en la lista'), findsNothing);
      expect(find.text('Leche · 1'), findsOneWidget);
      expect((await storedItems(harness.firestore))['leche']!['quantity'], 1);

      await _startEditing(tester, 'Leche · 1');
      await _type(tester, 'LECHE');
      await _pressEnter(tester);

      expect(find.textContaining('ya está en la lista'), findsNothing);
      expect(find.text('LECHE · 1'), findsOneWidget);
    });
  });

  for (final (name, renamed) in [('Pan', 'Pan lactal'), ('Yerba', 'Mate')]) {
    testWidgets('editing ${name == 'Yerba' ? 'a Checked' : 'an unchecked'} '
        'Item keeps its position and checked state', (tester) async {
      final harness = await pumpAppWithSampleItems(tester);
      final id = name.toLowerCase();
      final before = (await storedItems(harness.firestore))[id]!;
      final checked = before['checked'] as bool;
      harness.clock.advance();

      await _startEditing(tester, name);
      await _type(tester, renamed);
      await _pressEnter(tester);

      String rename(String row) => row == name ? renamed : row;
      expect(rowsInOrder(tester, [for (final row in _rows) rename(row)]), [
        for (final row in ['Huevos', 'Pan', _leche, 'Yerba']) rename(row),
      ]);
      expect(tester.widget<Checkbox>(checkboxOf(renamed)).value, checked);
      expect((await storedItems(harness.firestore))[id], {
        ...before,
        'name': renamed,
      });
    });
  }

  group('ticking the checkbox mid-edit', () {
    /// The checkbox of the row in edit mode.
    final editedCheckbox = find.descendant(
      of: find.ancestor(of: _nameField, matching: find.byType(ItemRow)),
      matching: find.byType(Checkbox),
    );

    Future<void> tickCheckbox(WidgetTester tester) async {
      await tester.tap(editedCheckbox);
      await tester.pumpAndSettle();
    }

    for (final (name, renamed) in [('Pan', 'Pan lactal'), ('Yerba', 'Mate')]) {
      final checked = name == 'Yerba';
      testWidgets('saves the edit, then ${checked ? 'unchecks' : 'checks'} '
          '${checked ? 'the Checked' : 'the'} Item', (tester) async {
        final harness = await pumpAppWithSampleItems(tester);
        final id = name.toLowerCase();
        await _startEditing(tester, name);
        await _type(tester, renamed);

        await tickCheckbox(tester);

        expect(_nameField, findsNothing);
        expect(find.text(renamed), findsOneWidget);
        expect(find.text(name), findsNothing);
        expect(tester.widget<Checkbox>(checkboxOf(renamed)).value, !checked);
        final stored = (await storedItems(harness.firestore))[id]!;
        expect(stored['name'], renamed);
        expect(stored['checked'], !checked);
      });
    }

    testWidgets('with a duplicate name shows the warning, stays in edit mode '
        'and leaves the Item unchecked', (tester) async {
      final harness = await pumpAppWithSampleItems(tester);
      final before = await storedItems(harness.firestore);
      await _startEditing(tester, 'Pan');
      await _type(tester, 'Huevos');

      await tickCheckbox(tester);

      expect(find.text('Huevos ya está en la lista'), findsOneWidget);
      expect(_showing(_nameField, 'Huevos'), findsOneWidget);
      expect(tester.widget<Checkbox>(editedCheckbox).value, isFalse);
      expect(await storedItems(harness.firestore), before);
    });

    testWidgets('with a blank name reverts the edit, as the ✓ does, and '
        'leaves the Item unchecked', (tester) async {
      final harness = await pumpAppWithSampleItems(tester);
      final before = await storedItems(harness.firestore);
      await _startEditing(tester, 'Pan');
      await _type(tester, '  ');

      await tickCheckbox(tester);

      expect(_nameField, findsNothing);
      expect(tester.widget<Checkbox>(checkboxOf('Pan')).value, isFalse);
      expect(await storedItems(harness.firestore), before);
    });
  });

  testWidgets('only one row is in edit mode at a time: the pencil of another '
      'row saves the first, since it is a tap outside it, and moves edit mode '
      'there', (tester) async {
    final harness = await pumpAppWithSampleItems(tester);
    await _startEditing(tester, 'Pan');
    await _type(tester, 'Pan lactal');

    await _startEditing(tester, 'Huevos');

    expect(_nameField, findsOneWidget);
    expect(_saveButton, findsOneWidget);
    expect(_showing(_nameField, 'Huevos'), findsOneWidget);
    expect(find.text('Pan lactal'), findsOneWidget);
    expect(
      (await storedItems(harness.firestore))['pan']!['name'],
      'Pan lactal',
    );
  });

  testWidgets("tapping an Item's text checks it instead of editing it", (
    tester,
  ) async {
    final harness = await pumpAppWithSampleItems(tester);

    await tester.tap(find.text('Pan'));
    await tester.pumpAndSettle();

    expect(_nameField, findsNothing);
    expect((await storedItems(harness.firestore))['pan']!['checked'], isTrue);
  });

  testWidgets('pressing Back with the keyboard closed leaves edit mode '
      'without saving and stays on the List', (tester) async {
    final harness = await pumpAppWithSampleItems(tester);
    final before = await storedItems(harness.firestore);
    await _startEditing(tester, 'Pan');
    await _type(tester, 'Pan lactal');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(_nameField, findsNothing);
    expect(find.text('Pan'), findsOneWidget);
    expect(find.text('Mi lista'), findsOneWidget);
    expect(await storedItems(harness.firestore), before);
  });

  testWidgets('opening the input row saves the edit, since "+" is outside '
      'the row, and leaves edit mode', (tester) async {
    final harness = await pumpAppWithSampleItems(tester);
    await _startEditing(tester, 'Pan');
    await _type(tester, 'Pan lactal');

    await tester.tap(find.byTooltip('Agregar'));
    await tester.pumpAndSettle();

    expect(_saveButton, findsNothing);
    expect(find.text('Pan lactal'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Qué necesitás'), findsOneWidget);
    expect(
      (await storedItems(harness.firestore))['pan']!['name'],
      'Pan lactal',
    );
  });

  /// Taps the List screen's title, outside every row.
  Future<void> tapOutside(WidgetTester tester) async {
    await tester.tap(find.text('Mi lista'));
    await tester.pumpAndSettle();
  }

  /// Whether the name field of the row in edit mode has focus.
  bool nameHasFocus(WidgetTester tester) => tester
      .widget<EditableText>(
        find.descendant(of: _nameField, matching: find.byType(EditableText)),
      )
      .focusNode
      .hasFocus;

  for (final (how, leave) in [
    ('tapping outside the row', tapOutside),
    ('closing the keyboard', closeKeyboard),
  ]) {
    group(how, () {
      testWidgets('saves the edit and leaves edit mode', (tester) async {
        final harness = await pumpAppWithSampleItems(tester);
        await _startEditing(tester, _leche);
        await _type(tester, 'Leche entera');
        await tester.enterText(_quantityField, '3');

        await leave(tester);

        expect(_nameField, findsNothing);
        expect(find.text('Leche entera · 3'), findsOneWidget);
        final stored = (await storedItems(harness.firestore))['leche']!;
        expect(stored['name'], 'Leche entera');
        expect(stored['quantity'], 3);
      });

      testWidgets('with a duplicate name shows the warning, closes the '
          'keyboard and stays in edit mode, saving nothing', (tester) async {
        final harness = await pumpAppWithSampleItems(tester);
        final before = await storedItems(harness.firestore);
        await _startEditing(tester, 'Pan');
        await _type(tester, 'Huevos');

        await leave(tester);

        expect(find.text('Huevos ya está en la lista'), findsOneWidget);
        expect(_showing(_nameField, 'Huevos'), findsOneWidget);
        expect(nameHasFocus(tester), isFalse);
        expect(await storedItems(harness.firestore), before);
      });
    });
  }

  testWidgets('the name stops at 30 characters', (tester) async {
    final harness = await pumpAppWithSampleItems(tester);
    await _startEditing(tester, 'Pan');

    await tester.enterText(_nameField, 'P' * 35);
    await _tapSave(tester);

    expect((await storedItems(harness.firestore))['pan']!['name'], 'P' * 30);
  });
}
