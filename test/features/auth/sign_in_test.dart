import 'package:flutter_test/flutter_test.dart';
import 'package:market_list/features/auth/domain/app_user.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

final _signInButton = find.text('Continuar con Google');
final _menuButton = find.byTooltip('Menú');
const _failureMessage = 'No se pudo iniciar sesión. Probá de nuevo.';

/// Whether the List screen is showing, titled with the user's List.
Finder get _listScreen =>
    find.descendant(of: find.byType(AppBar), matching: find.text('Mi lista'));

Future<void> _openDrawer(WidgetTester tester) async {
  await tester.tap(_menuButton);
  await tester.pumpAndSettle();
}

void main() {
  group('launch screen', () {
    testWidgets('a signed-out user sees only the app name and the sign-in '
        'button', (tester) async {
      await pumpApp(tester, authGateway: FakeAuthGateway.signedOut());

      expect(find.text('Lista del super'), findsOneWidget);
      expect(_signInButton, findsOneWidget);
      expect(_listScreen, findsNothing);
      expect(_menuButton, findsNothing);
    });

    testWidgets('signing in with Google opens the List screen', (tester) async {
      final harness = await pumpApp(
        tester,
        authGateway: FakeAuthGateway.signedOut(),
      );

      await tester.tap(_signInButton);
      await tester.pumpAndSettle();

      expect(_listScreen, findsOneWidget);
      expect(_signInButton, findsNothing);
      expect(harness.authGateway.currentUser, testUser);
    });

    testWidgets('cancelling the account picker stays on the launch screen '
        'without an error', (tester) async {
      final authGateway = FakeAuthGateway.signedOut()
        ..signInOutcome = SignInOutcome.cancel;
      final harness = await pumpApp(tester, authGateway: authGateway);

      await tester.tap(_signInButton);
      await tester.pumpAndSettle();

      expect(_signInButton, findsOneWidget);
      expect(find.text(_failureMessage), findsNothing);
      expect(_listScreen, findsNothing);
      expect(harness.errorReporter.errors, isEmpty);
    });

    testWidgets('a failed sign-in shows an error and can be retried', (
      tester,
    ) async {
      final authGateway = FakeAuthGateway.signedOut()
        ..signInOutcome = SignInOutcome.failure;
      final harness = await pumpApp(tester, authGateway: authGateway);

      await tester.tap(_signInButton);
      await tester.pumpAndSettle();

      expect(find.text(_failureMessage), findsOneWidget);
      expect(_listScreen, findsNothing);
      expect(harness.errorReporter.errors.single.fatal, isFalse);

      authGateway.signInOutcome = SignInOutcome.success;
      await tester.tap(_signInButton);
      await tester.pumpAndSettle();

      expect(authGateway.signInCount, 2);
      expect(_listScreen, findsOneWidget);
      expect(find.text(_failureMessage), findsNothing);
    });
  });

  testWidgets('a returning user goes straight to the List screen, with a '
      'neutral loading state until auth resolves', (tester) async {
    await pumpApp(tester, settle: false);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(_signInButton, findsNothing);
    expect(_listScreen, findsNothing);

    await tester.pumpAndSettle();

    expect(_listScreen, findsOneWidget);
    expect(_signInButton, findsNothing);
  });

  group('drawer', () {
    testWidgets('shows the user\'s Google name and photo', (tester) async {
      await pumpApp(tester);

      await _openDrawer(tester);

      final drawer = find.byType(Drawer);
      expect(
        find.descendant(of: drawer, matching: find.text('Ana García')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: drawer,
          matching: find.image(NetworkImage(testUser.photoUrl!)),
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows the user\'s initials when they have no photo', (
      tester,
    ) async {
      const user = AppUser(uid: 'u2', displayName: 'juan pablo pérez');
      await pumpApp(tester, authGateway: FakeAuthGateway(user: user));

      await _openDrawer(tester);

      final drawer = find.byType(Drawer);
      expect(
        find.descendant(of: drawer, matching: find.text('JP')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: drawer, matching: find.byType(Image)),
        findsNothing,
      );
    });

    testWidgets('"Cerrar sesión" signs out and returns to the launch screen', (
      tester,
    ) async {
      final harness = await pumpApp(tester);

      await _openDrawer(tester);
      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();

      expect(harness.authGateway.signOutCount, 1);
      expect(harness.authGateway.currentUser, isNull);
      expect(_signInButton, findsOneWidget);
      expect(_listScreen, findsNothing);
    });
  });
}
