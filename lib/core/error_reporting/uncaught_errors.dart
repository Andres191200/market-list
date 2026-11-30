import 'dart:async';

import 'package:flutter/foundation.dart';

import 'error_reporter.dart';

/// Routes every uncaught error to [errorReporter] as fatal: errors caught by
/// the Flutter framework (`FlutterError.onError`) and uncaught asynchronous
/// errors (`PlatformDispatcher.onError`).
void reportUncaughtErrorsTo(ErrorReporter errorReporter) {
  FlutterError.onError = (details) {
    unawaited(
      errorReporter.recordError(details.exception, details.stack, fatal: true),
    );
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    unawaited(errorReporter.recordError(error, stackTrace, fatal: true));
    return true;
  };
}
