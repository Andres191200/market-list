import 'package:flutter_test/flutter_test.dart';
import 'package:market_list/core/widgets/app_button.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester tester, Widget button) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(body: Center(child: button)),
  ),
);

final _progress = find.byType(CircularProgressIndicator);

void main() {
  testWidgets('primary is a filled button and secondary an outlined one', (
    tester,
  ) async {
    await _pump(tester, AppButton.primary(label: 'Sí', onPressed: () {}));
    expect(find.widgetWithText(FilledButton, 'Sí'), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);

    await _pump(tester, AppButton.secondary(label: 'No', onPressed: () {}));
    expect(find.widgetWithText(OutlinedButton, 'No'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  for (final variant in AppButtonVariant.values) {
    group('${variant.name}:', () {
      testWidgets('a tap calls onPressed', (tester) async {
        var taps = 0;
        await _pump(
          tester,
          AppButton(label: 'Botón', variant: variant, onPressed: () => taps++),
        );

        await tester.tap(find.text('Botón'));

        expect(taps, 1);
        expect(_progress, findsNothing);
      });

      testWidgets('shows its icon before the label', (tester) async {
        await _pump(
          tester,
          AppButton(
            label: 'Botón',
            variant: variant,
            icon: Icons.login,
            onPressed: () {},
          ),
        );

        expect(find.byIcon(Icons.login), findsOneWidget);
      });

      testWidgets('while loading it shows progress instead of its icon and '
          'ignores taps', (tester) async {
        var taps = 0;
        await _pump(
          tester,
          AppButton(
            label: 'Botón',
            variant: variant,
            icon: Icons.login,
            loading: true,
            onPressed: () => taps++,
          ),
        );

        await tester.tap(find.text('Botón'));
        await tester.tap(find.text('Botón'));

        expect(taps, 0);
        expect(_progress, findsOneWidget);
        expect(find.byIcon(Icons.login), findsNothing);
      });

      testWidgets('while loading without an icon it still shows progress', (
        tester,
      ) async {
        await _pump(
          tester,
          AppButton(
            label: 'Botón',
            variant: variant,
            loading: true,
            onPressed: () {},
          ),
        );

        expect(_progress, findsOneWidget);
        expect(find.text('Botón'), findsOneWidget);
      });

      testWidgets('disabled ignores taps without showing progress', (
        tester,
      ) async {
        var taps = 0;
        await _pump(
          tester,
          AppButton(
            label: 'Botón',
            variant: variant,
            disabled: true,
            onPressed: () => taps++,
          ),
        );

        await tester.tap(find.text('Botón'));

        expect(taps, 0);
        expect(_progress, findsNothing);
      });
    });
  }
}
