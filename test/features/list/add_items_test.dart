import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

final _addButton = find.byTooltip('Agregar');
final _nameField = find.widgetWithText(TextField, 'Qué necesitás');
final _quantityField = find.widgetWithText(TextField, 'Cantidad');
final _emptyState = find.text('Tu lista está vacía');

Future<void> _openInputRow(WidgetTester tester) async {
  await tester.tap(_addButton);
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

/// Adds an Item by typing its name (and quantity, if any) and pressing Enter.
Future<void> _addItem(
  WidgetTester tester,
  String name, {
  String? quantity,
}) async {
  await _type(tester, name);
  if (quantity != null) await tester.enterText(_quantityField, quantity);
  await _pressEnter(tester);
}

/// Whether the field found by [field] shows [text].
Finder _showing(Finder field, String text) =>
    find.descendant(of: field, matching: find.text(text));

void main() {
  testWidgets('"+" opens the input row with focus in the name field', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(_nameField, findsNothing);

    await _openInputRow(tester);
    await _type(tester, 'Leche');

    expect(_showing(_nameField, 'Leche'), findsOneWidget);
    expect(_quantityField, findsOneWidget);
  });

  testWidgets('"+" with the input row open keeps the typed text and focuses '
      'the name field', (tester) async {
    final harness = await pumpApp(tester);
    await _openInputRow(tester);
    await _type(tester, 'Lech');
    await tester.enterText(_quantityField, '2');

    // A real tap: a frame goes by between the finger going down and up.
    final tap = await tester.startGesture(tester.getCenter(_addButton));
    await tester.pump(const Duration(milliseconds: 100));
    await tap.up();
    await tester.pumpAndSettle();

    expect(_showing(_nameField, 'Lech'), findsOneWidget);
    expect(_showing(_quantityField, '2'), findsOneWidget);
    final nameEditable = tester.widget<EditableText>(
      find.descendant(of: _nameField, matching: find.byType(EditableText)),
    );
    expect(nameEditable.focusNode.hasFocus, isTrue);
    expect(await storedItems(harness.firestore), isEmpty);
  });

  testWidgets('Enter in the name field adds the Item, stored with its '
      'ordering timestamp from the Clock', (tester) async {
    final harness = await pumpApp(tester);
    await _openInputRow(tester);

    await _addItem(tester, 'Leche');

    expect(find.text('Leche'), findsOneWidget);
    expect(_emptyState, findsNothing);
    expect((await storedItems(harness.firestore)).values, [
      {
        'name': 'Leche',
        'quantity': null,
        'checked': false,
        'uncheckedAt': Timestamp.fromDate(harness.clock.now()),
        'checkedAt': null,
        'createdBy': 'test-user',
      },
    ]);
  });

  testWidgets('Enter in the quantity field adds the Item with its quantity', (
    tester,
  ) async {
    final harness = await pumpApp(tester);
    await _openInputRow(tester);

    await _addItem(tester, 'Leche', quantity: '2');

    expect(find.text('Leche · 2'), findsOneWidget);
    final stored = (await storedItems(harness.firestore)).values.single;
    expect(stored['name'], 'Leche');
    expect(stored['quantity'], 2);
  });

  testWidgets('after adding, the fields clear and focus returns to the name, '
      'so several Items can be typed in a row', (tester) async {
    final harness = await pumpApp(tester);
    await _openInputRow(tester);

    await _addItem(tester, 'Leche', quantity: '2');

    expect(_showing(_nameField, 'Leche'), findsNothing);
    expect(_showing(_quantityField, '2'), findsNothing);

    await _addItem(tester, 'Pan');
    await _addItem(tester, 'Huevos', quantity: '12');

    expect(find.text('Leche · 2'), findsOneWidget);
    expect(find.text('Pan'), findsOneWidget);
    expect(find.text('Huevos · 12'), findsOneWidget);
    final stored = await storedItems(harness.firestore);
    expect([
      for (final item in stored.values) (item['name'], item['quantity']),
    ], unorderedEquals([('Leche', 2), ('Pan', null), ('Huevos', 12)]));
  });

  testWidgets('the name is trimmed; an empty quantity is stored as null', (
    tester,
  ) async {
    final harness = await pumpApp(tester);
    await _openInputRow(tester);

    await _addItem(tester, '  Leche  ', quantity: '2');
    await _addItem(tester, ' Pan ');

    expect(find.text('Leche · 2'), findsOneWidget);
    expect(find.text('Pan'), findsOneWidget);
    final stored = await storedItems(harness.firestore);
    expect([
      for (final item in stored.values) (item['name'], item['quantity']),
    ], unorderedEquals([('Leche', 2), ('Pan', null)]));
  });

  for (final name in ['', '   ']) {
    testWidgets('a blank name ("$name") adds nothing', (tester) async {
      final harness = await pumpApp(tester);
      await _openInputRow(tester);

      await _addItem(tester, name, quantity: '2');

      expect(await storedItems(harness.firestore), isEmpty);
      expect(_nameField, findsOneWidget);
      expect(_showing(_quantityField, '2'), findsOneWidget);
    });
  }

  testWidgets('the newest Item appears at the top, right below the input '
      'row', (tester) async {
    final harness = await pumpApp(tester);
    await storeItem(
      harness.firestore,
      id: 'yerba',
      name: 'Yerba',
      addedAt: harness.clock.now().subtract(const Duration(days: 1)),
    );
    await _openInputRow(tester);

    await _addItem(tester, 'Leche');
    harness.clock.advance();
    await _addItem(tester, 'Pan');
    harness.clock.advance();
    await _addItem(tester, 'Huevos');

    expect(rowsInOrder(tester, ['Leche', 'Pan', 'Huevos', 'Yerba']), [
      'Huevos',
      'Pan',
      'Leche',
      'Yerba',
    ]);
    expect(
      tester.getBottomLeft(_nameField).dy,
      lessThanOrEqualTo(tester.getTopLeft(itemRow('Huevos')).dy),
    );
  });

  testWidgets('tapping outside the input row closes it', (tester) async {
    final harness = await pumpApp(tester);
    await _openInputRow(tester);
    await _addItem(tester, 'Leche');

    await tester.tap(find.text('Mi lista'));
    await tester.pumpAndSettle();

    expect(_nameField, findsNothing);
    expect(find.text('Leche'), findsOneWidget);
    expect(await storedItems(harness.firestore), hasLength(1));
  });

  testWidgets('tapping the quantity field keeps the input row open', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openInputRow(tester);

    await tester.tap(_quantityField);
    await tester.pumpAndSettle();

    expect(_nameField, findsOneWidget);
  });

  testWidgets('closing the keyboard (e.g. with Back) closes the input row', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openInputRow(tester);
    await _type(tester, 'Lech');

    await closeKeyboard(tester);

    expect(_nameField, findsNothing);
    expect(find.text('Mi lista'), findsOneWidget);
  });

  group('the quantity field', () {
    testWidgets('opens the numeric keyboard', (tester) async {
      await pumpApp(tester);
      await _openInputRow(tester);

      expect(
        tester.widget<TextField>(_quantityField).keyboardType,
        TextInputType.number,
      );
    });

    testWidgets('only takes a whole number from 1 to 99', (tester) async {
      await pumpApp(tester);
      await _openInputRow(tester);

      // Each attempt either changes the field to what was typed or is
      // ignored, leaving it as it was.
      for (final (typed, shown) in [
        ('a', ''),
        ('0', ''),
        ('7', '7'),
        ('7a', '7'),
        ('7.5', '7'),
        ('-7', '7'),
        ('07', '7'),
        ('99', '99'),
        ('100', '99'),
        ('', ''),
        ('1', '1'),
      ]) {
        await tester.enterText(_quantityField, typed);
        expect(
          tester.widget<TextField>(_quantityField).controller!.text,
          shown,
          reason: 'after typing "$typed"',
        );
      }
    });
  });

  group('the name field stops at 30 characters', () {
    for (final (what, char) in [('letters', 'a'), ('emoji', '🥛')]) {
      testWidgets('counting $what as the user sees them, with no counter', (
        tester,
      ) async {
        final harness = await pumpApp(tester);
        await _openInputRow(tester);

        await tester.enterText(_nameField, char * 35);
        await _pressEnter(tester);

        expect(
          (await storedItems(harness.firestore)).values.single['name'],
          char * 30,
        );
        expect(find.textContaining('/30'), findsNothing);
      });
    }
  });

  testWidgets('an Item stored with a text quantity, from before quantities '
      'were numbers, shows without one', (tester) async {
    final firestore = FakeFirebaseFirestore();
    await storeItem(
      firestore,
      id: 'pan',
      name: 'Pan',
      addedAt: DateTime(2026, 1, 1),
    );
    await firestore.doc('$testItemsPath/pan').update({'quantity': '1 kg'});

    await pumpApp(tester, firestore: firestore);

    expect(find.text('Pan'), findsOneWidget);
    expect(find.textContaining('1 kg'), findsNothing);
  });

  testWidgets('pressing Back closes the input row and stays on the List', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openInputRow(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(_nameField, findsNothing);
    expect(find.text('Mi lista'), findsOneWidget);
  });

  testWidgets('each row shows a checkbox, the name with its quantity, a '
      'pencil and a red trash', (tester) async {
    final firestore = FakeFirebaseFirestore();
    await storeItem(
      firestore,
      id: 'leche',
      name: 'Leche',
      quantity: 2,
      addedAt: DateTime(2026, 1, 1),
    );
    await storeItem(
      firestore,
      id: 'pan',
      name: 'Pan',
      addedAt: DateTime(2026, 1, 2),
    );

    await pumpApp(tester, firestore: firestore);

    for (final text in ['Leche · 2', 'Pan']) {
      final row = itemRow(text);
      expect(tester.widget<Checkbox>(checkboxOf(text)).value, isFalse);
      expect(
        find.descendant(of: row, matching: find.byTooltip('Editar')),
        findsOneWidget,
      );
      final trash = find.descendant(
        of: find.descendant(of: row, matching: find.byTooltip('Eliminar')),
        matching: find.byType(Icon),
      );
      expect(
        tester.widget<Icon>(trash).color,
        Theme.of(tester.element(row)).colorScheme.error,
      );
    }
    expect(_emptyState, findsNothing);
  });

  testWidgets('Items added on another device appear in real time', (
    tester,
  ) async {
    final harness = await pumpApp(tester);
    expect(_emptyState, findsOneWidget);

    await storeItem(
      harness.firestore,
      id: 'leche',
      name: 'Leche',
      quantity: 1,
      addedAt: harness.clock.now(),
      createdBy: 'other-device',
    );
    await tester.pumpAndSettle();

    expect(find.text('Leche · 1'), findsOneWidget);
    expect(_emptyState, findsNothing);
  });

  group('adding a name already on the List', () {
    Future<AppHarness> pumpWithLeche(
      WidgetTester tester, {
      DateTime? checkedAt,
    }) async {
      final firestore = FakeFirebaseFirestore();
      await storeItem(
        firestore,
        id: 'leche',
        name: 'Leche',
        quantity: 1,
        addedAt: DateTime(2026, 1, 1),
        checkedAt: checkedAt,
      );
      return pumpApp(tester, firestore: firestore);
    }

    for (final name in ['Leche', 'leche', ' Léche ', 'LECHE']) {
      testWidgets('"$name" shows the warning, writes nothing and keeps the '
          'typed text', (tester) async {
        final harness = await pumpWithLeche(tester);
        final before = await storedItems(harness.firestore);
        await _openInputRow(tester);

        await _addItem(tester, name, quantity: '2');

        expect(find.text('Leche ya está en la lista'), findsOneWidget);
        expect(await storedItems(harness.firestore), before);
        expect(_showing(_nameField, name), findsOneWidget);
        expect(_showing(_quantityField, '2'), findsOneWidget);
        expect(find.text('Leche · 1'), findsOneWidget);
      });
    }

    testWidgets('a Checked Item counts as already on the List', (tester) async {
      final harness = await pumpWithLeche(
        tester,
        checkedAt: DateTime(2026, 1, 2),
      );
      final before = await storedItems(harness.firestore);
      await _openInputRow(tester);

      await _addItem(tester, 'leche');

      expect(find.text('Leche ya está en la lista'), findsOneWidget);
      expect(await storedItems(harness.firestore), before);
    });

    testWidgets('an Item added moments ago counts as already on the List', (
      tester,
    ) async {
      final harness = await pumpApp(tester);
      await _openInputRow(tester);

      await _addItem(tester, 'Leche');
      await _addItem(tester, 'leche');

      expect(find.text('Leche ya está en la lista'), findsOneWidget);
      expect(await storedItems(harness.firestore), hasLength(1));
    });

    testWidgets('tweaking the name hides the warning and adds the new Item', (
      tester,
    ) async {
      final harness = await pumpWithLeche(tester);
      await _openInputRow(tester);
      await _addItem(tester, 'Leche');

      await _type(tester, 'Leche descremada');

      expect(find.text('Leche ya está en la lista'), findsNothing);

      await _pressEnter(tester);

      expect(find.text('Leche descremada'), findsOneWidget);
      expect(_showing(_nameField, 'Leche descremada'), findsNothing);
      final stored = await storedItems(harness.firestore);
      expect([
        for (final item in stored.values) item['name'],
      ], unorderedEquals(['Leche', 'Leche descremada']));
    });

    testWidgets('"ñ" is its own letter: "Ano" is added next to "Año"', (
      tester,
    ) async {
      final harness = await pumpApp(tester);
      await storeItem(
        harness.firestore,
        id: 'anio',
        name: 'Año',
        addedAt: DateTime(2026, 1, 1),
      );
      await _openInputRow(tester);

      await _addItem(tester, 'Ano');

      expect(find.textContaining('ya está en la lista'), findsNothing);
      expect(find.text('Ano'), findsOneWidget);
      expect(await storedItems(harness.firestore), hasLength(2));
    });
  });
}
