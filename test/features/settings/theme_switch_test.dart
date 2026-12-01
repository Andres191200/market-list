import 'package:flutter_test/flutter_test.dart';
import 'package:market_list/features/settings/domain/theme_preference.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

/// Sets the phone's light/dark mode for the rest of the test.
void _setSystemMode(WidgetTester tester, Brightness brightness) {
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
}

/// The light/dark mode the app is shown in.
Brightness _shownMode(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

/// Opens the drawer.
Future<void> _openDrawer(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Menú'));
  await tester.pumpAndSettle();
}

/// Whether the drawer's light/dark switch is on, i.e. shows dark mode.
bool _switchShowsDark(WidgetTester tester) =>
    tester.widget<Switch>(find.byType(Switch)).value;

/// Toggles the drawer's light/dark switch, with the drawer open.
Future<void> _toggleSwitch(WidgetTester tester) async {
  await tester.tap(find.text('Modo oscuro'));
  await tester.pumpAndSettle();
}

/// Closes the app and starts it again on the same device, keeping what
/// [store] holds.
Future<void> _restart(
  WidgetTester tester,
  FakeThemePreferenceStore store,
) async {
  await tester.pumpWidget(const SizedBox());
  await pumpApp(tester, themePreferenceStore: store);
}

void main() {
  group('with no stored choice', () {
    for (final mode in Brightness.values) {
      testWidgets('the app follows the system ${mode.name} mode and the '
          'switch shows it', (tester) async {
        _setSystemMode(tester, mode);

        final harness = await pumpApp(tester);
        await _openDrawer(tester);

        expect(_shownMode(tester), mode);
        expect(_switchShowsDark(tester), mode == Brightness.dark);
        expect(harness.themePreferenceStore.stored, ThemePreference.system);
      });
    }

    testWidgets('the app keeps following the system mode when it '
        'changes', (tester) async {
      _setSystemMode(tester, Brightness.light);
      await pumpApp(tester);

      _setSystemMode(tester, Brightness.dark);
      await tester.pumpAndSettle();
      await _openDrawer(tester);

      expect(_shownMode(tester), Brightness.dark);
      expect(_switchShowsDark(tester), isTrue);

      _setSystemMode(tester, Brightness.light);
      await tester.pumpAndSettle();

      expect(_shownMode(tester), Brightness.light);
      expect(_switchShowsDark(tester), isFalse);
    });
  });

  testWidgets('toggling the switch changes the theme and stores the '
      'choice', (tester) async {
    _setSystemMode(tester, Brightness.light);
    final harness = await pumpApp(tester);
    await _openDrawer(tester);

    await _toggleSwitch(tester);

    expect(_shownMode(tester), Brightness.dark);
    expect(_switchShowsDark(tester), isTrue);
    expect(harness.themePreferenceStore.stored, ThemePreference.dark);

    await _toggleSwitch(tester);

    expect(_shownMode(tester), Brightness.light);
    expect(_switchShowsDark(tester), isFalse);
    expect(harness.themePreferenceStore.stored, ThemePreference.light);
  });

  testWidgets('toggling the switch from the system dark mode stores '
      'light', (tester) async {
    _setSystemMode(tester, Brightness.dark);
    final harness = await pumpApp(tester);
    await _openDrawer(tester);

    await _toggleSwitch(tester);

    expect(_shownMode(tester), Brightness.light);
    expect(harness.themePreferenceStore.stored, ThemePreference.light);
  });

  testWidgets('once chosen, the theme no longer follows the system '
      'mode', (tester) async {
    _setSystemMode(tester, Brightness.light);
    await pumpApp(tester);
    await _openDrawer(tester);
    await _toggleSwitch(tester);

    _setSystemMode(tester, Brightness.dark);
    await tester.pumpAndSettle();
    _setSystemMode(tester, Brightness.light);
    await tester.pumpAndSettle();

    expect(_shownMode(tester), Brightness.dark);
    expect(_switchShowsDark(tester), isTrue);
  });

  for (final (choice, systemMode, shown) in [
    (ThemePreference.dark, Brightness.light, Brightness.dark),
    (ThemePreference.light, Brightness.dark, Brightness.light),
  ]) {
    testWidgets('a stored ${choice.name} choice is applied from the first '
        'frame, over the system ${systemMode.name} mode', (tester) async {
      _setSystemMode(tester, systemMode);

      await pumpApp(
        tester,
        themePreferenceStore: FakeThemePreferenceStore(choice),
        settle: false,
      );

      expect(_shownMode(tester), shown);

      await tester.pumpAndSettle();
      await _openDrawer(tester);

      expect(_shownMode(tester), shown);
      expect(_switchShowsDark(tester), shown == Brightness.dark);
    });
  }

  testWidgets('the choice made is applied on the next start', (tester) async {
    _setSystemMode(tester, Brightness.light);
    final harness = await pumpApp(tester);
    await _openDrawer(tester);
    await _toggleSwitch(tester);

    await _restart(tester, harness.themePreferenceStore);

    expect(_shownMode(tester), Brightness.dark);
    await _openDrawer(tester);
    expect(_switchShowsDark(tester), isTrue);
  });

  testWidgets('when the choice can\'t be stored, the error is reported and '
      'the theme changes all the same', (tester) async {
    _setSystemMode(tester, Brightness.light);
    final harness = await pumpApp(tester);
    final failure = StateError('write failed');
    harness.themePreferenceStore.error = failure;
    await _openDrawer(tester);

    await _toggleSwitch(tester);

    expect(harness.errorReporter.errors.single.error, failure);
    expect(_shownMode(tester), Brightness.dark);
    expect(harness.themePreferenceStore.stored, ThemePreference.system);
  });
}
