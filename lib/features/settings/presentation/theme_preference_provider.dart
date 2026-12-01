import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/error_reporter_provider.dart';
import '../../../core/providers/theme_preference_store_provider.dart';
import '../domain/theme_preference.dart';

/// The user's [ThemePreference], starting from the one stored on this
/// device.
final themePreferenceProvider =
    NotifierProvider<ThemePreferenceNotifier, ThemePreference>(
      ThemePreferenceNotifier.new,
    );

class ThemePreferenceNotifier extends Notifier<ThemePreference> {
  @override
  ThemePreference build() => ref.read(themePreferenceStoreProvider).read();

  /// Switches the app to [preference] at once and stores it. Should storing
  /// fail, it is reported and the app keeps [preference] until it closes.
  Future<void> choose(ThemePreference preference) async {
    state = preference;
    try {
      await ref.read(themePreferenceStoreProvider).write(preference);
    } catch (error, stackTrace) {
      await ref.read(errorReporterProvider).recordError(error, stackTrace);
    }
  }
}

/// The [ThemeMode] the app runs in for a [ThemePreference].
extension ThemePreferenceMode on ThemePreference {
  ThemeMode get themeMode => switch (this) {
    ThemePreference.system => ThemeMode.system,
    ThemePreference.light => ThemeMode.light,
    ThemePreference.dark => ThemeMode.dark,
  };
}
