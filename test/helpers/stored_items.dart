import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';

/// Where the Items of the test user's "Mi lista" are stored.
const testItemsPath = 'groups/test-user/lists/personal/items';

/// The fields of every Item stored in the test user's "Mi lista", by Item ID.
Future<Map<String, Map<String, dynamic>>> storedItems(
  FakeFirebaseFirestore firestore,
) async {
  final items = await firestore.collection(testItemsPath).get();
  return {for (final item in items.docs) item.id: item.data()};
}

/// Stores an Item in the test user's "Mi lista", as if it had been added on
/// another device at [addedAt]; it is a Checked Item when [checkedAt] is
/// given.
Future<void> storeItem(
  FakeFirebaseFirestore firestore, {
  required String id,
  required String name,
  String? quantity,
  required DateTime addedAt,
  DateTime? checkedAt,
  String createdBy = 'test-user',
}) {
  return firestore.collection(testItemsPath).doc(id).set({
    'name': name,
    'quantity': quantity,
    'checked': checkedAt != null,
    'uncheckedAt': Timestamp.fromDate(addedAt),
    'checkedAt': checkedAt == null ? null : Timestamp.fromDate(checkedAt),
    'createdBy': createdBy,
  });
}
