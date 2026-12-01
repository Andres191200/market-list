import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

const _leche = 'Leche · 2 litros';
const _rows = [_leche, 'Pan', 'Huevos', 'Yerba'];
const _order = ['Huevos', 'Pan', _leche, 'Yerba'];

final _undo = find.text('Deshacer');
final _nameField = find.widgetWithText(TextField, 'Nombre');

Future<void> _tapTrash(WidgetTester tester, String text) async {
  await tester.tap(trashOf(text));
  await tester.pumpAndSettle();
}

Future<void> _tapUndo(WidgetTester tester) async {
  await tester.tap(_undo);
  await tester.pumpAndSettle();
}

/// Taps the pencil of the row showing [text] and types [name] over its name.
Future<void> _startEditing(
  WidgetTester tester,
  String text, {
  required String name,
}) async {
  await tester.tap(
    find.descendant(of: itemRow(text), matching: find.byTooltip('Editar')),
  );
  await tester.pumpAndSettle();
  tester.testTextInput.enterText(name);
  await tester.pump();
}

void main() {
  for (final (row, id, name) in [
    ('Pan', 'pan', 'Pan'),
    (_leche, 'leche', 'Leche'),
    ('Yerba', 'yerba', 'Yerba'),
  ]) {
    final kind = id == 'yerba' ? 'a Checked' : 'an unchecked';

    testWidgets('the trash deletes $kind Item ($row) at once and offers to '
        'undo it', (tester) async {
      final harness = await pumpAppWithSampleItems(tester);

      await _tapTrash(tester, row);

      expect(find.text(row), findsNothing);
      expect(
        rowsInOrder(tester, [
          for (final r in _rows)
            if (r != row) r,
        ]),
        [
          for (final r in _order)
            if (r != row) r,
        ],
      );
      expect((await storedItems(harness.firestore)).keys, isNot(contains(id)));
      expect(find.text('$name eliminado'), findsOneWidget);
      expect(_undo, findsOneWidget);
    });

    testWidgets('"Deshacer" brings $kind Item ($row) back exactly as it was, '
        'in its place', (tester) async {
      final harness = await pumpAppWithSampleItems(tester);
      final before = await storedItems(harness.firestore);
      final checked = tester.widget<Checkbox>(checkboxOf(row)).value;
      await _tapTrash(tester, row);
      harness.clock.advance();

      await _tapUndo(tester);

      expect(rowsInOrder(tester, _rows), _order);
      expect(tester.widget<Checkbox>(checkboxOf(row)).value, checked);
      expect(await storedItems(harness.firestore), before);
      expect(find.text('$name eliminado'), findsNothing);
    });
  }

  testWidgets('the snackbar goes away by itself and the Item stays deleted', (
    tester,
  ) async {
    final harness = await pumpAppWithSampleItems(tester);
    await _tapTrash(tester, 'Pan');

    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    expect(find.text('Pan eliminado'), findsNothing);
    expect(_undo, findsNothing);
    expect(find.text('Pan'), findsNothing);
    expect((await storedItems(harness.firestore)).keys, isNot(contains('pan')));
  });

  testWidgets('the snackbar stays under TalkBack, so "Deshacer" can be '
      'reached', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpAppWithSampleItems(tester);
    await _tapTrash(tester, 'Pan');

    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    expect(find.text('Pan eliminado'), findsOneWidget);
    expect(_undo, findsOneWidget);
  });

  testWidgets('signing out takes the snackbar away with the List screen, so '
      'the Item stays deleted', (tester) async {
    final harness = await pumpAppWithSampleItems(tester);
    await _tapTrash(tester, 'Pan');

    await tester.tap(find.byTooltip('Menú'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(find.text('Continuar con Google'), findsOneWidget);
    expect(find.text('Pan eliminado'), findsNothing);
    expect(_undo, findsNothing);
    expect((await storedItems(harness.firestore)).keys, {
      'huevos',
      'leche',
      'yerba',
    });
  });

  testWidgets('deleting another Item replaces the snackbar, and "Deshacer" '
      'brings back only that one', (tester) async {
    final harness = await pumpAppWithSampleItems(tester);
    await _tapTrash(tester, 'Pan');

    await _tapTrash(tester, 'Huevos');

    expect(find.text('Pan eliminado'), findsNothing);
    expect(find.text('Huevos eliminado'), findsOneWidget);

    await _tapUndo(tester);

    expect(find.text('Huevos'), findsOneWidget);
    expect(find.text('Pan'), findsNothing);
    expect((await storedItems(harness.firestore)).keys, {
      'huevos',
      'leche',
      'yerba',
    });
  });

  testWidgets('deleting the Item being edited ends edit mode, and "Deshacer" '
      'brings it back as it was, not in edit mode', (tester) async {
    final harness = await pumpAppWithSampleItems(tester);
    final before = await storedItems(harness.firestore);
    await _startEditing(tester, 'Pan', name: 'Pan lactal');

    await _tapTrash(tester, 'Pan lactal');

    expect(_nameField, findsNothing);
    expect(find.text('Pan eliminado'), findsOneWidget);

    await _tapUndo(tester);

    expect(_nameField, findsNothing);
    expect(
      find.descendant(of: itemRow('Pan'), matching: find.byTooltip('Editar')),
      findsOneWidget,
    );
    expect(rowsInOrder(tester, _rows), _order);
    expect(await storedItems(harness.firestore), before);
  });

  testWidgets('an Item deleted on another device while being edited here '
      'leaves edit mode', (tester) async {
    final harness = await pumpAppWithSampleItems(tester);
    await _startEditing(tester, 'Pan', name: 'Pan lactal');

    await harness.firestore.collection(testItemsPath).doc('pan').delete();
    await tester.pumpAndSettle();

    expect(_nameField, findsNothing);
    expect(find.text('Pan lactal'), findsNothing);

    await storeItem(
      harness.firestore,
      id: 'pan',
      name: 'Pan',
      addedAt: harness.clock.now(),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pan'), findsOneWidget);
    expect(_nameField, findsNothing);
  });
}
