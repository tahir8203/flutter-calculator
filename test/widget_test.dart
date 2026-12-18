import 'package:calculator/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('tapping keys computes a result', (tester) async {
    await tester.pumpWidget(const CalculatorApp());

    Text display() => tester.widget<Text>(find.byKey(const Key('display')));
    expect(display().data, '0');

    for (final label in ['7', '×', '6', '=']) {
      await tester.tap(find.text(label).last);
      await tester.pump();
    }
    expect(display().data, '42');

    await tester.tap(find.text('AC'));
    await tester.pump();
    expect(display().data, '0');
  });
}
