import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_list/app.dart';
import 'package:market_list/core/providers/clock_provider.dart';
import 'package:market_list/core/providers/error_reporter_provider.dart';
import 'package:market_list/core/providers/firestore_provider.dart';

import 'recording_error_reporter.dart';
import 'test_clock.dart';

export 'recording_error_reporter.dart';
export 'test_clock.dart';

/// The fakes the app was pumped with, so tests can seed and inspect them.
class AppHarness {
  AppHarness({
    required this.firestore,
    required this.clock,
    required this.errorReporter,
  });

  final FakeFirebaseFirestore firestore;
  final TestClock clock;
  final RecordingErrorReporter errorReporter;
}

/// Pumps the real root app widget in a `ProviderScope` whose external
/// dependencies are all fakes, and settles it.
///
/// Pass a fake to seed it before the app starts; otherwise a fresh one is
/// created. Later tickets add more fakes here as their providers appear.
Future<AppHarness> pumpApp(
  WidgetTester tester, {
  FakeFirebaseFirestore? firestore,
  TestClock? clock,
  RecordingErrorReporter? errorReporter,
}) async {
  final harness = AppHarness(
    firestore: firestore ?? FakeFirebaseFirestore(),
    clock: clock ?? TestClock(),
    errorReporter: errorReporter ?? RecordingErrorReporter(),
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(harness.firestore),
        clockProvider.overrideWithValue(harness.clock),
        errorReporterProvider.overrideWithValue(harness.errorReporter),
      ],
      child: const MarketListApp(),
    ),
  );
  await tester.pumpAndSettle();

  return harness;
}
