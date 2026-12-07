import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../settings/presentation/theme_switch.dart';
import 'current_user_provider.dart';
import 'sign_out.dart';
import 'user_avatar.dart';

/// The drawer opened from the hamburger icon: the signed-in user's Google
/// name and photo, the light/dark switch (see [ThemeSwitch]) and "Cerrar
/// sesión" (see [signOut]).
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          if (user != null)
            UserAccountsDrawerHeader(
              accountName: Text(user.displayName ?? ''),
              accountEmail: null,
              currentAccountPicture: UserAvatar(user: user),
            ),
          const ThemeSwitch(),
          const _SignOutTile(),
        ],
      ),
    );
  }
}

/// "Cerrar sesión": while signing out it shows a small progress indicator
/// instead of its icon and ignores taps.
class _SignOutTile extends ConsumerWidget {
  const _SignOutTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signingOut = ref.watch(signingOutProvider);
    return ListTile(
      leading: signingOut
          ? const SizedBox.square(
              dimension: 24,
              child: Padding(
                padding: EdgeInsets.all(3),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : const Icon(Icons.logout),
      title: const Text('Cerrar sesión'),
      enabled: !signingOut,
      onTap: () => signOut(context, ref),
    );
  }
}
