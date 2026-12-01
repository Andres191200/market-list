/// The user's choice of light or dark mode on this device.
enum ThemePreference {
  /// Follow the phone's light/dark mode. The choice until the user toggles
  /// the drawer switch.
  system,

  /// Always light, whatever the phone's mode.
  light,

  /// Always dark, whatever the phone's mode.
  dark,
}
