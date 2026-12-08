import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

/// Whether [error] only means the device couldn't reach Firebase: Firestore
/// reports `unavailable`, Firebase Auth `network-request-failed`, and a write
/// that waits for the server gives up with a [TimeoutException].
///
/// Such errors aren't bugs, so they are worth telling the user about but not
/// reporting.
bool isNoConnectionError(Object error) => switch (error) {
  FirebaseException(code: 'unavailable' || 'network-request-failed') => true,
  TimeoutException() => true,
  _ => false,
};
