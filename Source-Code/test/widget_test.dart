import 'package:flutter_test/flutter_test.dart';

import 'package:stocka/app.dart';

void main() {
  testWidgets('Stocka renders dashboard shell and navigation', (WidgetTester tester) async {
    await tester.pumpWidget(const StockaApp());

    expect(find.text('Stocka'), findsOneWidget);
    expect(find.text('Supply inventory overview'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Inventory'), findsOneWidget);
    expect(find.text('Response'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
