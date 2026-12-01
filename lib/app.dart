import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/presentation/auth_gate.dart';
import 'features/settings/presentation/theme_preference_provider.dart';

/// The root app widget, run by every flavor inside a `ProviderScope`.
///
/// Code is organised feature-first under `features/` (`auth`, `list`,
/// `settings`), with shared pieces in `core/`. External dependencies are
/// reached through providers in `core/providers/` so tests can override them.
///
/// It follows the phone's light/dark mode unless the user chose one with the
/// drawer switch.
class MarketListApp extends ConsumerWidget {
  const MarketListApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Lista del super',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themePreferenceProvider).themeMode,
      home: const AuthGate(),
    );
  }
}
