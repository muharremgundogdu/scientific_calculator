import 'package:flutter_test/flutter_test.dart';

import 'package:scientific_calculator/main.dart';

void main() {
  testWidgets('calculates trigonometric functions in degree mode', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CalculatorApp());

    await tester.tap(find.text('cos'));
    await tester.tap(find.text('6'));
    await tester.tap(find.text('0').last);
    await tester.tap(find.text(')'));
    await tester.tap(find.text('='));
    await tester.pump();

    expect(find.text('0.5'), findsOneWidget);
    expect(find.text('= 0.5'), findsOneWidget);
  });

  testWidgets('supports operation priority and Ans', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CalculatorApp());

    await tester.tap(find.text('2'));
    await tester.tap(find.text('+'));
    await tester.tap(find.text('3'));
    await tester.tap(find.text('×'));
    await tester.tap(find.text('4'));
    await tester.tap(find.text('='));
    await tester.pump();

    expect(find.text('14'), findsOneWidget);

    await tester.tap(find.text('+'));
    await tester.tap(find.text('Ans'));
    await tester.tap(find.text('='));
    await tester.pump();

    expect(find.text('28'), findsOneWidget);
    expect(find.text('= 28'), findsOneWidget);
  });
}
