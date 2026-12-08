import 'package:flutter_test/flutter_test.dart';

/// Opens and then closes the on-screen keyboard, as when the user presses
/// Android Back (or the keyboard's hide key) while typing.
Future<void> closeKeyboard(WidgetTester tester) async {
  tester.view.viewInsets = const FakeViewPadding(bottom: 300);
  await tester.pump();
  tester.view.resetViewInsets();
  await tester.pumpAndSettle();
}
