import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/error_reporter_provider.dart';
import '../../auth/presentation/current_user_provider.dart';
import '../data/personal_group_bootstrap.dart';
import '../domain/app_list.dart';

/// The List the List screen shows, and that every List action applies to.
///
/// In phase 1 it is always the signed-in user's "Mi lista": the Personal
/// Group bootstrap runs first, so it exists. It runs again after every
/// sign-in, since the provider is disposed while nobody is signed in. Phase 2
/// will let the drawer switch Lists here.
///
/// Riverpod's automatic retry is off: a failed bootstrap is reported once and
/// the user gets the error screen with "Reintentar" straight away, instead of
/// a spinner while Riverpod retries in the background.
final currentListProvider = FutureProvider.autoDispose<AppList>((ref) async {
  final uid = ref.watch(currentUserProvider.select((user) => user.value?.uid));
  if (uid == null) {
    throw StateError('The current List needs a signed-in user');
  }
  try {
    return await ref
        .watch(personalGroupBootstrapProvider)
        .ensurePersonalList(uid);
  } catch (error, stackTrace) {
    unawaited(ref.read(errorReporterProvider).recordError(error, stackTrace));
    rethrow;
  }
}, retry: _noRetry);

Duration? _noRetry(int retryCount, Object error) => null;
