import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clock/clock.dart';

import '../../../core/error_reporting/error_reporter.dart';
import '../domain/app_list.dart';
import '../domain/item.dart';

/// Reads and writes the Items of one List, stored at
/// `groups/{groupId}/lists/{listId}/items/{itemId}`.
///
/// Writes are fire-and-forget: Firestore applies them to its local cache at
/// once (so watchers see them straight away, even offline) and syncs them
/// when it can. A write the server rejects is reported, not thrown.
class ItemsRepository {
  ItemsRepository({
    required FirebaseFirestore firestore,
    required AppList list,
    required this._uid,
    required this._clock,
    required this._errorReporter,
  }) : _items = firestore
           .collection('groups')
           .doc(list.groupId)
           .collection('lists')
           .doc(list.id)
           .collection('items');

  final CollectionReference<Map<String, dynamic>> _items;

  /// The signed-in user, recorded as the creator of the Items they add.
  final String _uid;
  final Clock _clock;
  final ErrorReporter _errorReporter;

  /// The List's Items, emitted again on every change, whether made on this
  /// device or synced from another.
  ///
  /// Metadata changes are included, so a new snapshot also arrives when only
  /// the sync state of the Items changes.
  Stream<List<Item>> watchItems() {
    return _items
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) => [for (final doc in snapshot.docs) _fromDoc(doc)]);
  }

  /// Adds an unchecked Item named [name] with an optional [quantity], both
  /// trimmed; an empty quantity is stored as `null`.
  ///
  /// Adds nothing and returns `false` when [name] is blank.
  bool add({required String name, String? quantity}) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return false;
    final trimmedQuantity = quantity?.trim();
    _fireAndForget(
      _items.doc().set({
        'name': trimmedName,
        'quantity': (trimmedQuantity?.isEmpty ?? true) ? null : trimmedQuantity,
        'checked': false,
        'uncheckedAt': _now(),
        'checkedAt': null,
        'createdBy': _uid,
      }),
    );
    return true;
  }

  /// Checks or unchecks the Item [itemId].
  ///
  /// Checking stamps `checkedAt` and unchecking stamps `uncheckedAt` with the
  /// Clock's time, so a just checked Item goes to the top of the checked
  /// section and a just unchecked one to the top of the unchecked section.
  /// The other timestamp is left as it was.
  void setChecked(String itemId, {required bool checked}) {
    _fireAndForget(
      _items.doc(itemId).update({
        'checked': checked,
        checked ? 'checkedAt' : 'uncheckedAt': _now(),
      }),
    );
  }

  Timestamp _now() => Timestamp.fromDate(_clock.now());

  static Item _fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return Item(
      id: doc.id,
      name: data['name'] as String,
      quantity: data['quantity'] as String?,
      checked: data['checked'] as bool? ?? false,
      uncheckedAt: (data['uncheckedAt'] as Timestamp).toDate(),
      checkedAt: (data['checkedAt'] as Timestamp?)?.toDate(),
      createdBy: data['createdBy'] as String,
    );
  }

  /// Lets [write] run on its own, reporting its error if it fails.
  void _fireAndForget(Future<void> write) {
    unawaited(
      write.catchError(
        (Object error, StackTrace stackTrace) =>
            _errorReporter.recordError(error, stackTrace),
      ),
    );
  }
}
