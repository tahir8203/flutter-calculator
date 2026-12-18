import 'package:calculator/calculator_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ExpressionEvaluator', () {
    double? ev(String s) => ExpressionEvaluator.tryEvaluate(s);

    test('respects operator precedence', () {
      expect(ev('2+3×4'), 14);
      expect(ev('10−6÷3'), 8);
    });
    test('handles unary minus and percent', () {
      expect(ev('−5+2'), -3);
      expect(ev('5×−2'), -10);
      expect(ev('50%'), 0.5);
      expect(ev('200×10%'), closeTo(20, 1e-9));
    });
    test('parses exponent numbers', () {
      expect(ev('1.5e20×2'), 3e20);
      expect(ev('2e-3+1'), closeTo(1.002, 1e-12));
    });
    test('returns null for bad input or division by zero', () {
      expect(ev('5÷0'), isNull);
      expect(ev('5+'), isNull);
      expect(ev(''), isNull);
    });
  });

  group('formatNumber', () {
    test('formats integers, decimals and negatives', () {
      expect(formatNumber(42), '42');
      expect(formatNumber(0.1 + 0.2), '0.3');
      expect(formatNumber(-7.5), '−7.5');
      expect(formatNumber(1 / 3), '0.3333333333');
    });
    test('uses exponent form for huge values', () {
      expect(formatNumber(1.5e20), '1.5e20');
    });
  });

  group('CalculatorEngine', () {
    late CalculatorEngine c;
    setUp(() => c = CalculatorEngine());

    void type(String keys) {
      for (final k in keys.split('')) {
        switch (k) {
          case '+' || '−' || '×' || '÷':
            c.inputOperator(k);
          case '.':
            c.inputDecimal();
          case '%':
            c.inputPercent();
          case '=':
            c.evaluate();
          case '~':
            c.toggleSign();
          case '<':
            c.backspace();
          default:
            c.inputDigit(k);
        }
      }
    }

    test('basic calculation', () {
      type('12+7×2=');
      expect(c.display, '26');
      expect(c.history, '12+7×2');
    });
    test('replaces a repeated operator', () {
      type('5+×3=');
      expect(c.display, '15');
    });
    test('continues from a result', () {
      type('2+3=×4=');
      expect(c.display, '20');
    });
    test('digit after result starts fresh', () {
      type('2+3=7');
      expect(c.display, '7');
    });
    test('blocks double decimals and leading zeros', () {
      type('0.5.5');
      expect(c.display, '0.55');
      type('+007');
      expect(c.display, '0.55+7');
    });
    test('toggles sign of current number', () {
      type('8−3~');
      expect(c.display, '8−−3');
      type('=');
      expect(c.display, '11');
      type('~');
      expect(c.display, '−11');
      type('~');
      expect(c.display, '11');
    });
    test('shows live preview and errors', () {
      type('9÷3');
      expect(c.preview, '3');
      c.clear();
      type('9÷0=');
      expect(c.display, 'Error');
      type('4');
      expect(c.display, '4');
    });
    test('backspace and percent', () {
      type('123<');
      expect(c.display, '12');
      type('%=');
      expect(c.display, '0.12');
    });
  });
}
