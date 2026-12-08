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

  /// Asks the user to pick their Google account again and re-authenticates
  /// the signed-in user with it, since Firebase only deletes a user who
  /// signed in recently (see [deleteUser]).
  ///
  /// Returns normally once re-authenticated. Throws
  /// [ReauthenticationCancelledException] when the user dismisses the account
  /// picker, [ReauthenticationWrongAccountException] when they pick a Google
  /// account other than the signed-in one, and
  /// [ReauthenticationFailedException] for any other failure. Either way the
  /// user stays signed in as before.
  Future<void> reauthenticateWithGoogle();

  /// Deletes the signed-in user's Firebase account, which also signs them out
  /// of Firebase. Call [reauthenticateWithGoogle] first.
  ///
  /// Throws [DeleteUserFailedException] when the account can't be deleted.
  Future<void> deleteUser();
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

/// Why [AuthGateway.reauthenticateWithGoogle] didn't re-authenticate the user.
sealed class ReauthenticationException implements Exception {
  const ReauthenticationException();
}

/// The user dismissed the Google account picker.
class ReauthenticationCancelledException extends ReauthenticationException {
  const ReauthenticationCancelledException();

  @override
  String toString() => 'ReauthenticationCancelledException';
}

/// The user picked a Google account other than the one they are signed in
/// with.
class ReauthenticationWrongAccountException extends ReauthenticationException {
  const ReauthenticationWrongAccountException();

  @override
  String toString() => 'ReauthenticationWrongAccountException';
}

/// Re-authenticating failed, e.g. no connection or a Google / Firebase error.
class ReauthenticationFailedException extends ReauthenticationException {
  const ReauthenticationFailedException(this.cause);

  /// The underlying error.
  final Object cause;

  @override
  String toString() => 'ReauthenticationFailedException: $cause';
}

/// [AuthGateway.deleteUser] couldn't delete the user's account.
class DeleteUserFailedException implements Exception {
  const DeleteUserFailedException(this.cause);

  /// The underlying error.
  final Object cause;

  @override
  String toString() => 'DeleteUserFailedException: $cause';
}
