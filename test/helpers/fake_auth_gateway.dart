import 'dart:async';

import 'package:market_list/features/auth/domain/app_user.dart';
import 'package:market_list/features/auth/domain/auth_gateway.dart';

/// The user a [FakeAuthGateway] is signed in as by default, and who signs in
/// when a scripted sign-in succeeds.
const testUser = AppUser(
  uid: 'test-user',
  displayName: 'Ana García',
  photoUrl: 'https://example.com/ana.jpg',
);

/// What the next [FakeAuthGateway.signInWithGoogle] calls do.
enum SignInOutcome {
  /// Signs in as [FakeAuthGateway.googleAccount].
  success,

  /// The user dismisses the account picker.
  cancel,

  /// Sign-in fails, e.g. with no connection.
  failure,
}

/// An [AuthGateway] with a configurable user, scripted sign-in outcomes,
/// and recorded sign-outs, re-authentications and user deletions.
class FakeAuthGateway implements AuthGateway {
  /// Starts signed in as [user] ([testUser] by default).
  FakeAuthGateway({this._user = testUser, this.googleAccount = testUser});

  /// Starts signed out.
  FakeAuthGateway.signedOut({AppUser googleAccount = testUser})
    : this(user: null, googleAccount: googleAccount);

  AppUser? _user;
  final _changes = StreamController<AppUser?>.broadcast();

  /// The account a successful sign-in signs in as.
  AppUser googleAccount;

  /// What sign-in attempts do; they succeed unless a test changes it.
  SignInOutcome signInOutcome = SignInOutcome.success;

  /// How many times [signInWithGoogle] was called.
  int signInCount = 0;

  /// How many times [signOut] was called.
  int signOutCount = 0;

  /// When set, [signOut] signs out and then throws it, as the real gateway
  /// does when Firebase signs out but Google Sign-In fails.
  Object? signOutError;

  /// When set, [signOut] waits for it before signing out, so a test can
  /// check what happens while a sign-out runs.
  Completer<void>? signOutGate;

  /// How many times [reauthenticateWithGoogle] was called.
  int reauthenticateCount = 0;

  /// When set, [reauthenticateWithGoogle] throws it, e.g. a
  /// [ReauthenticationCancelledException].
  Object? reauthenticateError;

  /// The users [deleteUser] has deleted, in order.
  final List<AppUser> deletedUsers = [];

  /// When set, [deleteUser] throws it without deleting the user.
  Object? deleteUserError;

  /// When set, [deleteUser] waits for it before deleting the user, so a test
  /// can check what happens while an Account deletion runs.
  Completer<void>? deleteUserGate;

  /// The signed-in user, or `null` when signed out.
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> get user async* {
    yield _user;
    yield* _changes.stream;
  }

  @override
  Future<void> signInWithGoogle() async {
    signInCount++;
    switch (signInOutcome) {
      case SignInOutcome.success:
        _setUser(googleAccount);
      case SignInOutcome.cancel:
        throw const SignInCancelledException();
      case SignInOutcome.failure:
        throw SignInFailedException(StateError('scripted sign-in failure'));
    }
  }

  @override
  Future<void> signOut() async {
    signOutCount++;
    await signOutGate?.future;
    _setUser(null);
    if (signOutError case final error?) throw error;
  }

  @override
  Future<void> reauthenticateWithGoogle() async {
    reauthenticateCount++;
    if (reauthenticateError case final error?) throw error;
  }

  /// Deletes the signed-in user, which signs them out of Firebase, as the
  /// real gateway does.
  @override
  Future<void> deleteUser() async {
    await deleteUserGate?.future;
    if (deleteUserError case final error?) throw error;
    final user = _user;
    if (user == null) {
      throw DeleteUserFailedException(StateError('No user signed in'));
    }
    deletedUsers.add(user);
    _setUser(null);
  }

  void _setUser(AppUser? user) {
    _user = user;
    _changes.add(user);
  }
}
