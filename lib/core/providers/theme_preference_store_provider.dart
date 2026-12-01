import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/domain/theme_preference_store.dart';

/// The [ThemePreferenceStore] the theme choice is read from and written to.
///
/// `bootstrap.dart` overrides it with the real store, loaded before the
/// first frame; tests override it with an in-memory fake.
final themePreferenceStoreProvider = Provider<ThemePreferenceStore>(
  (ref) => throw UnimplementedError(
    'themePreferenceStoreProvider is overridden by bootstrap',
  ),
);
