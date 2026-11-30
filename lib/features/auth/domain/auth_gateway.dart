import 'app_user.dart';

/// The app's only view of authentication.
///
/// The real implementation wraps Firebase Auth and Google Sign-In; tests use
/// a fake.
abstract interface class AuthGateway {
  /// The current user: emits it on listen and again whenever someone signs
  /// in (an [AppUser]) or out (`null`).
  Stream<AppUser?> get user;

  /// Asks the user to pick a Google account and signs in with it.
  ///
  /// Returns normally once signed in. Throws [SignInCancelledException] when
  /// the user dismisses the account picker and [SignInFailedException] for
  /// any other failure.
  Future<void> signInWithGoogle();

  /// Signs out of Firebase and Google.
  Future<void> signOut();
}

/// Why [AuthGateway.signInWithGoogle] didn't sign the user in.
sealed class SignInException implements Exception {
  const SignInException();
}

/// The user dismissed the Google account picker.
class SignInCancelledException extends SignInException {
  const SignInCancelledException();

  @override
  String toString() => 'SignInCancelledException';
}

/// Signing in failed, e.g. no connection or a Google / Firebase error.
class SignInFailedException extends SignInException {
  const SignInFailedException(this.cause);

  /// The underlying error.
  final Object cause;

  @override
  String toString() => 'SignInFailedException: $cause';
}
