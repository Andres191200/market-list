import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';

/// A [FakeFirebaseFirestore] whose access to a document can be held pending
/// or made to fail, to show what the user sees while Firestore is slow or
/// failing.
///
/// It hooks into the fake's per-access security check, which every read and
/// write of a document awaits before touching the data.
class ControllableFirestore extends FakeFirebaseFirestore {
  final _held = <String, Completer<void>>{};
  final _failures = <String, String>{};

  /// Keeps every access to the document at [path] pending until [release].
  void hold(String path) => _held[path] = Completer<void>();

  /// Lets the held accesses to the document at [path] go through.
  void release(String path) => _held.remove(path)?.complete();

  /// Makes every access to the document at [path] fail with a
  /// [FirebaseException] of [code] until [heal].
  void fail(String path, String code) => _failures[path] = code;

  /// Lets accesses to the document at [path] succeed again.
  void heal(String path) => _failures.remove(path);

  @override
  // `method` is the fake's own `Method`, which this package doesn't export.
  Future<void> maybeThrowSecurityException(String path, dynamic method) async {
    await _held[path]?.future;
    final failure = _failures[path];
    if (failure != null) {
      throw FirebaseException(plugin: 'cloud_firestore', code: failure);
    }
    return super.maybeThrowSecurityException(path, method);
  }
}
