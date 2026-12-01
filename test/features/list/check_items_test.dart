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

/// The rows [texts] in the order a screen reader reads them.
List<String> _rowsInReadingOrder(WidgetTester tester, List<String> texts) => [
  for (final node in tester.semantics.simulatedAccessibilityTraversal())
    // A row's checkbox and text are merged into one node.
    if (node.getSemanticsData().label case final label
        when texts.contains(label))
      label,
];

/// The styles each part of the row showing [text] (the name and, if any,
/// the quantity) is drawn with, each including what it inherits.
List<TextStyle> _textStyles(WidgetTester tester, String text) {
  final styles = <TextStyle>[];
  void collect(InlineSpan span, TextStyle inherited) {
    final style = inherited.merge(span.style);
    styles.add(style);
    if (span is TextSpan) {
      for (final child in span.children ?? const <InlineSpan>[]) {
        collect(child, style);
      }
    }
  }

  collect(tester.widget<Text>(find.text(text)).textSpan!, const TextStyle());
  return styles;
}

/// Expects every part of the row showing [text] to be struck through in
/// [color].
void _expectStruckThrough(WidgetTester tester, String text, Color color) {
  for (final style in _textStyles(tester, text)) {
    expect(style.decoration, TextDecoration.lineThrough);
    expect(style.decorationColor, color);
  }
}

/// Expects no part of the row showing [text] to be struck through.
void _expectNotStruckThrough(WidgetTester tester, String text) {
  for (final style in _textStyles(tester, text)) {
    expect(style.decoration, isNot(TextDecoration.lineThrough));
  }
}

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

  testWidgets('a screen reader reads the rows in the order they show after '
      'checking and unchecking', (tester) async {
    final harness = await _pumpWithItems(tester);

    harness.clock.advance();
    await _tapCheckbox(tester, 'Huevos');

    expect(rowsInOrder(tester, _rows), ['Pan', _leche, 'Huevos', 'Yerba']);
    expect(_rowsInReadingOrder(tester, _rows), [
      'Pan',
      _leche,
      'Huevos',
      'Yerba',
    ]);

    harness.clock.advance();
    await _tapText(tester, 'Yerba');

    expect(rowsInOrder(tester, _rows), ['Yerba', 'Pan', _leche, 'Huevos']);
    expect(_rowsInReadingOrder(tester, _rows), [
      'Yerba',
      'Pan',
      _leche,
      'Huevos',
    ]);
  });

  testWidgets('several changes synced from another device at once, and more '
      'while the List is still animating, end in the right order', (
    tester,
  ) async {
    final harness = await _pumpWithItems(tester);
    final items = harness.firestore.collection(testItemsPath);
    DateTime later(int minutes) =>
        harness.clock.now().add(Duration(minutes: minutes));

    final batch = harness.firestore.batch()
      ..update(items.doc('pan'), {
        'checked': true,
        'checkedAt': Timestamp.fromDate(later(1)),
      })
      ..update(items.doc('yerba'), {
        'checked': false,
        'uncheckedAt': Timestamp.fromDate(later(1)),
      })
      ..delete(items.doc('huevos'));
    await batch.commit();
    await storeItem(
      harness.firestore,
      id: 'arroz',
      name: 'Arroz',
      addedAt: later(2),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await items.doc('pan').update({
      'checked': false,
      'uncheckedAt': Timestamp.fromDate(later(3)),
    });
    await items.doc('leche').update({
      'checked': true,
      'checkedAt': Timestamp.fromDate(later(3)),
    });
    await tester.pumpAndSettle();

    const rows = ['Arroz', 'Pan', 'Yerba', _leche];
    expect(find.text('Huevos'), findsNothing);
    expect(rowsInOrder(tester, rows), ['Pan', 'Arroz', 'Yerba', _leche]);
    expect(_rowsInReadingOrder(tester, rows), [
      'Pan',
      'Arroz',
      'Yerba',
      _leche,
    ]);
    expect(_shownChecked(tester, _leche), isTrue);
    expect(_shownChecked(tester, 'Pan'), isFalse);
  });

  for (final brightness in Brightness.values) {
    testWidgets('in ${brightness.name} mode, a Checked Item is struck through '
        "(name and quantity) in the theme's error color", (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _pumpWithItems(tester);
      final theme = Theme.of(tester.element(find.text('Pan')));
      expect(theme.brightness, brightness);

      final error = theme.colorScheme.error;
      _expectStruckThrough(tester, 'Yerba', error);
      _expectNotStruckThrough(tester, 'Pan');
      _expectNotStruckThrough(tester, _leche);
      expect(_textStyles(tester, _leche), hasLength(2));

      await _tapCheckbox(tester, 'Pan');
      await _tapCheckbox(tester, _leche);

      _expectStruckThrough(tester, 'Pan', error);
      _expectStruckThrough(tester, _leche, error);
    });
  }
}
