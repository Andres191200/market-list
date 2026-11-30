import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/clock_provider.dart';
import '../../../core/providers/error_reporter_provider.dart';
import '../../../core/providers/firestore_provider.dart';
import '../../auth/presentation/current_user_provider.dart';
import '../data/items_repository.dart';
import '../domain/item.dart';
import 'current_list_provider.dart';

/// The [ItemsRepository] of the current List, which every Item action on the
/// List screen goes through.
///
/// Only read once the current List has loaded (see `AuthGate`).
final itemsRepositoryProvider = Provider.autoDispose<ItemsRepository>((ref) {
  final uid = ref.watch(currentUserProvider.select((user) => user.value?.uid));
  if (uid == null) {
    throw StateError('The Items repository needs a signed-in user');
  }
  return ItemsRepository(
    firestore: ref.watch(firestoreProvider),
    list: ref.watch(currentListProvider).requireValue,
    uid: uid,
    clock: ref.watch(clockProvider),
    errorReporter: ref.watch(errorReporterProvider),
  );
});

/// The Items of the current List, kept up to date in real time.
///
/// Errors are reported before Riverpod retries.
final itemsProvider = StreamProvider.autoDispose<List<Item>>((ref) {
  final errorReporter = ref.watch(errorReporterProvider);
  return ref
      .watch(itemsRepositoryProvider)
      .watchItems()
      .transform(
        StreamTransformer.fromHandlers(
          handleError: (error, stackTrace, sink) {
            unawaited(errorReporter.recordError(error, stackTrace));
            sink.addError(error, stackTrace);
          },
        ),
      );
});
