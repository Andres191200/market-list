import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_button.dart';
import '../../list/presentation/current_list_provider.dart';
import '../../list/presentation/list_screen.dart';
import 'current_user_provider.dart';
import 'launch_screen.dart';

/// Routes on the auth state: the launch screen when signed out; when signed
/// in, the List screen once the Personal Group bootstrap has made sure the
/// user's List exists.
///
/// While the auth state or the bootstrap is resolving it shows a neutral
/// loading state, so a returning user never sees the launch screen flash by.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(currentUserProvider)) {
      AsyncData(value: _?) => const _CurrentListGate(),
      AsyncData() || AsyncError() => const LaunchScreen(),
      AsyncLoading() => const _Loading(),
    };
  }
}

/// Shows the List screen once the current List has loaded.
class _CurrentListGate extends ConsumerWidget {
  const _CurrentListGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(currentListProvider)) {
      AsyncData() => const ListScreen(),
      AsyncError() => _LoadFailed(
        onRetry: () => ref.invalidate(currentListProvider),
      ),
      AsyncLoading() => const _Loading(),
    };
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'No se pudo cargar tu lista.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              AppButton.primary(label: 'Reintentar', onPressed: onRetry),
            ],
          ),
        ),
      ),
    );
  }
}
