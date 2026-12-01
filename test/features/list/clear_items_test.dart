import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

const _leche = 'Leche · 2 litros';
const _listPath = 'groups/test-user/lists/personal';

final _checkedHeader = find.text('Comprados');
final _clearChecked = find.text('Limpiar comprados');
final _confirmation = find.byType(AlertDialog);
final _emptyState = find.text('Tu lista está vacía');

Future<void> _tapCheckbox(WidgetTester tester, String text) async {
  await tester.tap(checkboxOf(text));
  await tester.pumpAndSettle();
}

/// Taps "Limpiar comprados" in the checked section's header.
Future<void> _tapClearChecked(WidgetTester tester) async {
  await tester.tap(_clearChecked);
  await tester.pumpAndSettle();
}

/// Taps "Limpiar lista" in the app bar's ⋮ menu.
Future<void> _tapClearList(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Más opciones'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Limpiar lista'));
  await tester.pumpAndSettle();
}

/// Answers the confirmation modal with "Limpiar" or "Cancelar".
Future<void> _answer(WidgetTester tester, {required bool confirm}) async {
  await tester.tap(
    find.descendant(
      of: _confirmation,
      matching: find.text(confirm ? 'Limpiar' : 'Cancelar'),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Clear checked', () {
    testWidgets('the checked section shows its header with "Limpiar '
        'comprados" when there are Checked Items', (tester) async {
      await pumpAppWithSampleItems(tester);

      expect(_checkedHeader, findsOneWidget);
      expect(_clearChecked, findsOneWidget);
      expect(rowsInOrder(tester, ['Huevos', 'Comprados', 'Yerba']), [
        'Huevos',
        'Comprados',
        'Yerba',
      ]);
    });

    testWidgets('the header and "Limpiar comprados" hide when no Item is '
        'checked, and come back when one is', (tester) async {
      await pumpAppWithSampleItems(tester);

      await _tapCheckbox(tester, 'Yerba');

      expect(_checkedHeader, findsNothing);
      expect(_clearChecked, findsNothing);

      await _tapCheckbox(tester, 'Pan');

      expect(_checkedHeader, findsOneWidget);
      expect(_clearChecked, findsOneWidget);
    });

    testWidgets('an empty List shows no header', (tester) async {
      await pumpApp(tester);

      expect(_emptyState, findsOneWidget);
      expect(_checkedHeader, findsNothing);
      expect(_clearChecked, findsNothing);
    });

    testWidgets('"Limpiar comprados" asks first; "Cancelar" removes nothing', (
      tester,
    ) async {
      final harness = await pumpAppWithSampleItems(tester);
      final before = await storedItems(harness.firestore);

      await _tapClearChecked(tester);

      expect(find.text('¿Limpiar comprados?'), findsOneWidget);

      await _answer(tester, confirm: false);

      expect(_confirmation, findsNothing);
      expect(await storedItems(harness.firestore), before);
      for (final row in ['Huevos', 'Pan', _leche, 'Yerba']) {
        expect(find.text(row), findsOneWidget);
      }
      expect(_clearChecked, findsOneWidget);
    });

    testWidgets('confirming removes every Checked Item and only them', (
      tester,
    ) async {
      final harness = await pumpAppWithSampleItems(tester);
      await _tapCheckbox(tester, 'Pan');
      final before = await storedItems(harness.firestore);

      await _tapClearChecked(tester);
      await _answer(tester, confirm: true);

      expect(_confirmation, findsNothing);
      expect(await storedItems(harness.firestore), {
        'huevos': before['huevos'],
        'leche': before['leche'],
      });
      expect(rowsInOrder(tester, ['Huevos', _leche]), ['Huevos', _leche]);
      expect(find.text('Pan'), findsNothing);
      expect(find.text('Yerba'), findsNothing);
      expect(_checkedHeader, findsNothing);
      expect(_clearChecked, findsNothing);
    });
  });

  group('Clear list', () {
    testWidgets('"Limpiar lista" asks first; "Cancelar" removes nothing', (
      tester,
    ) async {
      final harness = await pumpAppWithSampleItems(tester);
      final before = await storedItems(harness.firestore);

      await _tapClearList(tester);

      expect(find.text('¿Limpiar lista?'), findsOneWidget);

      await _answer(tester, confirm: false);

      expect(_confirmation, findsNothing);
      expect(await storedItems(harness.firestore), before);
      for (final row in ['Huevos', 'Pan', _leche, 'Yerba']) {
        expect(find.text(row), findsOneWidget);
      }
    });

    testWidgets('confirming removes every Item, checked or not, and keeps the '
        'List, showing the empty state', (tester) async {
      final harness = await pumpAppWithSampleItems(tester);
      final list = (await harness.firestore.doc(_listPath).get()).data();

      await _tapClearList(tester);
      await _answer(tester, confirm: true);

      expect(_confirmation, findsNothing);
      expect(await storedItems(harness.firestore), isEmpty);
      expect((await harness.firestore.doc(_listPath).get()).data(), list);
      expect(_emptyState, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Mi lista'),
        ),
        findsOneWidget,
      );
      for (final row in ['Huevos', 'Pan', _leche, 'Yerba']) {
        expect(find.text(row), findsNothing);
      }
      expect(_checkedHeader, findsNothing);
    });
  });

  for (final (name, clear) in [
    ('Clear checked', _tapClearChecked),
    ('Clear list', _tapClearList),
  ]) {
    testWidgets('confirming $name takes away a pending undo snackbar, so the '
        'deleted Item stays deleted', (tester) async {
      final harness = await pumpAppWithSampleItems(tester);
      await tester.tap(trashOf('Yerba'));
      await tester.pumpAndSettle();
      await _tapCheckbox(tester, 'Pan');

      await clear(tester);
      await _answer(tester, confirm: true);

      expect(find.text('Yerba eliminado'), findsNothing);
      expect(find.text('Deshacer'), findsNothing);
      expect(
        (await storedItems(harness.firestore)).keys,
        isNot(contains('yerba')),
      );
    });

    testWidgets('cancelling $name leaves a pending undo snackbar', (
      tester,
    ) async {
      await pumpAppWithSampleItems(tester);
      await tester.tap(trashOf('Pan'));
      await tester.pumpAndSettle();
      await _tapCheckbox(tester, 'Huevos');

      await clear(tester);
      await _answer(tester, confirm: false);

      expect(find.text('Pan eliminado'), findsOneWidget);
      expect(find.text('Deshacer'), findsOneWidget);
    });
  }
}
