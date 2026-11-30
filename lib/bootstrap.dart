import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/error_reporting/error_reporter.dart';
import 'core/error_reporting/uncaught_errors.dart';
import 'core/providers/error_reporter_provider.dart';

/// Shared startup for every flavor: each `main_<flavor>.dart` passes the
/// Firebase options of its own Firebase project and its [ErrorReporter].
Future<void> bootstrap(
  FirebaseOptions firebaseOptions, {
  required ErrorReporter errorReporter,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  reportUncaughtErrorsTo(errorReporter);
  runApp(
    ProviderScope(
      overrides: [errorReporterProvider.overrideWithValue(errorReporter)],
      child: const MarketListApp(),
    ),
  );
}
