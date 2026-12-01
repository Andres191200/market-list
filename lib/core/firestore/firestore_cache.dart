import 'package:cloud_firestore/cloud_firestore.dart';

/// What Firestore keeps on this device: its cache of documents and the writes
/// still waiting to sync.
///
/// The real implementation can't run against the fake Firestore, so tests
/// use a fake.
abstract interface class FirestoreCache {
  /// Terminates Firestore and clears its local persistence, discarding every
  /// cached document and every pending write.
  Future<void> terminateAndClear();
}

/// The real [FirestoreCache] of a [FirebaseFirestore] instance.
///
/// After [terminateAndClear] the same instance can still be used: the plugin
/// starts a new native Firestore, with the same settings, on its next call.
class FirebaseFirestoreCache implements FirestoreCache {
  const FirebaseFirestoreCache(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<void> terminateAndClear() async {
    // Persistence can only be cleared once Firestore is terminated.
    await _firestore.terminate();
    await _firestore.clearPersistence();
  }
}
