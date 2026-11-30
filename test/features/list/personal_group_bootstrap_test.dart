import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mock_exceptions/mock_exceptions.dart';

import '../../helpers/pump_app.dart';

const _groupPath = 'groups/test-user';
const _listPath = 'groups/test-user/lists/personal';

Finder _title(String name) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(name));

Future<void> _signIn(WidgetTester tester) async {
  await tester.tap(find.text('Continuar con Google'));
  await tester.pumpAndSettle();
}

Future<void> _signOut(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Menú'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Cerrar sesión'));
  await tester.pumpAndSettle();
}

/// Every Group and every List stored in [firestore], by path, with their
/// fields.
Future<Map<String, Map<String, dynamic>?>> _groupsAndLists(
  FakeFirebaseFirestore firestore,
) async {
  final groups = await firestore.collection('groups').get();
  final lists = await firestore.collectionGroup('lists').get();
  return {
    for (final document in [...groups.docs, ...lists.docs])
      document.reference.path: document.data(),
  };
}

/// Stores a Personal Group and its List, named "Lo del súper", as a
/// returning user has them.
Future<void> _seedStoredList(FakeFirebaseFirestore firestore) async {
  final createdAt = Timestamp.fromDate(DateTime(2025, 6, 1));
  await firestore.doc(_groupPath).set({
    'memberIds': ['test-user'],
    'personal': true,
    'createdAt': createdAt,
  });
  await firestore.doc(_listPath).set({
    'name': 'Lo del súper',
    'createdAt': createdAt,
  });
}

/// Matches the [GetOptions] of a read from [source].
Matcher _from(Source source) =>
    isA<GetOptions>().having((options) => options.source, 'source', source);

