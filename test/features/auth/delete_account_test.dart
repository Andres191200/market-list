import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_list/core/widgets/app_button.dart';
import 'package:market_list/features/auth/domain/auth_gateway.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

const _title = '¿Eliminar tu cuenta?';
const _body =
    'Se van a borrar tu lista y todos sus productos. No se puede deshacer.';
const _wrongAccount = 'Elegí la misma cuenta de Google con la que entraste.';
const _failed =
    'No se pudo eliminar la cuenta. Revisá tu conexión e intentá de nuevo.';

final _signInButton = find.text('Continuar con Google');
final _dialog = find.byType(AlertDialog);
final _deleteRow = find.widgetWithText(ListTile, 'Eliminar cuenta');
final _signOutRow = find.widgetWithText(ListTile, 'Cerrar sesión');

/// Whether the List screen is showing, titled with the user's List.
Finder get _listScreen =>
    find.descendant(of: find.byType(AppBar), matching: find.text('Mi lista'));

/// Pumps the app with the sample Items in "Mi lista", plus a second List of
/// the test user's with one Item, and another user's Personal Group, which
/// must survive.
Future<AppHarness> _pumpWithData(
  WidgetTester tester, {
  ControllableFirestore? firestore,
}) async {
  final clock = TestClock();
  final store = firestore ?? ControllableFirestore();
  await storeItem(store, id: 'leche', name: 'Leche', addedAt: clock.now());
  await storeItem(store, id: 'yerba', name: 'Yerba', addedAt: clock.now());
  await store.doc('groups/test-user/lists/second').set({
    'name': 'Otra lista',
    'createdAt': Timestamp.fromDate(clock.now()),
  });
  await store.doc('groups/test-user/lists/second/items/pan').set({
    'name': 'Pan',
  });
  await store.doc('groups/other-user').set({
    'memberIds': ['other-user'],
    'personal': true,
  });
  await store.doc('groups/other-user/lists/personal/items/arroz').set({
    'name': 'Arroz',
  });
  return pumpApp(tester, firestore: store, clock: clock);
}

/// Every document path of the test user's data that is still stored.
Future<List<String>> _storedUserData(AppHarness harness) async {
  final firestore = harness.firestore;
  final paths = <String>[];
  final group = firestore.doc('groups/test-user');
  if ((await group.get()).exists) paths.add(group.path);
  for (final list in (await group.collection('lists').get()).docs) {
    paths.add(list.reference.path);
    final items = await list.reference.collection('items').get();
    paths.addAll([for (final item in items.docs) item.reference.path]);
  }
  return paths;
}

Future<void> _expectOtherUserUntouched(AppHarness harness) async {
  expect(
    (await harness.firestore.doc('groups/other-user').get()).exists,
    isTrue,
  );
  expect(
    (await harness.firestore
            .doc('groups/other-user/lists/personal/items/arroz')
            .get())
        .exists,
    isTrue,
  );
}

/// Opens the drawer and taps "Eliminar cuenta".
Future<void> _tapDeleteAccount(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Menú'));
  await tester.pumpAndSettle();
  await tester.tap(_deleteRow);
  await tester.pumpAndSettle();
}

/// Taps the dialog's "Eliminar cuenta" or "Cancelar"; doesn't settle.
Future<void> _answer(WidgetTester tester, {required bool delete}) async {
  await tester.tap(
    find.descendant(
      of: _dialog,
      matching: find.text(delete ? 'Eliminar cuenta' : 'Cancelar'),
    ),
  );
}

