import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/list/presentation/list_screen.dart';

/// The root app widget, run by every flavor inside a `ProviderScope`.
///
/// Code is organised feature-first under `features/` (`auth`, `list`,
/// `settings`), with shared pieces in `core/`. External dependencies are
/// reached through providers in `core/providers/` so tests can override them.
class MarketListApp extends StatelessWidget {
  const MarketListApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lista del super',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const ListScreen(),
    );
  }
}
