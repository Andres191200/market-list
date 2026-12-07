import 'dart:async';

import 'package:market_list/features/list/domain/sync_status.dart';

/// A SyncStatus a test sets at will, standing in for the one derived from
/// Firestore's snapshot metadata.
class FakeSyncStatus {
  /// Starts [SyncStatus.synced] unless told otherwise.
  FakeSyncStatus([this._status = SyncStatus.synced]);

  SyncStatus _status;
  final _changes = StreamController<SyncStatus>.broadcast();

  /// The current SyncStatus; setting it tells the app.
  SyncStatus get status => _status;

  set status(SyncStatus status) {
    _status = status;
    _changes.add(status);
  }

  /// Emits the current SyncStatus on listen and again whenever it changes.
  Stream<SyncStatus> get stream async* {
    yield _status;
    yield* _changes.stream;
  }
}
