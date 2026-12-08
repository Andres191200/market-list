import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clock/clock.dart';

import '../../../core/error_reporting/error_reporter.dart';
import '../domain/app_list.dart';
import '../domain/item.dart';
import '../domain/sync_status.dart';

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

  /// Whether the List's Items are in sync with the server, emitted again
  /// whenever that changes.
  ///
  /// [SyncStatus.pending] while the Items come from the local cache only
  /// (e.g. offline) or some of them have writes the server hasn't
  /// acknowledged yet.
  Stream<SyncStatus> watchSyncStatus() {
    return _items
        .snapshots(includeMetadataChanges: true)
        .map(
          (snapshot) =>
              snapshot.metadata.isFromCache ||
                  snapshot.metadata.hasPendingWrites
              ? SyncStatus.pending
              : SyncStatus.synced,
        )
        .distinct();
  }

  /// Adds an unchecked Item named [name], trimmed, with an optional
  /// [quantity].
  ///
  /// Adds nothing and returns `false` when [name] is blank or too long, or
  /// [quantity] is out of range (see [Item]).
  bool add({required String name, int? quantity}) {
    final nameAndQuantity = _nameAndQuantity(name, quantity);
    if (nameAndQuantity == null) return false;
    _fireAndForget(
      _items.doc().set({
        ...nameAndQuantity,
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

  /// Renames the Item [itemId] to [name], trimmed, and sets its [quantity];
  /// a `null` quantity removes it.
  ///
  /// Nothing else changes: the Item keeps its checked state and its ordering
  /// timestamps, so it stays where it is on the List. Changes nothing and
  /// returns `false` when [name] is blank or too long, or [quantity] is out
  /// of range (see [Item]).
  bool edit(String itemId, {required String name, int? quantity}) {
    final nameAndQuantity = _nameAndQuantity(name, quantity);
    if (nameAndQuantity == null) return false;
    _fireAndForget(_items.doc(itemId).update(nameAndQuantity));
    return true;
  }

  /// Deletes the Item [itemId] from the List.
  void delete(String itemId) {
    _fireAndForget(_items.doc(itemId).delete());
  }

  /// Puts a deleted [item] back on the List as it was: the same ID and every
  /// field, ordering timestamps included, so it returns to its place.
  ///
  /// Skips duplicate detection on purpose: undo puts back exactly what was
  /// deleted, even if an Item with the same name was added meanwhile.
  void restore(Item item) {
    _fireAndForget(
      _items.doc(item.id).set({
        'name': item.name,
        'quantity': item.quantity,
        'checked': item.checked,
        'uncheckedAt': Timestamp.fromDate(item.uncheckedAt),
        'checkedAt': switch (item.checkedAt) {
          final checkedAt? => Timestamp.fromDate(checkedAt),
          null => null,
        },
        'createdBy': item.createdBy,
      }),
    );
  }

  /// Clear checked: deletes every Checked Item on the List at once, leaving
  /// the unchecked ones.
  void clearChecked() {
    _fireAndForget(_deleteAll(_items.where('checked', isEqualTo: true)));
  }

  /// Clear list: deletes every Item on the List at once, checked or not. The
  /// List itself remains.
  void clearList() {
    _fireAndForget(_deleteAll(_items));
  }

  /// Deletes the Items matching [query] in batched writes.
  ///
  /// The Items are read from the local cache, which the List screen keeps
  /// up to date by watching them, so this works offline straight away and
  /// deletes the Items the user sees. The batches are committed together, not
  /// one after the other, since a commit only completes once synced.
  Future<void> _deleteAll(Query<Map<String, dynamic>> query) async {
    final snapshot = await query.get(const GetOptions(source: Source.cache));
    final docs = snapshot.docs;
    final commits = <Future<void>>[];
    for (var start = 0; start < docs.length; start += _maxBatchWrites) {
      final batch = _items.firestore.batch();
      for (final doc in docs.skip(start).take(_maxBatchWrites)) {
        batch.delete(doc.reference);
      }
      commits.add(batch.commit());
    }
    await Future.wait(commits);
  }

  /// The most writes Firestore accepts in one batch.
  static const _maxBatchWrites = 500;

  Timestamp _now() => Timestamp.fromDate(_clock.now());

  /// The `name` and `quantity` fields to store for [name] and [quantity],
  /// with the name trimmed; `null` when either isn't valid for an Item.
  static Map<String, Object?>? _nameAndQuantity(String name, int? quantity) {
    final validName = Item.validName(name);
    if (validName == null) return null;
    if (quantity != null && !Item.isValidQuantity(quantity)) return null;
    return {'name': validName, 'quantity': quantity};
  }

  static Item _fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return Item(
      id: doc.id,
      name: data['name'] as String,
      // Items stored before the quantity became a number had free text
      // there; they show without a quantity rather than break the List.
      quantity: switch (data['quantity']) {
        final int quantity when Item.isValidQuantity(quantity) => quantity,
        _ => null,
      },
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
