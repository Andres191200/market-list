import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../error_reporting/error_reporter.dart';

/// The [ErrorReporter] every error report goes through.
///
/// Each flavor's entry point overrides it with its own implementation (see
/// `bootstrap.dart`); tests override it with a recording fake.
final errorReporterProvider = Provider<ErrorReporter>(
  (ref) => throw UnimplementedError(
    'errorReporterProvider is overridden by the flavor entry point',
  ),
);
