import 'package:flutter_test/flutter_test.dart';
import 'package:stock_control/core/widgets/animated_button.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('AnimatedButton renders text and handles tap', (WidgetTester tester) async {
    bool tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnimatedButton(
            text: 'Тест',
            onPressed: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Тест'), findsOneWidget);
    await tester.tap(find.byType(AnimatedButton));
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
  });
}