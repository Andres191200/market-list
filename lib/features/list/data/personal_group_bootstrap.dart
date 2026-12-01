import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error_reporting/error_reporter.dart';
import '../../../core/providers/clock_provider.dart';
import '../../../core/providers/error_reporter_provider.dart';
import '../../../core/providers/firestore_provider.dart';
import '../domain/app_list.dart';

/// The document ID of the first List in every Personal Group.
const personalListId = 'personal';

/// The name the first List in a Personal Group is created with.
const personalListName = 'Mi lista';

/// Makes sure a user's Personal Group and its first List, "Mi lista", exist,
/// creating them only if absent.
///
/// The Personal Group is `groups/{uid}` and its first List is
/// `groups/{uid}/lists/[personalListId]`. Both IDs are deterministic, so
/// running this on several devices at once, or offline, still ends with one
/// Group and one List; reinstalling or switching phones finds the same List.
///
/// Documents are read from the local cache first and from the server only
/// when they aren't cached, so a returning user's List opens without waiting
/// for the network. A cached Personal Group can be trusted: signing out
/// clears the local cache, so whatever is cached belongs to the signed-in
/// user.
///
/// When the documents already exist on the server but this device can't see
/// them (offline with nothing cached, or another device bootstrapping at the
/// same time), the bootstrap writes them again with the same content; only
/// their `createdAt` may be overwritten.
class PersonalGroupBootstrap {
  PersonalGroupBootstrap({
    required this._firestore,
    required this._clock,
    required this._errorReporter,
  });

  final FirebaseFirestore _firestore;
  final Clock _clock;
  final ErrorReporter _errorReporter;

  /// Makes sure the Personal Group of the user [uid] and its first List
  /// exist, and returns that List.
  ///
  /// A List is only ever created after its Group, so when the Group is
  /// absent both are created without reading the List. When Firestore can't
  /// be reached and nothing is cached, both are written anyway: the IDs are
  /// deterministic, so at worst this rewrites the same documents.
  ///
  /// Writes are fire-and-forget: Firestore applies them to its local cache at
  /// once and syncs them when it can, so this never waits for the server.
  Future<AppList> ensurePersonalList(String uid) async {
    final group = _firestore.collection('groups').doc(uid);
    final list = group.collection('lists').doc(personalListId);

    final groupExists = (await _read(group))?.exists;
    if (groupExists != true) {
      // May re-write an existing Group with the same content (see the class
      // doc); only `createdAt` can change.
      _write(group, {
        'memberIds': [uid],
        'personal': true,
        'createdAt': _now(),
      });
    }

    final storedList = groupExists == true ? await _read(list) : null;
    final storedName = storedList?.data()?['name'];
    if (storedName is String) {
      return AppList(groupId: uid, id: personalListId, name: storedName);
    }
    _write(list, {'name': personalListName, 'createdAt': _now()});
    return AppList(groupId: uid, id: personalListId, name: personalListName);
  }

  Timestamp _now() => Timestamp.fromDate(_clock.now());

  /// Reads [document] from the local cache, or from the server when it isn't
  /// cached; returns `null` when it isn't cached and the server can't be
  /// reached.
  ///
  /// A document the cache only knows to be missing is read from the server
  /// too, in case it was created elsewhere since.
  Future<DocumentSnapshot<Map<String, dynamic>>?> _read(
    DocumentReference<Map<String, dynamic>> document,
  ) async {
    final cached = await _getOrNullWhenUnavailable(document, Source.cache);
    if (cached != null && cached.exists) return cached;
    return _getOrNullWhenUnavailable(document, Source.server);
  }

  /// Reads [document] from [source], or returns `null` when that source
  /// can't serve it: a cache miss, or an unreachable server.
  Future<DocumentSnapshot<Map<String, dynamic>>?> _getOrNullWhenUnavailable(
    DocumentReference<Map<String, dynamic>> document,
    Source source,
  ) async {
    try {
      return await document.get(GetOptions(source: source));
    } on FirebaseException catch (error) {
      if (error.code == 'unavailable') return null;
      rethrow;
    }
  }

  void _write(
    DocumentReference<Map<String, dynamic>> document,
    Map<String, dynamic> data,
  ) {
    unawaited(
      document
          .set(data)
          .catchError(
            (Object error, StackTrace stackTrace) =>
                _errorReporter.recordError(error, stackTrace),
          ),
    );
  }
}

/// The [PersonalGroupBootstrap] run after every sign-in.
final personalGroupBootstrapProvider = Provider<PersonalGroupBootstrap>(
  (ref) => PersonalGroupBootstrap(
    firestore: ref.watch(firestoreProvider),
    clock: ref.watch(clockProvider),
    errorReporter: ref.watch(errorReporterProvider),
  ),
);
