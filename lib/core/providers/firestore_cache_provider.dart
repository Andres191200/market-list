import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../firestore/firestore_cache.dart';
import 'firestore_provider.dart';

/// The local cache of the [firestoreProvider] instance, cleared on sign-out.
///
/// Tests override it with a fake.
final firestoreCacheProvider = Provider<FirestoreCache>(
  (ref) => FirebaseFirestoreCache(ref.watch(firestoreProvider)),
);
