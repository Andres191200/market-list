import 'package:flutter_test/flutter_test.dart';

import 'package:market_list/main.dart';

void main() {
  testWidgets('Muestra "Hola mundo"', (WidgetTester tester) async {
    await tester.pumpWidget(const MarketListApp());

    expect(find.text('Hola mundo'), findsOneWidget);
  });
}
