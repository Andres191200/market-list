import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/auth_gateway_provider.dart';
import '../../../core/providers/error_reporter_provider.dart';
import '../domain/auth_gateway.dart';

/// What a signed-out user sees: the app name and a single
/// "Continuar con Google" button.
///
/// Once sign-in succeeds the auth gate replaces this screen with the List
/// screen; a cancelled sign-in leaves it as it was and a failed one shows a
/// short error above the button.
class LaunchScreen extends ConsumerStatefulWidget {
  const LaunchScreen({super.key});

  @override
  ConsumerState<LaunchScreen> createState() => _LaunchScreenState();
}

class _LaunchScreenState extends ConsumerState<LaunchScreen> {
  bool _signingIn = false;
  String? _error;

  Future<void> _signIn() async {
    setState(() {
      _signingIn = true;
      _error = null;
    });
    String? error;
    try {
      await ref.read(authGatewayProvider).signInWithGoogle();
    } on SignInCancelledException {
      // The user closed the account picker: back to the launch screen as is.
    } on SignInFailedException catch (failure, stackTrace) {
      error = 'No se pudo iniciar sesión. Probá de nuevo.';
      unawaited(
        ref.read(errorReporterProvider).recordError(failure, stackTrace),
      );
    }
    if (!mounted) return;
    setState(() {
      _signingIn = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.shopping_cart_outlined,
                  size: 72,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Lista del super',
                  style: theme.textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),
                if (_error case final error?) ...[
                  Text(
                    error,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                ],
                FilledButton.icon(
                  onPressed: _signingIn ? null : _signIn,
                  icon: _signingIn
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.login),
                  label: const Text('Continuar con Google'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
