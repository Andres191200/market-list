import 'package:flutter/foundation.dart';

import 'error_reporter.dart';

/// Logs errors to the console instead of sending them anywhere; used by
/// `dev` builds so development noise never reaches a crash reporting service.
class ConsoleErrorReporter implements ErrorReporter {
  const ConsoleErrorReporter();

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    bool fatal = false,
  }) async {
    debugPrint('${fatal ? 'Fatal error' : 'Error'}: $error');
    if (stackTrace != null) debugPrintStack(stackTrace: stackTrace);
  }
}
