import 'package:clock/clock.dart';

/// A [Clock] that stands still until a test moves it forward.
class TestClock extends Clock {
  TestClock([DateTime? start]) : _now = start ?? DateTime(2026, 1, 1, 12);

  DateTime _now;

  @override
  DateTime now() => _now;

  /// Moves the clock forward by [duration] (one second by default).
  void advance([Duration duration = const Duration(seconds: 1)]) {
    _now = _now.add(duration);
  }
}
