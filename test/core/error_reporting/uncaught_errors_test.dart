import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_list/core/error_reporting/uncaught_errors.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/recording_error_reporter.dart';

void main() {
  late RecordingErrorReporter errorReporter;
  late FlutterExceptionHandler? originalFlutterOnError;
  late ErrorCallback? originalPlatformOnError;

  setUp(() {
    errorReporter = RecordingErrorReporter();
    originalFlutterOnError = FlutterError.onError;
    originalPlatformOnError = PlatformDispatcher.instance.onError;
  });

  void restoreHandlers() {
    FlutterError.onError = originalFlutterOnError;
    PlatformDispatcher.instance.onError = originalPlatformOnError;
  }

  testWidgets('reports an error thrown while building a widget as fatal', (
    tester,
  ) async {
    final error = StateError('broken widget');
    try {
      reportUncaughtErrorsTo(errorReporter);
      await tester.pumpWidget(Builder(builder: (context) => throw error));
    } finally {
      restoreHandlers();
    }

    expect(errorReporter.errors, hasLength(1));
    expect(errorReporter.errors.single.error, same(error));
    expect(errorReporter.errors.single.stackTrace, isNotNull);
    expect(errorReporter.errors.single.fatal, isTrue);
  });

  test('reports an uncaught platform error as fatal and handles it', () {
    final error = StateError('uncaught async error');
    final stackTrace = StackTrace.current;
    final bool handled;
    try {
      reportUncaughtErrorsTo(errorReporter);
      handled = PlatformDispatcher.instance.onError!(error, stackTrace);
    } finally {
      restoreHandlers();
    }

    expect(handled, isTrue);
    expect(errorReporter.errors, [
      (error: error, stackTrace: stackTrace, fatal: true),
    ]);
  });
}
