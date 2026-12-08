import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_list/app.dart';
import 'package:market_list/core/providers/auth_gateway_provider.dart';
import 'package:market_list/core/providers/clock_provider.dart';
import 'package:market_list/core/providers/error_reporter_provider.dart';
import 'package:market_list/core/providers/firestore_cache_provider.dart';
import 'package:market_list/core/providers/firestore_provider.dart';
import 'package:market_list/core/providers/sync_status_provider.dart';
import 'package:market_list/core/providers/theme_preference_store_provider.dart';

import 'fake_auth_gateway.dart';
import 'fake_firestore_cache.dart';
import 'fake_sync_status.dart';
import 'fake_theme_preference_store.dart';
import 'recording_error_reporter.dart';
import 'stored_items.dart';
import 'test_clock.dart';

export 'controllable_firestore.dart';
export 'fake_auth_gateway.dart';
export 'fake_firestore_cache.dart';
export 'fake_sync_status.dart';
export 'fake_theme_preference_store.dart';
export 'keyboard.dart';
export 'list_rows.dart';
export 'recording_error_reporter.dart';
export 'stored_items.dart';
export 'test_clock.dart';

/// The fakes the app was pumped with, so tests can seed and inspect them.
class AppHarness {
  AppHarness({
    required this.firestore,
    required this.authGateway,
    required this.clock,
    required this.errorReporter,
    required this.syncStatus,
    required this.firestoreCache,
    required this.themePreferenceStore,
  });

  final FakeFirebaseFirestore firestore;
  final FakeAuthGateway authGateway;
  final TestClock clock;
  final RecordingErrorReporter errorReporter;
  final FakeSyncStatus syncStatus;
  final FakeFirestoreCache firestoreCache;
  final FakeThemePreferenceStore themePreferenceStore;
}

/// Pumps the real root app widget in a `ProviderScope` whose external
/// dependencies are all fakes, and settles it (unless [settle] is false, to
/// check the very first frame).
///
/// Pass a fake to seed it before the app starts; otherwise a fresh one is
/// created, with [testUser] signed in, everything synced and no theme choice
/// stored. Later tickets add more fakes here as their providers appear.
Future<AppHarness> pumpApp(
  WidgetTester tester, {
  FakeFirebaseFirestore? firestore,
  FakeAuthGateway? authGateway,
  TestClock? clock,
  RecordingErrorReporter? errorReporter,
  FakeSyncStatus? syncStatus,
  FakeThemePreferenceStore? themePreferenceStore,
  bool settle = true,
}) async {
  authGateway ??= FakeAuthGateway();
  final harness = AppHarness(
    firestore: firestore ?? FakeFirebaseFirestore(),
    authGateway: authGateway,
    clock: clock ?? TestClock(),
    errorReporter: errorReporter ?? RecordingErrorReporter(),
    syncStatus: syncStatus ?? FakeSyncStatus(),
    firestoreCache: FakeFirestoreCache(authGateway),
    themePreferenceStore: themePreferenceStore ?? FakeThemePreferenceStore(),
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(harness.firestore),
        authGatewayProvider.overrideWithValue(harness.authGateway),
        clockProvider.overrideWithValue(harness.clock),
        errorReporterProvider.overrideWithValue(harness.errorReporter),
        syncStatusProvider.overrideWith((ref) => harness.syncStatus.stream),
        firestoreCacheProvider.overrideWithValue(harness.firestoreCache),
        themePreferenceStoreProvider.overrideWithValue(
          harness.themePreferenceStore,
        ),
      ],
      child: const MarketListApp(),
    ),
  );
  if (settle) await tester.pumpAndSettle();

  return harness;
}

/// Pumps the app (see [pumpApp]) with "Mi lista" holding, top to bottom, the
/// unchecked Items Huevos, Pan and Leche (shown as "Leche · 2"), and
/// the Checked Item Yerba, with IDs `huevos`, `pan`, `leche` and `yerba`.
Future<AppHarness> pumpAppWithSampleItems(WidgetTester tester) async {
  final clock = TestClock();
  final firestore = FakeFirebaseFirestore();
  DateTime minutesAgo(int minutes) =>
      clock.now().subtract(Duration(minutes: minutes));
  await storeItem(
    firestore,
    id: 'leche',
    name: 'Leche',
    quantity: 2,
    addedAt: minutesAgo(30),
  );
  await storeItem(firestore, id: 'pan', name: 'Pan', addedAt: minutesAgo(20));
  await storeItem(
    firestore,
    id: 'huevos',
    name: 'Huevos',
    addedAt: minutesAgo(10),
  );
  await storeItem(
    firestore,
    id: 'yerba',
    name: 'Yerba',
    addedAt: minutesAgo(40),
    checkedAt: minutesAgo(5),
  );
  return pumpApp(tester, firestore: firestore, clock: clock);
}
