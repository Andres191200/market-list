import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/theme_preference.dart';
import 'theme_preference_provider.dart';

/// The drawer's light/dark switch.
///
/// It shows the mode the app is in, resolved from the phone's mode while the
/// [ThemePreference] is [ThemePreference.system]; toggling it stores an
/// explicit [ThemePreference.light] or [ThemePreference.dark].
class ThemeSwitch extends ConsumerWidget {
  const ThemeSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SwitchListTile(
      secondary: Icon(dark ? Icons.dark_mode : Icons.light_mode),
      title: const Text('Modo oscuro'),
      value: dark,
      onChanged: (dark) => ref
          .read(themePreferenceProvider.notifier)
          .choose(dark ? ThemePreference.dark : ThemePreference.light),
    );
  }
}
