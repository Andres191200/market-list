import 'package:material_ui/material_ui.dart';

import '../domain/app_user.dart';

/// The user's Google photo in a circle, falling back to the initials of
/// their name when there is no photo (or it can't be loaded).
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final fallback = _Initials(user.displayName);
    final photoUrl = user.photoUrl;
    return CircleAvatar(
      child: photoUrl == null
          ? fallback
          : SizedBox.expand(
              child: ClipOval(
                child: Image.network(
                  photoUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      Center(child: fallback),
                ),
              ),
            ),
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials(this.displayName);

  final String? displayName;

  /// The first letter of the first and last words of the name, e.g.
  /// "Ana María García" → "AG".
  static String? initialsOf(String? name) {
    final words = (name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return null;
    final first = words.first.characters.first;
    final last = words.length > 1 ? words.last.characters.first : '';
    return '$first$last'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final initials = initialsOf(displayName);
    return initials == null ? const Icon(Icons.person) : Text(initials);
  }
}
