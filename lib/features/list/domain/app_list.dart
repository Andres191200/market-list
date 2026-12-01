/// A List, as the app sees it: where it lives and what it's called.
///
/// Named `AppList` so it doesn't clash with Dart's `List`.
class AppList {
  const AppList({required this.groupId, required this.id, required this.name});

  /// The ID of the Group the List belongs to.
  final String groupId;

  /// The List's document ID within its Group.
  final String id;

  /// The List's name, shown as the List screen's title.
  final String name;

  @override
  bool operator ==(Object other) =>
      other is AppList &&
      other.groupId == groupId &&
      other.id == id &&
      other.name == name;

  @override
  int get hashCode => Object.hash(groupId, id, name);

  @override
  String toString() => 'AppList(groupId: $groupId, id: $id, name: $name)';
}
