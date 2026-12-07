/// Whether the user's changes to the List shown have reached the server.
enum SyncStatus {
  /// Everything on the List shown is up to date with the server.
  synced,

  /// The device is offline, or some changes haven't reached the server yet.
  pending,
}
