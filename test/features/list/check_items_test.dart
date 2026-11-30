import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

const _leche = 'Leche · 2 litros';
const _rows = [_leche, 'Pan', 'Huevos', 'Yerba'];

/// Pumps the app with "Mi lista" holding, top to bottom, the unchecked
/// Items Huevos, Pan and "Leche · 2 litros", and the Checked Item Yerba.
Future<AppHarness> _pumpWithItems(WidgetTester tester) async {
  final clock = TestClock();
  final firestore = FakeFirebaseFirestore();
  DateTime minutesAgo(int minutes) =>
      clock.now().subtract(Duration(minutes: minutes));
  await storeItem(
    firestore,
    id: 'leche',
    name: 'Leche',
    quantity: '2 litros',
    addedAt: minutesAgo(30),
  );
  await storeItem(firestore, id: 'pan', name: 'Pan', addedAt: minutesAgo(20));
  await storeItem(
    firestore,
    id: 'huevos',
    name: 'Huevos',
    addedAt: minutesAgo(10),
  );
  await storeItem(
    firestore,
    id: 'yerba',
    name: 'Yerba',
    addedAt: minutesAgo(40),
    checkedAt: minutesAgo(5),
  );
  return pumpApp(tester, firestore: firestore, clock: clock);
}

Future<void> _tapCheckbox(WidgetTester tester, String text) async {
  await tester.tap(checkboxOf(text));
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

bool _shownChecked(WidgetTester tester, String text) =>
    tester.widget<Checkbox>(checkboxOf(text)).value!;

/// The style the name of the row showing [text] is drawn with.
TextStyle _nameStyle(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).textSpan!.style!;

void main() {
  for (final (how, tap) in [('checkbox', _tapCheckbox), ('text', _tapText)]) {
    testWidgets('tapping the $how checks the Item, stamping checkedAt from '
        'the Clock, and moves it to the top of the checked section', (
      tester,
    ) async {
      final harness = await _pumpWithItems(tester);
      final before = (await storedItems(harness.firestore))['pan']!;
      harness.clock.advance();

      await tap(tester, 'Pan');

      expect(_shownChecked(tester, 'Pan'), isTrue);
      expect(rowsInOrder(tester, _rows), ['Huevos', _leche, 'Pan', 'Yerba']);
      expect((await storedItems(harness.firestore))['pan'], {
        ...before,
        'checked': true,
        'checkedAt': Timestamp.fromDate(harness.clock.now()),
      });
    });

    testWidgets('tapping the $how of a Checked Item unchecks it, stamping '
        'uncheckedAt from the Clock, and moves it to the top of the unchecked '
        'section', (tester) async {
      final harness = await _pumpWithItems(tester);
      final before = (await storedItems(harness.firestore))['yerba']!;
      harness.clock.advance();

      await tap(tester, 'Yerba');

      expect(_shownChecked(tester, 'Yerba'), isFalse);
      expect(rowsInOrder(tester, _rows), ['Yerba', 'Huevos', 'Pan', _leche]);
      expect((await storedItems(harness.firestore))['yerba'], {
        ...before,
        'checked': false,
        'uncheckedAt': Timestamp.fromDate(harness.clock.now()),
      });
    });
  }

  testWidgets('Checked Items show below the unchecked ones, most recently '
      'checked first', (tester) async {
    final harness = await _pumpWithItems(tester);

    harness.clock.advance();
    await _tapCheckbox(tester, _leche);
    harness.clock.advance();
    await _tapText(tester, 'Huevos');

    expect(rowsInOrder(tester, _rows), ['Pan', 'Huevos', _leche, 'Yerba']);

    harness.clock.advance();
    await _tapText(tester, 'Pan');

    expect(rowsInOrder(tester, _rows), ['Pan', 'Huevos', _leche, 'Yerba']);
    final stored = await storedItems(harness.firestore);
    expect([
      for (final item in stored.values) item['checked'],
    ], everyElement(isTrue));
  });

  testWidgets('an Item checked and unchecked again goes back to the top of '
      'the unchecked section', (tester) async {
    final harness = await _pumpWithItems(tester);

    harness.clock.advance();
    await _tapCheckbox(tester, _leche);
    harness.clock.advance();
    await _tapCheckbox(tester, _leche);

    expect(_shownChecked(tester, _leche), isFalse);
    expect(rowsInOrder(tester, _rows), [_leche, 'Huevos', 'Pan', 'Yerba']);
  });

  for (final brightness in Brightness.values) {
    testWidgets('in ${brightness.name} mode, a Checked Item is struck through '
        "in the theme's error color", (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _pumpWithItems(tester);
      final theme = Theme.of(tester.element(find.text('Pan')));
      expect(theme.brightness, brightness);

      expect(
        _nameStyle(tester, 'Yerba').decoration,
        TextDecoration.lineThrough,
      );
      expect(
        _nameStyle(tester, 'Yerba').decorationColor,
        theme.colorScheme.error,
      );
      expect(
        _nameStyle(tester, 'Pan').decoration,
        isNot(TextDecoration.lineThrough),
      );

      await _tapCheckbox(tester, 'Pan');

      expect(_nameStyle(tester, 'Pan').decoration, TextDecoration.lineThrough);
      expect(
        _nameStyle(tester, 'Pan').decorationColor,
        theme.colorScheme.error,
      );
    });
  }
}
