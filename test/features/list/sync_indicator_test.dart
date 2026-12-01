import 'package:flutter_test/flutter_test.dart';
import 'package:market_list/features/list/domain/sync_status.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

/// The crossed-out cloud in the app bar.
final _offlineIndicator = find.descendant(
  of: find.byType(AppBar),
  matching: find.byIcon(Icons.cloud_off),
);

void main() {
  testWidgets('the app bar shows no crossed-out cloud while everything is '
      'synced', (tester) async {
    await pumpAppWithSampleItems(tester);

    expect(_offlineIndicator, findsNothing);
  });

  testWidgets('the app bar shows a crossed-out cloud while changes are '
      'pending', (tester) async {
    await pumpApp(tester, syncStatus: FakeSyncStatus(SyncStatus.pending));

    expect(_offlineIndicator, findsOneWidget);
    expect(find.byTooltip('Sin sincronizar'), findsOneWidget);
  });

  testWidgets('the crossed-out cloud appears when changes become pending and '
      'goes away once they sync', (tester) async {
    final harness = await pumpAppWithSampleItems(tester);

    harness.syncStatus.status = SyncStatus.pending;
    await tester.pumpAndSettle();

    expect(_offlineIndicator, findsOneWidget);

    harness.syncStatus.status = SyncStatus.synced;
    await tester.pumpAndSettle();

    expect(_offlineIndicator, findsNothing);
  });
}