void main() {
  testWidgets('signing in creates the Personal Group and "Mi lista", and '
      'shows it', (tester) async {
    final harness = await pumpApp(
      tester,
      authGateway: FakeAuthGateway.signedOut(),
    );
    final signedInAt = Timestamp.fromDate(harness.clock.now());

    await _signIn(tester);

    expect(await _groupsAndLists(harness.firestore), {
      _groupPath: {
        'memberIds': ['test-user'],
        'personal': true,
        'createdAt': signedInAt,
      },
      _listPath: {'name': 'Mi lista', 'createdAt': signedInAt},
    });
    expect(_title('Mi lista'), findsOneWidget);
  });

  testWidgets('signing in again creates nothing new and changes nothing', (
    tester,
  ) async {
    final harness = await pumpApp(
      tester,
      authGateway: FakeAuthGateway.signedOut(),
    );
    await _signIn(tester);
    final afterFirstSignIn = await _groupsAndLists(harness.firestore);

    await _signOut(tester);
    harness.clock.advance(const Duration(days: 3));
    await _signIn(tester);

    expect(await _groupsAndLists(harness.firestore), afterFirstSignIn);
    expect(_title('Mi lista'), findsOneWidget);
  });

  testWidgets('the bootstrap runs again on every sign-in', (tester) async {
    final harness = await pumpApp(
      tester,
      authGateway: FakeAuthGateway.signedOut(),
    );
    await _signIn(tester);
    await _signOut(tester);
    await harness.firestore.doc(_listPath).delete();

    await _signIn(tester);

    expect(
      (await harness.firestore.doc(_listPath).get()).data()?['name'],
      'Mi lista',
    );
    expect(_title('Mi lista'), findsOneWidget);
  });

  testWidgets('a returning user sees a loading state until the bootstrap '
      'resolves, then their stored List unchanged', (tester) async {
    final firestore = ControllableFirestore();
    await _seedStoredList(firestore);
    final before = await _groupsAndLists(firestore);
    firestore.hold(_groupPath);

    await pumpApp(tester, firestore: firestore, settle: false);
    await tester.pump();
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);

    firestore.release(_groupPath);
    await tester.pumpAndSettle();

    expect(_title('Lo del súper'), findsOneWidget);
    expect(await _groupsAndLists(firestore), before);
  });

  testWidgets('a returning user\'s List opens from the cache without waiting '
      'for the server', (tester) async {
    final firestore = FakeFirebaseFirestore();
    await _seedStoredList(firestore);
    final before = await _groupsAndLists(firestore);
    for (final path in [_groupPath, _listPath]) {
      whenCalling(Invocation.method(#get, [_from(Source.server)]))
          .on(firestore.doc(path))
          .thenThrow(
            FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
          );
    }

    final harness = await pumpApp(tester, firestore: firestore);

    expect(_title('Lo del súper'), findsOneWidget);
    expect(await _groupsAndLists(firestore), before);
    expect(harness.errorReporter.errors, isEmpty);
  });

  testWidgets('signing in on a new device finds the List already on the '
      'server', (tester) async {
    final firestore = FakeFirebaseFirestore();
    await _seedStoredList(firestore);
    final before = await _groupsAndLists(firestore);
    for (final path in [_groupPath, _listPath]) {
      whenCalling(Invocation.method(#get, [_from(Source.cache)]))
          .on(firestore.doc(path))
          .thenThrow(
            FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
          );
    }

    await pumpApp(
      tester,
      firestore: firestore,
      authGateway: FakeAuthGateway.signedOut(),
    );
    await _signIn(tester);

    expect(_title('Lo del súper'), findsOneWidget);
    expect(await _groupsAndLists(firestore), before);
  });

  testWidgets('when the bootstrap fails the user can retry, and the failure is '
      'reported once', (tester) async {
    final firestore = ControllableFirestore();
    firestore.fail(_groupPath, 'permission-denied');

    final harness = await pumpApp(tester, firestore: firestore);

    expect(find.text('No se pudo cargar tu lista.'), findsOneWidget);
    expect(harness.errorReporter.errors, hasLength(1));
    expect(
      harness.errorReporter.errors.single.error,
      isA<FirebaseException>().having(
        (error) => error.code,
        'code',
        'permission-denied',
      ),
    );

    firestore.heal(_groupPath);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(_title('Mi lista'), findsOneWidget);
    expect(harness.errorReporter.errors, hasLength(1));
    expect((await firestore.doc(_listPath).get()).data()?['name'], 'Mi lista');
  });

  testWidgets('a Personal Group without its List gets "Mi lista" back', (
    tester,
  ) async {
    final firestore = FakeFirebaseFirestore();
    final groupCreatedAt = Timestamp.fromDate(DateTime(2025, 6, 1));
    await firestore.doc(_groupPath).set({
      'memberIds': ['test-user'],
      'personal': true,
      'createdAt': groupCreatedAt,
    });

    final harness = await pumpApp(tester, firestore: firestore);

    expect(await _groupsAndLists(firestore), {
      _groupPath: {
        'memberIds': ['test-user'],
        'personal': true,
        'createdAt': groupCreatedAt,
      },
      _listPath: {
        'name': 'Mi lista',
        'createdAt': Timestamp.fromDate(harness.clock.now()),
      },
    });
    expect(_title('Mi lista'), findsOneWidget);
  });

  testWidgets('signing in while Firestore is unreachable still creates and '
      'shows "Mi lista"', (tester) async {
    final firestore = FakeFirebaseFirestore();
    whenCalling(Invocation.method(#get, null))
        .on(firestore.doc(_groupPath))
        .thenThrow(
          FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
        );

    final harness = await pumpApp(
      tester,
      firestore: firestore,
      authGateway: FakeAuthGateway.signedOut(),
    );
    await _signIn(tester);

    // The Group's `get()` keeps failing, so read it from a dump instead.
    final group = (jsonDecode(firestore.dump()) as Map)['groups']['test-user'];
    expect(group['memberIds'], ['test-user']);
    expect(group['personal'], isTrue);
    expect(group['createdAt'], isNotNull);
    expect((await firestore.doc(_listPath).get()).data(), {
      'name': 'Mi lista',
      'createdAt': Timestamp.fromDate(harness.clock.now()),
    });
    expect(_title('Mi lista'), findsOneWidget);
    expect(harness.errorReporter.errors, isEmpty);
  });

  testWidgets('an empty List tells the user to tap "+"', (tester) async {
    await pumpApp(tester);

    expect(find.text('Tu lista está vacía'), findsOneWidget);
    expect(find.text('Tocá + para agregar lo que necesitás.'), findsOneWidget);
  });
}
