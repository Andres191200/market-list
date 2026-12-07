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

  @override
  Future<GoogleSignInAccount> authenticate({
    List<String> scopeHint = const [],
  }) async => _FakeGoogleSignInAccount();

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

/// A [FirebaseAuth] that records sign-ins and sign-outs.
class _FakeFirebaseAuth implements FirebaseAuth {
  int signInCount = 0;
  int signOutCount = 0;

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
}
