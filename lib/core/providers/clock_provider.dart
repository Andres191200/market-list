import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The source of the current time, used for Item ordering timestamps.
///
/// Tests override it with a fixed or steppable clock so ordering is
/// deterministic.
final clockProvider = Provider<Clock>((ref) => const Clock());
