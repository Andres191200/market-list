import 'package:market_list/core/error_reporting/error_reporter.dart';

/// One error reported to a [RecordingErrorReporter].
typedef ReportedError = ({Object error, StackTrace? stackTrace, bool fatal});

/// An [ErrorReporter] that keeps every reported error so tests can check
/// what was reported.
class RecordingErrorReporter implements ErrorReporter {
  final List<ReportedError> errors = [];

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    bool fatal = false,
  }) async {
    errors.add((error: error, stackTrace: stackTrace, fatal: fatal));
  }
}
