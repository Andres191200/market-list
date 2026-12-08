import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../settings/presentation/theme_switch.dart';
import 'current_user_provider.dart';
import 'delete_account.dart';
import 'sign_out.dart';
import 'user_avatar.dart';

/// The drawer opened from the hamburger icon: the signed-in user's Google
/// name and photo, the light/dark switch (see [ThemeSwitch]), "Cerrar
/// sesión" (see [signOut]) and "Eliminar cuenta" (see [deleteAccount]).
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
          const _DeleteAccountTile(),
        ],
      ),
    );
  }
}

/// "Cerrar sesión": while signing out it shows a small progress indicator
/// instead of its icon and ignores taps. It also ignores them while the
/// account is being deleted.
class _SignOutTile extends ConsumerWidget {
  const _SignOutTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signingOut = ref.watch(signingOutProvider);
    final deletingAccount = ref.watch(deletingAccountProvider);
    return ListTile(
      leading: signingOut ? const _TileProgress() : const Icon(Icons.logout),
      title: const Text('Cerrar sesión'),
      enabled: !signingOut && !deletingAccount,
      onTap: () => signOut(context, ref),
    );
  }
}

/// "Eliminar cuenta", with its icon in the theme's error color: while the
/// account is being deleted it shows a small progress indicator instead and
/// ignores taps. It also ignores them while signing out.
class _DeleteAccountTile extends ConsumerWidget {
  const _DeleteAccountTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deletingAccount = ref.watch(deletingAccountProvider);
    final signingOut = ref.watch(signingOutProvider);
    return ListTile(
      leading: deletingAccount
          ? const _TileProgress()
          : Icon(
              Icons.person_remove,
              color: Theme.of(context).colorScheme.error,
            ),
      title: const Text('Eliminar cuenta'),
      enabled: !deletingAccount && !signingOut,
      onTap: () => deleteAccount(context, ref),
    );
  }
}

/// The small progress indicator a drawer row shows in its icon's place while
/// its action runs.
class _TileProgress extends StatelessWidget {
  const _TileProgress();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.square(
      dimension: 24,
      child: Padding(
        padding: EdgeInsets.all(3),
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}
