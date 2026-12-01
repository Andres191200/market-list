import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/error_reporting/error_reporter.dart';
import 'core/error_reporting/uncaught_errors.dart';
import 'core/providers/error_reporter_provider.dart';
import 'core/providers/theme_preference_store_provider.dart';
import 'features/settings/data/load_theme_preference_store.dart';

/// Shared startup for every flavor: each `main_<flavor>.dart` passes the
/// Firebase options of its own Firebase project and its [ErrorReporter].
///
/// The theme choice is loaded before the first frame, so the app never shows
/// the other theme while starting; should loading it fail, the app starts
/// following the phone's mode (see [loadThemePreferenceStore]).
Future<void> bootstrap(
  FirebaseOptions firebaseOptions, {
  required ErrorReporter errorReporter,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  reportUncaughtErrorsTo(errorReporter);
  final themePreferenceStore = await loadThemePreferenceStore(errorReporter);
  runApp(
    ProviderScope(
      overrides: [
        errorReporterProvider.overrideWithValue(errorReporter),
        themePreferenceStoreProvider.overrideWithValue(themePreferenceStore),
      ],
      child: const MarketListApp(),
    ),
  );
}
