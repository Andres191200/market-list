import 'package:market_list/features/settings/domain/theme_preference.dart';
import 'package:market_list/features/settings/domain/theme_preference_store.dart';

/// A [ThemePreferenceStore] kept in memory, standing in for shared
/// preferences on the device, that can be made to fail.
///
/// Pumping the app again with the same store is like starting the app again
/// on the same device.
class FakeThemePreferenceStore implements ThemePreferenceStore {
  /// Starts with [stored] ([ThemePreference.system], i.e. nothing stored, by
  /// default).
  FakeThemePreferenceStore([this.stored = ThemePreference.system]);

  /// What is stored on the device.
  ThemePreference stored;

  /// When set, [write] throws it and stores nothing.
  Object? error;

  @override
  ThemePreference read() => stored;

  @override
  Future<void> write(ThemePreference preference) async {
    if (error case final error?) throw error;
    stored = preference;
  }
}
