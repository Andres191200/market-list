import 'bootstrap.dart';
import 'core/error_reporting/crashlytics_error_reporter.dart';
import 'firebase_options_prod.dart';

/// Entry point of the `prod` flavor: `flutter run --flavor prod -t lib/main_prod.dart`.
void main() => bootstrap(
  DefaultFirebaseOptions.currentPlatform,
  errorReporter: const CrashlyticsErrorReporter(),
);