/// Opens the drawer, taps "Eliminar cuenta", confirms and lets it run.
Future<void> _deleteAccount(WidgetTester tester) async {
  await _tapDeleteAccount(tester);
  await _answer(tester, delete: true);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the drawer shows "Eliminar cuenta" below "Cerrar sesión", '
      'with its icon in the error color', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Menú'));
    await tester.pumpAndSettle();

    expect(_deleteRow, findsOneWidget);
    expect(
      tester.getTopLeft(_deleteRow).dy,
      greaterThan(
        tester.getTopLeft(find.widgetWithText(ListTile, 'Cerrar sesión')).dy,
      ),
    );
    final icon = tester.widget<Icon>(
      find.descendant(of: _deleteRow, matching: find.byType(Icon)),
    );
    final context = tester.element(_deleteRow);
    expect(icon.icon, Icons.person_remove);
    expect(icon.color, Theme.of(context).colorScheme.error);
  });

  testWidgets('tapping it asks for confirmation with the shared buttons', (
    tester,
  ) async {
    final harness = await pumpApp(tester);

    await _tapDeleteAccount(tester);

    expect(find.text(_title), findsOneWidget);
    expect(find.text(_body), findsOneWidget);
    final cancel = tester.widget<AppButton>(
      find.ancestor(
        of: find.descendant(of: _dialog, matching: find.text('Cancelar')),
        matching: find.byType(AppButton),
      ),
    );
    final delete = tester.widget<AppButton>(
      find.ancestor(
        of: find.descendant(
          of: _dialog,
          matching: find.text('Eliminar cuenta'),
        ),
        matching: find.byType(AppButton),
      ),
    );
    expect(cancel.variant, AppButtonVariant.secondary);
    expect(delete.variant, AppButtonVariant.primary);
    expect(harness.authGateway.reauthenticateCount, 0);
  });

  testWidgets('"Cancelar" deletes nothing and shows nothing', (tester) async {
    final harness = await _pumpWithData(tester);
    final before = await _storedUserData(harness);

    await _tapDeleteAccount(tester);
    await _answer(tester, delete: false);
    await tester.pumpAndSettle();

    expect(_dialog, findsNothing);
    expect(harness.authGateway.reauthenticateCount, 0);
    expect(await _storedUserData(harness), before);
    expect(harness.authGateway.currentUser, testUser);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('dismissing the account picker deletes nothing and shows '
      'nothing', (tester) async {
    final harness = await _pumpWithData(tester);
    harness.authGateway.reauthenticateError =
        const ReauthenticationCancelledException();
    final before = await _storedUserData(harness);

    await _deleteAccount(tester);

    expect(harness.authGateway.reauthenticateCount, 1);
    expect(await _storedUserData(harness), before);
    expect(harness.authGateway.deletedUsers, isEmpty);
    expect(harness.authGateway.currentUser, testUser);
    expect(find.byType(SnackBar), findsNothing);
    expect(harness.errorReporter.errors, isEmpty);
  });

  testWidgets('picking another Google account deletes nothing and asks for '
      'the same account', (tester) async {
    final harness = await _pumpWithData(tester);
    harness.authGateway.reauthenticateError =
        const ReauthenticationWrongAccountException();
    final before = await _storedUserData(harness);

    await _deleteAccount(tester);

    expect(find.text(_wrongAccount), findsOneWidget);
    expect(await _storedUserData(harness), before);
    expect(harness.authGateway.deletedUsers, isEmpty);
    expect(harness.authGateway.currentUser, testUser);
    expect(harness.errorReporter.errors, isEmpty);
  });

  group('a failure before the data is deleted deletes nothing and shows the '
      'error', () {
    testWidgets('and reports it', (tester) async {
      final harness = await _pumpWithData(tester);
      final failure = ReauthenticationFailedException(StateError('boom'));
      harness.authGateway.reauthenticateError = failure;
      final before = await _storedUserData(harness);

      await _deleteAccount(tester);

      expect(find.text(_failed), findsOneWidget);
      expect(await _storedUserData(harness), before);
      expect(harness.authGateway.deletedUsers, isEmpty);
      expect(harness.authGateway.currentUser, testUser);
      final reported = harness.errorReporter.errors.single;
      expect(reported.error, same(failure));
      expect(reported.fatal, isFalse);
    });

    testWidgets('without reporting it when re-authenticating finds no '
        'connection', (tester) async {
      final harness = await _pumpWithData(tester);
      harness.authGateway.reauthenticateError = ReauthenticationFailedException(
        FirebaseAuthException(code: 'network-request-failed'),
      );
      final before = await _storedUserData(harness);

      await _deleteAccount(tester);

      expect(find.text(_failed), findsOneWidget);
      expect(await _storedUserData(harness), before);
      expect(harness.authGateway.deletedUsers, isEmpty);
      expect(harness.errorReporter.errors, isEmpty);
    });

    testWidgets('without reporting it when Firestore finds no connection', (
      tester,
    ) async {
      final firestore = ControllableFirestore();
      final harness = await _pumpWithData(tester, firestore: firestore);
      final before = await _storedUserData(harness);
      firestore.fail('groups/test-user', 'unavailable');

      await _deleteAccount(tester);

      firestore.heal('groups/test-user');
      expect(find.text(_failed), findsOneWidget);
      expect(await _storedUserData(harness), before);
      expect(harness.authGateway.deletedUsers, isEmpty);
      expect(harness.authGateway.currentUser, testUser);
      expect(harness.errorReporter.errors, isEmpty);
    });
  });

  testWidgets('confirming deletes every Item, every List and the Personal '
      'Group, then the user, then clears the cache and signs out, ending on '
      'the launch screen', (tester) async {
    final harness = await _pumpWithData(tester);
    final gate = harness.authGateway.deleteUserGate = Completer<void>();

    await _tapDeleteAccount(tester);
    await _answer(tester, delete: true);
    await tester.pump();
    await tester.pump();

    // The data is gone before the user is deleted.
    expect(harness.authGateway.reauthenticateCount, 1);
    expect(await _storedUserData(harness), isEmpty);
    expect(harness.authGateway.deletedUsers, isEmpty);
    expect(harness.firestoreCache.clearedWhileSignedInAs, isEmpty);
    expect(harness.authGateway.signOutCount, 0);

    gate.complete();
    await tester.pumpAndSettle();

    expect(harness.authGateway.deletedUsers, [testUser]);
    // Cleared once the user was deleted, i.e. signed out of Firebase.
    expect(harness.firestoreCache.clearedWhileSignedInAs, [null]);
    expect(harness.authGateway.signOutCount, 1);
    expect(_signInButton, findsOneWidget);
    expect(_listScreen, findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(harness.errorReporter.errors, isEmpty);
    await _expectOtherUserUntouched(harness);
  });

  testWidgets('signing in again with the same account starts from an empty '
      '"Mi lista"', (tester) async {
    final harness = await _pumpWithData(tester);
    await _deleteAccount(tester);

    await tester.tap(_signInButton);
    await tester.pumpAndSettle();

    expect(_listScreen, findsOneWidget);
    expect(find.text('Tu lista está vacía'), findsOneWidget);
    expect(await _storedUserData(harness), [
      'groups/test-user',
      'groups/test-user/lists/personal',
    ]);
  });

  testWidgets('when deleting the user fails after the data is gone, it shows '
      'the error and trying again finishes the deletion', (tester) async {
    final harness = await _pumpWithData(tester);
    final failure = DeleteUserFailedException(StateError('delete failed'));
    harness.authGateway.deleteUserError = failure;

    await _deleteAccount(tester);

    expect(find.text(_failed), findsOneWidget);
    expect(await _storedUserData(harness), isEmpty);
    expect(harness.authGateway.deletedUsers, isEmpty);
    expect(harness.authGateway.currentUser, testUser);
    expect(harness.errorReporter.errors.single.error, same(failure));

    harness.authGateway.deleteUserError = null;
    await tester.tap(_deleteRow);
    await tester.pumpAndSettle();
    await _answer(tester, delete: true);
    await tester.pumpAndSettle();

    expect(harness.authGateway.reauthenticateCount, 2);
    expect(harness.authGateway.deletedUsers, [testUser]);
    expect(harness.authGateway.signOutCount, 1);
    expect(_signInButton, findsOneWidget);
    expect(harness.errorReporter.errors, hasLength(1));
    await _expectOtherUserUntouched(harness);
  });

  testWidgets('while deleting, "Eliminar cuenta" shows progress and ignores '
      'taps, so a double tap deletes once', (tester) async {
    final harness = await _pumpWithData(tester);
    final gate = harness.authGateway.deleteUserGate = Completer<void>();

    await _tapDeleteAccount(tester);
    await _answer(tester, delete: true);
    await tester.pump();
    await tester.pump();

    expect(
      find.descendant(
        of: _deleteRow,
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _deleteRow, matching: find.byType(Icon)),
      findsNothing,
    );

    await tester.tap(_deleteRow, warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_dialog, findsNothing);

    gate.complete();
    await tester.pumpAndSettle();

    expect(harness.authGateway.reauthenticateCount, 1);
    expect(harness.authGateway.deletedUsers, [testUser]);
    expect(harness.authGateway.signOutCount, 1);
    expect(_signInButton, findsOneWidget);
  });

  testWidgets('while deleting, "Cerrar sesión" ignores taps too', (
    tester,
  ) async {
    final harness = await _pumpWithData(tester);
    final gate = harness.authGateway.deleteUserGate = Completer<void>();

    await _tapDeleteAccount(tester);
    await _answer(tester, delete: true);
    await tester.pump();
    await tester.pump();

    expect(tester.widget<ListTile>(_signOutRow).enabled, isFalse);
    await tester.tap(_signOutRow, warnIfMissed: false);
    await tester.pump();

    gate.complete();
    await tester.pumpAndSettle();

    // Only the deletion's own sign-out ran.
    expect(harness.authGateway.signOutCount, 1);
    expect(harness.authGateway.deletedUsers, [testUser]);
  });

  testWidgets('while signing out, "Eliminar cuenta" ignores taps', (
    tester,
  ) async {
    final harness = await pumpApp(tester);
    final gate = harness.authGateway.signOutGate = Completer<void>();
    await tester.tap(find.byTooltip('Menú'));
    await tester.pumpAndSettle();

    await tester.tap(_signOutRow);
    await tester.pump();

    expect(tester.widget<ListTile>(_deleteRow).enabled, isFalse);
    await tester.tap(_deleteRow, warnIfMissed: false);
    await tester.pump();
    expect(_dialog, findsNothing);

    gate.complete();
    await tester.pumpAndSettle();

    expect(harness.authGateway.reauthenticateCount, 0);
    expect(_signInButton, findsOneWidget);
  });
}
