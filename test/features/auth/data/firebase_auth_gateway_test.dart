import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:market_list/features/auth/data/firebase_auth_gateway.dart';
import 'package:market_list/features/auth/domain/auth_gateway.dart';

/// A [GoogleSignIn] whose initialization and sign-out can be made to fail.
class _FakeGoogleSignIn implements GoogleSignIn {
  /// Errors the next [initialize] calls throw, in order; once empty,
  /// initializing succeeds.
  final List<Object> initializeErrors = [];

  /// When set, [signOut] throws it.
  Object? signOutError;

  int initializeCount = 0;
  int signOutCount = 0;

  @override
  Future<void> initialize({
    String? clientId,
    String? serverClientId,
    String? nonce,
    String? hostedDomain,
  }) async {
    initializeCount++;
    if (initializeErrors.isNotEmpty) throw initializeErrors.removeAt(0);
  }

  /// When set, [authenticate] throws it.
  Object? authenticateError;

  @override
  Future<GoogleSignInAccount> authenticate({
    List<String> scopeHint = const [],
  }) async {
    if (authenticateError case final error?) throw error;
    return _FakeGoogleSignInAccount();
  }

  @override
  Future<void> signOut() async {
    signOutCount++;
    if (signOutError case final error?) throw error;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGoogleSignInAccount implements GoogleSignInAccount {
  @override
  GoogleSignInAuthentication get authentication =>
      const GoogleSignInAuthentication(idToken: 'google-id-token');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A [FirebaseAuth] that records sign-ins and sign-outs, with a signed-in
/// [currentUser].
class _FakeFirebaseAuth implements FirebaseAuth {
  int signInCount = 0;
  int signOutCount = 0;

  @override
  _FakeUser? currentUser = _FakeUser();

  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) async {
    signInCount++;
    return _FakeUserCredential();
  }

  @override
  Future<void> signOut() async => signOutCount++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A Firebase [User] whose re-authentication and deletion can be made to
/// fail.
class _FakeUser implements User {
  Object? reauthenticateError;
  Object? deleteError;
  int reauthenticateCount = 0;
  int deleteCount = 0;

  @override
  Future<UserCredential> reauthenticateWithCredential(
    AuthCredential credential,
  ) async {
    reauthenticateCount++;
    if (reauthenticateError case final error?) throw error;
    return _FakeUserCredential();
  }

  @override
  Future<void> delete() async {
    deleteCount++;
    if (deleteError case final error?) throw error;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUserCredential implements UserCredential {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeGoogleSignIn googleSignIn;
  late _FakeFirebaseAuth firebaseAuth;
  late FirebaseAuthGateway gateway;

  setUp(() {
    googleSignIn = _FakeGoogleSignIn();
    firebaseAuth = _FakeFirebaseAuth();
    gateway = FirebaseAuthGateway(
      firebaseAuth: firebaseAuth,
      googleSignIn: googleSignIn,
    );
  });

  group('Google Sign-In initialization', () {
    test(
      'happens once, however many times the user signs in and out',
      () async {
        await gateway.signInWithGoogle();
        await gateway.signOut();
        await gateway.signInWithGoogle();

        expect(googleSignIn.initializeCount, 1);
        expect(firebaseAuth.signInCount, 2);
      },
    );

    test('when it fails, the sign-in fails and the next sign-in initializes '
        'again and can succeed', () async {
      googleSignIn.initializeErrors.add(StateError('no network'));

      await expectLater(
        gateway.signInWithGoogle(),
        throwsA(isA<SignInFailedException>()),
      );
      expect(firebaseAuth.signInCount, 0);

      await gateway.signInWithGoogle();

      expect(googleSignIn.initializeCount, 2);
      expect(firebaseAuth.signInCount, 1);
    });
  });

  test('when signing out of Google fails, Firebase is signed out first and '
      'the original error is thrown', () async {
    await gateway.signInWithGoogle();
    final failure = StateError('Google sign-out failed');
    googleSignIn.signOutError = failure;

    await expectLater(gateway.signOut(), throwsA(same(failure)));

    expect(firebaseAuth.signOutCount, 1);
    expect(googleSignIn.signOutCount, 1);
  });

  group('re-authentication', () {
    test(
      're-authenticates the signed-in user with the picked account',
      () async {
        await gateway.reauthenticateWithGoogle();

        expect(firebaseAuth.currentUser!.reauthenticateCount, 1);
      },
    );

    test('dismissing the account picker throws a cancellation', () async {
      googleSignIn.authenticateError = const GoogleSignInException(
        code: GoogleSignInExceptionCode.canceled,
      );

      await expectLater(
        gateway.reauthenticateWithGoogle(),
        throwsA(isA<ReauthenticationCancelledException>()),
      );
      expect(firebaseAuth.currentUser!.reauthenticateCount, 0);
    });

    for (final code in ['user-mismatch', 'user-not-found']) {
      test('Firebase\'s $code means another account was picked', () async {
        firebaseAuth.currentUser!.reauthenticateError = FirebaseAuthException(
          code: code,
        );

        await expectLater(
          gateway.reauthenticateWithGoogle(),
          throwsA(isA<ReauthenticationWrongAccountException>()),
        );
      });
    }

    test('any other failure is wrapped with its cause', () async {
      final failure = FirebaseAuthException(code: 'network-request-failed');
      firebaseAuth.currentUser!.reauthenticateError = failure;

      await expectLater(
        gateway.reauthenticateWithGoogle(),
        throwsA(
          isA<ReauthenticationFailedException>().having(
            (exception) => exception.cause,
            'cause',
            same(failure),
          ),
        ),
      );
    });

    test(
      'with nobody signed in, it fails without asking for an account',
      () async {
        firebaseAuth.currentUser = null;

        await expectLater(
          gateway.reauthenticateWithGoogle(),
          throwsA(isA<ReauthenticationFailedException>()),
        );
        expect(googleSignIn.initializeCount, 0);
      },
    );
  });

  group('deleting the user', () {
    test('deletes the signed-in Firebase user', () async {
      final user = firebaseAuth.currentUser!;

      await gateway.deleteUser();

      expect(user.deleteCount, 1);
    });

    test('a failure is wrapped with its cause', () async {
      final failure = FirebaseAuthException(code: 'requires-recent-login');
      firebaseAuth.currentUser!.deleteError = failure;

      await expectLater(
        gateway.deleteUser(),
        throwsA(
          isA<DeleteUserFailedException>().having(
            (exception) => exception.cause,
            'cause',
            same(failure),
          ),
        ),
      );
    });

    test('with nobody signed in, it fails', () async {
      firebaseAuth.currentUser = null;

      await expectLater(
        gateway.deleteUser(),
        throwsA(isA<DeleteUserFailedException>()),
      );
    });
  });
}
