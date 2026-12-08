import 'package:material_ui/material_ui.dart';

/// Calls [onClosed] when the on-screen keyboard closes while [child] is
/// shown, e.g. with Android Back or the keyboard's own hide key, so a row
/// with text fields can treat it as the user leaving the row.
///
/// Only a keyboard that was open and closes counts; with no on-screen
/// keyboard (e.g. a hardware one) it never fires.
class KeyboardClosedListener extends StatefulWidget {
  const KeyboardClosedListener({
    super.key,
    required this.onClosed,
    required this.child,
  });

  final VoidCallback onClosed;
  final Widget child;

  @override
  State<KeyboardClosedListener> createState() => _KeyboardClosedListenerState();
}

class _KeyboardClosedListenerState extends State<KeyboardClosedListener>
    with WidgetsBindingObserver {
  bool _keyboardOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _keyboardOpen = _isKeyboardOpen();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Read from the view rather than [MediaQuery], since a [Scaffold] removes
  /// the keyboard's inset from its body's [MediaQuery].
  bool _isKeyboardOpen() => View.of(context).viewInsets.bottom > 0;

  @override
  void didChangeMetrics() {
    final wasOpen = _keyboardOpen;
    _keyboardOpen = _isKeyboardOpen();
    if (wasOpen && !_keyboardOpen) widget.onClosed();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
