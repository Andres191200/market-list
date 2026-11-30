/// The signed-in person, as the app sees them.
class AppUser {
  const AppUser({required this.uid, this.displayName, this.photoUrl});

  /// The Firebase Auth user ID; also the ID of the user's Personal Group.
  final String uid;

  /// The name on the user's Google account, if it has one.
  final String? displayName;

  /// The URL of the user's Google profile photo, if they have one.
  final String? photoUrl;

  @override
  bool operator ==(Object other) =>
      other is AppUser &&
      other.uid == uid &&
      other.displayName == displayName &&
      other.photoUrl == photoUrl;

  @override
  int get hashCode => Object.hash(uid, displayName, photoUrl);

  @override
  String toString() =>
      'AppUser(uid: $uid, displayName: $displayName, photoUrl: $photoUrl)';
}
