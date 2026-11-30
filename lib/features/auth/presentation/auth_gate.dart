import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../list/presentation/list_screen.dart';
import 'current_user_provider.dart';
import 'launch_screen.dart';

/// Routes on the auth state: the List screen for a signed-in user, the
/// launch screen otherwise.
///
/// Until the first auth state arrives it shows a neutral loading state, so a
/// returning user never sees the launch screen flash by.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(currentUserProvider)) {
      AsyncData(value: _?) => const ListScreen(),
      AsyncData() || AsyncError() => const LaunchScreen(),
      AsyncLoading() => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
    };
  }
}
