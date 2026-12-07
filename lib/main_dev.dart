import 'bootstrap.dart';
import 'core/error_reporting/console_error_reporter.dart';
import 'firebase_options_dev.dart';

/// Entry point of the `dev` flavor: `flutter run --flavor dev -t lib/main_dev.dart`.
///
/// Errors are only logged to the console; Crashlytics collection is also
/// disabled for this flavor in `android/app/build.gradle.kts`.
void main() => bootstrap(
  DefaultFirebaseOptions.currentPlatform,
  errorReporter: const ConsoleErrorReporter(),
);
