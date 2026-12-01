import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/list/domain/sync_status.dart';
import '../../features/list/presentation/items_provider.dart';

/// Whether the changes to the List shown have reached the server, from the
/// Firestore snapshot metadata of its Items.
///
/// Only read on the List screen, once the current List has loaded. Errors
/// aren't reported here: the same query's errors are reported by
/// `itemsProvider`.
///
/// Tests override it with a controllable fake.
final syncStatusProvider = StreamProvider.autoDispose<SyncStatus>(
  (ref) => ref.watch(itemsRepositoryProvider).watchSyncStatus(),
);
