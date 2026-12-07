import 'package:material_ui/material_ui.dart';

/// How an [AppButton] looks.
enum AppButtonVariant {
  /// Filled with the theme's primary color, for the main action on screen.
  primary,

  /// Outlined: a border and no fill, for the other actions.
  secondary,
}

/// The app's only text button: every button with a label uses it, so they
/// all look and behave the same. Icon-only buttons are not text buttons.
///
/// While [loading] is true the button is also disabled and shows a small
/// progress indicator where its [icon] goes, so further taps do nothing
/// while the action it started runs. [disabled] turns it off without the
/// indicator.
///
/// New looks are added as [AppButtonVariant]s, not as other widgets.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.disabled = false,
  });

  /// A [AppButtonVariant.primary] button.
  const AppButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.disabled = false,
  }) : variant = AppButtonVariant.primary;

  /// A [AppButtonVariant.secondary] button.
  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.disabled = false,
  }) : variant = AppButtonVariant.secondary;

  final String label;
  final VoidCallback onPressed;
  final AppButtonVariant variant;

  /// Shown before the [label], unless [loading].
  final IconData? icon;

  /// Whether the action the button started is running.
  final bool loading;

  /// Whether the button ignores taps, without showing progress.
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final onPressed = loading || disabled ? null : this.onPressed;
    final label = Text(this.label);
    final leading = loading
        ? const _ProgressIndicator()
        : switch (icon) {
            final icon? => Icon(icon),
            null => null,
          };
    return switch ((variant, leading)) {
      (AppButtonVariant.primary, null) => FilledButton(
        onPressed: onPressed,
        child: label,
      ),
      (AppButtonVariant.primary, final leading?) => FilledButton.icon(
        onPressed: onPressed,
        icon: leading,
        label: label,
      ),
      (AppButtonVariant.secondary, null) => OutlinedButton(
        onPressed: onPressed,
        child: label,
      ),
      (AppButtonVariant.secondary, final leading?) => OutlinedButton.icon(
        onPressed: onPressed,
        icon: leading,
        label: label,
      ),
    };
  }
}

/// The small spinner a loading [AppButton] shows in its icon's place, in the
/// icon's size and color.
class _ProgressIndicator extends StatelessWidget {
  const _ProgressIndicator();

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    return SizedBox.square(
      dimension: iconTheme.size ?? 18,
      child: CircularProgressIndicator(strokeWidth: 2, color: iconTheme.color),
    );
  }
}
