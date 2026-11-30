import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/auth_gateway_provider.dart';
import '../../../core/providers/error_reporter_provider.dart';
import 'current_user_provider.dart';
import 'user_avatar.dart';

/// The drawer opened from the hamburger icon: the signed-in user's Google
/// name and photo, and "Cerrar sesión".
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  Future<void> _signOut(WidgetRef ref) async {
    try {
      await ref.read(authGatewayProvider).signOut();
    } catch (error, stackTrace) {
      await ref.read(errorReporterProvider).recordError(error, stackTrace);
    }
  }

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
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Cerrar sesión'),
            onTap: () => _signOut(ref),
          ),
        ],
      ),
    );
  }
}
