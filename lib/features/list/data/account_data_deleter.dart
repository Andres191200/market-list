import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firestore_provider.dart';

/// Deletes a user's Personal Group with every List and Item in it, for
/// Account deletion.
///
/// Unlike the rest of the app's writes these are not fire-and-forget: each
/// one waits for the server to confirm it, so the caller knows the data is
/// gone before it deletes the sign-in account (after that, the security rules
/// no longer let the user write anything).
class AccountDataDeleter {
  AccountDataDeleter(this._firestore, {this.writeTimeout = _defaultTimeout});

  final FirebaseFirestore _firestore;

  /// How long to wait for the server to confirm each write before giving up
  /// with a `TimeoutException`, e.g. when the connection drops halfway.
  ///
  /// Giving up only stops waiting: Firestore keeps the write queued and may
  /// still apply it once the connection is back, which leaves a partial
  /// deletion that trying again finishes.
  final Duration writeTimeout;

  static const _defaultTimeout = Duration(seconds: 30);

  /// Deletes the Personal Group `groups/{uid}`: first every Item of every
  /// List in it, then every List, then the Group itself. The rules for Lists
  /// and Items read the Group, so it has to go last.
  ///
  /// Everything is read from the server, so Items added on other devices are
  /// deleted too, and with no connection this fails at once, before deleting
  /// anything.
  ///
  /// Each List's Items are read again after deleting them, until none are
  /// left, so Items another device adds meanwhile are deleted too. An Item
  /// added between that last read and deleting the List is still left
  /// behind, unreachable; only a server-side recursive delete closes that
  /// window.
  ///
  /// Documents already gone are skipped, so running it again after a partial
  /// deletion finishes the job; when the Group is gone, so is everything in
  /// it, and this does nothing.
  Future<void> deletePersonalGroup(String uid) async {
    final group = _firestore.collection('groups').doc(uid);
    if (!(await group.get(_fromServer)).exists) return;

    final lists = (await group.collection('lists').get(_fromServer)).docs;
    for (final list in lists) {
      final items = list.reference.collection('items');
      while (true) {
        final remaining = (await items.get(_fromServer)).docs;
        if (remaining.isEmpty) break;
        await _deleteAll([for (final item in remaining) item.reference]);
      }
    }
    await _deleteAll([for (final list in lists) list.reference]);
    await group.delete().timeout(writeTimeout);
  }

  /// Deletes [documents] in batched writes, one batch after the other.
  Future<void> _deleteAll(List<DocumentReference> documents) async {
    for (var start = 0; start < documents.length; start += _maxBatchWrites) {
      final batch = _firestore.batch();
      for (final document in documents.skip(start).take(_maxBatchWrites)) {
        batch.delete(document);
      }
      await batch.commit().timeout(writeTimeout);
    }
  }

  static const _fromServer = GetOptions(source: Source.server);

  /// The most writes Firestore accepts in one batch.
  static const _maxBatchWrites = 500;
}

/// The [AccountDataDeleter] that "Eliminar cuenta" goes through.
final accountDataDeleterProvider = Provider<AccountDataDeleter>(
  (ref) => AccountDataDeleter(ref.watch(firestoreProvider)),
);
