import 'package:flutter_test/flutter_test.dart';
import 'package:market_list/features/settings/data/load_theme_preference_store.dart';
import 'package:market_list/features/settings/domain/theme_preference.dart';

import '../../helpers/fake_theme_preference_store.dart';
import '../../helpers/recording_error_reporter.dart';

void main() {
  late RecordingErrorReporter errorReporter;

  setUp(() => errorReporter = RecordingErrorReporter());

  test('gives the loaded store when loading works', () async {
    final loaded = FakeThemePreferenceStore(ThemePreference.dark);

    final store = await loadThemePreferenceStore(
      errorReporter,
      load: () async => loaded,
    );

    expect(store, same(loaded));
    expect(errorReporter.errors, isEmpty);
  });

  test('when loading fails, reports it as non-fatal and gives a store that '
      'follows the system mode', () async {
    final failure = StateError('corrupt preferences');

    final store = await loadThemePreferenceStore(
      errorReporter,
      load: () async => throw failure,
    );

    expect(errorReporter.errors.single.error, failure);
    expect(errorReporter.errors.single.fatal, isFalse);
    expect(store.read(), ThemePreference.system);
    await store.write(ThemePreference.dark);
    expect(store.read(), ThemePreference.system);
  });
}
