import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The Firestore instance every data access goes through, with offline
/// persistence on and an unlimited cache, so the List works without a
/// connection and pending writes survive closing the app.
///
/// The same instance serves every user who signs in, so it isn't rebuilt on
/// sign-out: once its cache has been terminated and cleared (see
/// `firestoreCacheProvider`), the plugin starts a new native Firestore with
/// these settings on its next call, for the next user.
///
/// Tests override it with a `FakeFirebaseFirestore`.
final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance
    ..settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    ),
);
