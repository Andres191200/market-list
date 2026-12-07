import 'package:material_ui/material_ui.dart';

/// The app's green Material 3 look, in a light and a dark variant.
abstract final class AppTheme {
  static const Color _seedColor = Colors.green;

  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: brightness,
      ),
    );
  }
}
