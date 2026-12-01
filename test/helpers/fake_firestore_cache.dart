import 'package:market_list/core/firestore/firestore_cache.dart';
import 'package:market_list/features/auth/domain/app_user.dart';

import 'fake_auth_gateway.dart';

/// A [FirestoreCache] that records when it was terminated and cleared, and
/// can be made to fail.
class FakeFirestoreCache implements FirestoreCache {
  /// Records who [authGateway] has signed in at each clear.
  FakeFirestoreCache(this._authGateway);

  final FakeAuthGateway _authGateway;

  /// The user signed in at each [terminateAndClear], in order: who it was
  /// cleared for, and that it happened before they signed out.
  final List<AppUser?> clearedWhileSignedInAs = [];

  /// When set, [terminateAndClear] throws it.
  Object? error;

  @override
  Future<void> terminateAndClear() async {
    if (error case final error?) throw error;
    clearedWhileSignedInAs.add(_authGateway.currentUser);
  }
}
