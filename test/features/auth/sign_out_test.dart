import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:market_list/features/auth/domain/app_user.dart';
import 'package:market_list/features/list/domain/sync_status.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

const _warning =
    'Tenés cambios sin sincronizar. Si cerrás sesión ahora, se van a perder.';

final _signInButton = find.text('Continuar con Google');
final _offlineIndicator = find.byTooltip('Sin sincronizar');
final _dialog = find.byType(AlertDialog);
final _signOutRow = find.widgetWithText(ListTile, 'Cerrar sesión');

/// Whether the List screen is showing, titled with the user's List.
Finder get _listScreen =>
    find.descendant(of: find.byType(AppBar), matching: find.text('Mi lista'));

/// Opens the drawer and taps "Cerrar sesión".
Future<void> _tapSignOut(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Menú'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Cerrar sesión'));
  await tester.pumpAndSettle();
}

/// Answers the unsynced-changes warning with "Cerrar sesión igual" or
/// "Cancelar".
Future<void> _answer(WidgetTester tester, {required bool signOut}) async {
  await tester.tap(
    find.descendant(
      of: _dialog,
      matching: find.text(signOut ? 'Cerrar sesión igual' : 'Cancelar'),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('with everything synced, "Cerrar sesión" signs out at once, '
      'clearing the local Firestore cache first, and returns to the launch '
      'screen', (tester) async {
    final harness = await pumpApp(tester);

    await _tapSignOut(tester);

    expect(_dialog, findsNothing);
    expect(harness.firestoreCache.clearedWhileSignedInAs, [testUser]);
    expect(harness.authGateway.signOutCount, 1);
    expect(harness.authGateway.currentUser, isNull);
    expect(_signInButton, findsOneWidget);
    expect(_listScreen, findsNothing);
  });

  group('with changes not synced, "Cerrar sesión"', () {
    testWidgets('warns that they will be lost', (tester) async {
      final harness = await pumpApp(
        tester,
        syncStatus: FakeSyncStatus(SyncStatus.pending),
      );

      await _tapSignOut(tester);

      expect(find.text(_warning), findsOneWidget);
      expect(
        find.descendant(of: _dialog, matching: find.text('Cancelar')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _dialog,
          matching: find.text('Cerrar sesión igual'),
        ),
        findsOneWidget,
      );
      expect(harness.firestoreCache.clearedWhileSignedInAs, isEmpty);
      expect(harness.authGateway.signOutCount, 0);
    });

    testWidgets('"Cancelar" keeps the user signed in with the changes '
        'still pending', (tester) async {
      final harness = await pumpAppWithSampleItems(tester);
      harness.syncStatus.status = SyncStatus.pending;
      await tester.pumpAndSettle();
      final before = await storedItems(harness.firestore);

      await _tapSignOut(tester);
      await _answer(tester, signOut: false);

      expect(_dialog, findsNothing);
      expect(harness.firestoreCache.clearedWhileSignedInAs, isEmpty);
      expect(harness.authGateway.signOutCount, 0);
      expect(harness.authGateway.currentUser, testUser);
      expect(await storedItems(harness.firestore), before);
      expect(_signInButton, findsNothing);
      expect(_listScreen, findsOneWidget);
      expect(_offlineIndicator, findsOneWidget);
      for (final row in ['Huevos', 'Pan', 'Leche · 2 litros', 'Yerba']) {
        expect(find.text(row), findsOneWidget);
      }
    });

    testWidgets('"Cerrar sesión igual" clears the local Firestore cache, '
        'then signs out', (tester) async {
      final harness = await pumpApp(
        tester,
        syncStatus: FakeSyncStatus(SyncStatus.pending),
      );

      await _tapSignOut(tester);
      await _answer(tester, signOut: true);

      expect(_dialog, findsNothing);
      expect(harness.firestoreCache.clearedWhileSignedInAs, [testUser]);
      expect(harness.authGateway.signOutCount, 1);
      expect(harness.authGateway.currentUser, isNull);
      expect(_signInButton, findsOneWidget);
      expect(_listScreen, findsNothing);
    });
  });

  testWidgets('when the local Firestore cache can\'t be cleared, the error '
      'is reported and the user is signed out all the same', (tester) async {
    final harness = await pumpApp(tester);
    final failure = StateError('terminate failed');
    harness.firestoreCache.error = failure;

    await _tapSignOut(tester);

    expect(harness.errorReporter.errors.single.error, failure);
    expect(harness.authGateway.signOutCount, 1);
    expect(_signInButton, findsOneWidget);
  });

  testWidgets('when signing out of Google fails, the user is signed out all '
      'the same, the original error is reported as non-fatal and nothing '
      'is shown', (tester) async {
    final harness = await pumpApp(tester);
    final failure = StateError('Google sign-out failed');
    harness.authGateway.signOutError = failure;

    await _tapSignOut(tester);

    final reported = harness.errorReporter.errors.single;
    expect(reported.error, same(failure));
    expect(reported.fatal, isFalse);
    expect(harness.authGateway.currentUser, isNull);
    expect(_signInButton, findsOneWidget);
    expect(
      find.text('No se pudo iniciar sesión. Probá de nuevo.'),
      findsNothing,
    );
    expect(find.byType(SnackBar), findsNothing);
    expect(_dialog, findsNothing);
  });

  testWidgets('while signing out, "Cerrar sesión" shows progress and ignores '
      'taps, so a double tap signs out once', (tester) async {
    final harness = await pumpApp(tester);
    final gate = harness.authGateway.signOutGate = Completer<void>();
    await tester.tap(find.byTooltip('Menú'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pump();

    expect(
      find.descendant(
        of: _signOutRow,
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Cerrar sesión'), warnIfMissed: false);
    await tester.pump();
    gate.complete();
    await tester.pumpAndSettle();

    expect(harness.firestoreCache.clearedWhileSignedInAs, [testUser]);
    expect(harness.authGateway.signOutCount, 1);
    expect(_signInButton, findsOneWidget);
  });

  testWidgets('after signing out, the next account signs in to its own '
      'List', (tester) async {
    final harness = await pumpAppWithSampleItems(tester);
    await _tapSignOut(tester);

    const other = AppUser(uid: 'other-user', displayName: 'Juan Pérez');
    harness.authGateway.googleAccount = other;
    await tester.tap(_signInButton);
    await tester.pumpAndSettle();

    expect(_listScreen, findsOneWidget);
    expect(find.text('Tu lista está vacía'), findsOneWidget);
    expect(find.text('Huevos'), findsNothing);
    expect(
      (await harness.firestore.doc('groups/other-user').get()).exists,
      isTrue,
    );
  });
}
