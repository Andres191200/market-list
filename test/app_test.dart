import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump_app.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('follows the system ${brightness.name} mode', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      await pumpApp(tester);

      final screen = tester.element(find.byType(Scaffold));
      expect(Theme.of(screen).brightness, brightness);
    });
  }
}
