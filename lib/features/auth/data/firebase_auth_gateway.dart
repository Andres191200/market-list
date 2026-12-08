import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../domain/app_user.dart';
import '../domain/auth_gateway.dart';

/// The real [AuthGateway]: Google Sign-In picks the account and its ID token
/// signs in to Firebase Auth.
///
/// On Android, Google Sign-In reads its web client ID from the flavor's
/// `google-services.json`, so nothing is configured here.
class FirebaseAuthGateway implements AuthGateway {
  FirebaseAuthGateway({FirebaseAuth? firebaseAuth, GoogleSignIn? googleSignIn})
    : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
      _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  Future<void>? _googleSignInReady;

  /// Google Sign-In must be initialized exactly once before any other call.
  ///
  /// A failed initialization (e.g. no network at first launch) is forgotten,
  /// so the next call tries again instead of failing until the app restarts.
  Future<void> _ensureGoogleSignInReady() async {
    final ready = _googleSignInReady ??= _googleSignIn.initialize();
    try {
      await ready;
    } catch (_) {
      if (identical(_googleSignInReady, ready)) _googleSignInReady = null;
      rethrow;
    }
  }

  @override
  Stream<AppUser?> get user => _firebaseAuth.authStateChanges().map(
    (user) => user == null
        ? null
        : AppUser(
            uid: user.uid,
            displayName: user.displayName,
            photoUrl: user.photoURL,
          ),
  );

  @override
  Future<void> signInWithGoogle() async {
    try {
      await _ensureGoogleSignInReady();
      final account = await _googleSignIn.authenticate();
      final credential = GoogleAuthProvider.credential(
        idToken: account.authentication.idToken,
      );
      await _firebaseAuth.signInWithCredential(credential);
    } on GoogleSignInException catch (error, stackTrace) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const SignInCancelledException();
      }
      Error.throwWithStackTrace(SignInFailedException(error), stackTrace);
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(SignInFailedException(error), stackTrace);
    }
  }

  @override
  Future<void> reauthenticateWithGoogle() async {
    try {
      final user =
          _firebaseAuth.currentUser ?? (throw StateError('No user signed in'));
      await _ensureGoogleSignInReady();
      final account = await _googleSignIn.authenticate();
      final credential = GoogleAuthProvider.credential(
        idToken: account.authentication.idToken,
      );
      await user.reauthenticateWithCredential(credential);
    } on GoogleSignInException catch (error, stackTrace) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const ReauthenticationCancelledException();
      }
      Error.throwWithStackTrace(
        ReauthenticationFailedException(error),
        stackTrace,
      );
    } on FirebaseAuthException catch (error, stackTrace) {
      // `user-mismatch`: the account belongs to another Firebase user;
      // `user-not-found`: it has never signed in to this app.
      if (error.code == 'user-mismatch' || error.code == 'user-not-found') {
        throw const ReauthenticationWrongAccountException();
      }
      Error.throwWithStackTrace(
        ReauthenticationFailedException(error),
        stackTrace,
      );
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(
        ReauthenticationFailedException(error),
        stackTrace,
      );
    }
  }

  @override
  Future<void> deleteUser() async {
    try {
      final user =
          _firebaseAuth.currentUser ?? (throw StateError('No user signed in'));
      await user.delete();
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(DeleteUserFailedException(error), stackTrace);
    }
  }

  @override
  Future<void> signOut() async {
    // Firebase first, so the app is signed out even if Google Sign-In fails;
    // signing out of Google makes the next sign-in show the account picker.
    await _firebaseAuth.signOut();
    await _ensureGoogleSignInReady();
    await _googleSignIn.signOut();
  }
}
