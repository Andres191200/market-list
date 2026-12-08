import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_list/features/list/data/account_data_deleter.dart';

import '../../../helpers/controllable_firestore.dart';

/// Every document path stored under `groups/{uid}`, the Group included.
Future<List<String>> _storedUnder(
  FakeFirebaseFirestore firestore,
  String uid,
) async {
  final group = firestore.doc('groups/$uid');
  final paths = [if ((await group.get()).exists) group.path];
  for (final list in (await group.collection('lists').get()).docs) {
    paths.add(list.reference.path);
    final items = await list.reference.collection('items').get();
    paths.addAll([for (final item in items.docs) item.reference.path]);
  }
  return paths;
}

Future<void> _storeGroup(
  FakeFirebaseFirestore firestore,
  String uid, {
  Map<String, int> itemsPerList = const {'personal': 2},
}) async {
  await firestore.doc('groups/$uid').set({
    'memberIds': [uid],
    'personal': true,
  });
  for (final MapEntry(key: listId, value: itemCount) in itemsPerList.entries) {
    await firestore.doc('groups/$uid/lists/$listId').set({'name': listId});
    for (var i = 0; i < itemCount; i++) {
      await firestore.doc('groups/$uid/lists/$listId/items/item-$i').set({
        'name': 'Item $i',
      });
    }
  }
}

/// A [FakeFirebaseFirestore] whose deletes never complete, as when the
/// server never confirms them; reads still go through.
class _UnconfirmedDeletesFirestore extends FakeFirebaseFirestore {
  @override
  // `method` is the fake's own `Method` enum, which isn't exported.
  Future<void> maybeThrowSecurityException(String path, dynamic method) {
    if ('$method'.endsWith('.delete')) return Completer<void>().future;
    return super.maybeThrowSecurityException(path, method);
  }
}

/// A [FakeFirebaseFirestore] that records the path of every delete, in
/// order, and runs [onDelete] before each one.
class _RecordingDeletesFirestore extends FakeFirebaseFirestore {
  final List<String> deletedPaths = [];
  Future<void> Function(String path)? onDelete;

  @override
  // `method` is the fake's own `Method` enum, which isn't exported.
  Future<void> maybeThrowSecurityException(String path, dynamic method) async {
    if ('$method'.endsWith('.delete')) {
      deletedPaths.add(path);
      await onDelete?.call(path);
    }
    return super.maybeThrowSecurityException(path, method);
  }
}

void main() {
  test('deletes every Item of every List, every List and the Personal Group, '
      'and nothing of other users', () async {
    final firestore = FakeFirebaseFirestore();
    await _storeGroup(firestore, 'ana', itemsPerList: {'personal': 3, 'b': 2});
    await _storeGroup(firestore, 'juan');
    final juanBefore = await _storedUnder(firestore, 'juan');

    await AccountDataDeleter(firestore).deletePersonalGroup('ana');

    expect(await _storedUnder(firestore, 'ana'), isEmpty);
    expect(await _storedUnder(firestore, 'juan'), juanBefore);
  });

  test('deletes every Item before any List, and every List before the '
      'Group, whose rules they read', () async {
    final firestore = _RecordingDeletesFirestore();
    await _storeGroup(firestore, 'ana', itemsPerList: {'personal': 3, 'b': 2});

    await AccountDataDeleter(firestore).deletePersonalGroup('ana');

    final paths = firestore.deletedPaths;
    final items = [
      for (final p in paths)
        if (p.contains('/items/')) p,
    ];
    final lists = [
      for (final p in paths)
        if (p.contains('/lists/') && !p.contains('/items/')) p,
    ];
    expect(items, hasLength(5));
    expect(
      lists,
      unorderedEquals(['groups/ana/lists/personal', 'groups/ana/lists/b']),
    );
    expect(paths, [...items, ...lists, 'groups/ana']);
  });

  test('also deletes Items another device adds while it runs', () async {
    final firestore = _RecordingDeletesFirestore();
    await _storeGroup(firestore, 'ana', itemsPerList: {'personal': 2});
    var added = false;
    firestore.onDelete = (path) async {
      if (added || !path.contains('/items/')) return;
      added = true;
      await firestore.doc('groups/ana/lists/personal/items/late').set({
        'name': 'Late',
      });
    };

    await AccountDataDeleter(firestore).deletePersonalGroup('ana');

    expect(
      firestore.deletedPaths,
      contains('groups/ana/lists/personal/items/late'),
    );
    expect(await _storedUnder(firestore, 'ana'), isEmpty);
  });

  test('deletes more Items than fit in one batch', () async {
    final firestore = FakeFirebaseFirestore();
    // The fake, like Firestore, rejects batches of more than 500 writes.
    await _storeGroup(firestore, 'ana', itemsPerList: {'personal': 1201});

    await AccountDataDeleter(firestore).deletePersonalGroup('ana');

    expect(await _storedUnder(firestore, 'ana'), isEmpty);
  });

  test('does nothing when the Personal Group is already gone, so a retry '
      'after a partial deletion succeeds', () async {
    final firestore = FakeFirebaseFirestore();
    final deleter = AccountDataDeleter(firestore);
    await _storeGroup(firestore, 'ana');
    await deleter.deletePersonalGroup('ana');

    await deleter.deletePersonalGroup('ana');

    expect(await _storedUnder(firestore, 'ana'), isEmpty);
  });

  test('finishes a deletion that stopped after some Items and Lists were '
      'deleted', () async {
    final firestore = FakeFirebaseFirestore();
    await _storeGroup(firestore, 'ana', itemsPerList: {'personal': 3, 'b': 2});
    await firestore.doc('groups/ana/lists/personal/items/item-0').delete();
    await firestore.doc('groups/ana/lists/b/items/item-0').delete();
    await firestore.doc('groups/ana/lists/b/items/item-1').delete();
    await firestore.doc('groups/ana/lists/b').delete();

    await AccountDataDeleter(firestore).deletePersonalGroup('ana');

    expect(await _storedUnder(firestore, 'ana'), isEmpty);
  });

  test(
    'when the Group can\'t be read, fails before deleting anything',
    () async {
      final firestore = ControllableFirestore();
      await _storeGroup(firestore, 'ana');
      final before = await _storedUnder(firestore, 'ana');
      firestore.fail('groups/ana', 'unavailable');

      await expectLater(
        AccountDataDeleter(firestore).deletePersonalGroup('ana'),
        throwsA(anything),
      );

      firestore.heal('groups/ana');
      expect(await _storedUnder(firestore, 'ana'), before);
    },
  );

  test('gives up with a TimeoutException when the server doesn\'t confirm a '
      'write in time, leaving the Group in place', () async {
    final firestore = _UnconfirmedDeletesFirestore();
    await _storeGroup(firestore, 'ana', itemsPerList: {'personal': 1});
    final deleter = AccountDataDeleter(
      firestore,
      writeTimeout: const Duration(milliseconds: 10),
    );

    await expectLater(
      deleter.deletePersonalGroup('ana'),
      throwsA(isA<TimeoutException>()),
    );

    expect((await firestore.doc('groups/ana').get()).exists, isTrue);
  });
}
