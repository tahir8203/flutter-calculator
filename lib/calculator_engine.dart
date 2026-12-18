/// Pure calculator logic: input handling, expression evaluation and
/// number formatting. Kept free of Flutter so it is easy to unit test.
library;

const String opAdd = '+';
const String opSub = '−'; // U+2212 minus sign (operator / unary minus)
const String opMul = '×';
const String opDiv = '÷';
const Set<String> binaryOps = {opAdd, opSub, opMul, opDiv};

bool _isDigit(String c) {
  final u = c.codeUnitAt(0);
  return u >= 48 && u <= 57;
}

/// Characters that can be part of a single number token. The ASCII hyphen
/// and 'e' only ever appear inside exponent results such as `1.5e-7`.
bool _isNumberChar(String c) => _isDigit(c) || c == '.' || c == 'e' || c == '-';

/// Recursive-descent evaluator for expressions like `12.5×−3+40%`.
///
///   expr   := term (('+' | '−') term)*
///   term   := factor (('×' | '÷') factor)*
///   factor := '−' factor | number '%'*
///   number := digits ['.' digits] ['e' ['-'] digits]
class ExpressionEvaluator {
  ExpressionEvaluator._(this._s);

  final String _s;
  int _i = 0;

  /// Returns the value of [expression], or null if it is incomplete,
  /// malformed, or divides by zero.
  static double? tryEvaluate(String expression) {
    if (expression.isEmpty) return null;
    try {
      final e = ExpressionEvaluator._(expression);
      final value = e._expr();
      if (e._i != e._s.length) return null;
      if (value.isNaN || value.isInfinite) return null;
      return value;
    } on FormatException {
      return null;
    }
  }

  bool get _more => _i < _s.length;
  String get _peek => _s[_i];

  double _expr() {
    var value = _term();
    while (_more && (_peek == opAdd || _peek == opSub)) {
      final op = _s[_i++];
      final rhs = _term();
      value = op == opAdd ? value + rhs : value - rhs;
    }
    return value;
  }

  double _term() {
    var value = _factor();
    while (_more && (_peek == opMul || _peek == opDiv)) {
      final op = _s[_i++];
      final rhs = _factor();
      if (op == opMul) {
        value *= rhs;
      } else {
        if (rhs == 0) throw const FormatException('Division by zero');
        value /= rhs;
      }
    }
    return value;
  }

  double _factor() {
    if (_more && _peek == opSub) {
      _i++;
      return -_factor();
    }
    var value = _number();
    while (_more && _peek == '%') {
      _i++;
      value /= 100;
    }
    return value;
  }

  double _number() {
    final start = _i;
    while (_more && (_isDigit(_peek) || _peek == '.')) {
      _i++;
    }
    if (start == _i) throw const FormatException('Expected a number');
    if (_more && _peek == 'e') {
      _i++;
      if (_more && _peek == '-') _i++;
      final expStart = _i;
      while (_more && _isDigit(_peek)) {
        _i++;
      }
      if (expStart == _i) throw const FormatException('Bad exponent');
    }
    final value = double.tryParse(_s.substring(start, _i));
    if (value == null) throw const FormatException('Bad number');
    return value;
  }
}

/// Formats a result for display: whole numbers without a decimal point,
/// up to 10 significant digits otherwise, exponent form for huge/tiny values.
/// Negative results use the '−' operator sign so they can be typed onward.
String formatNumber(double value) {
  if (value == 0) return '0';
  final negative = value < 0;
  final abs = value.abs();
  String text;
  if (abs >= 1e15 || abs < 1e-9) {
    text = _trimExponent(abs.toStringAsExponential(6));
  } else if (abs == abs.roundToDouble()) {
    text = abs.toInt().toString();
  } else {
    text = abs.toStringAsPrecision(10);
    if (text.contains('e')) {
      text = _trimExponent(text);
    } else if (text.contains('.')) {
      text = text.replaceFirst(RegExp(r'0+$'), '');
      text = text.replaceFirst(RegExp(r'\.$'), '');
    }
  }
  return negative ? '$opSub$text' : text;
}

String _trimExponent(String text) {
  final parts = text.split('e');
  var mantissa = parts[0];
  if (mantissa.contains('.')) {
    mantissa = mantissa.replaceFirst(RegExp(r'0+$'), '');
    mantissa = mantissa.replaceFirst(RegExp(r'\.$'), '');
  }
  final exponent = parts[1].replaceFirst('+', '');
  return '${mantissa}e$exponent';
}

/// Holds the calculator state and applies key presses to it.
class CalculatorEngine {
  String expression = '';

  /// The expression that produced the current result, shown after '='.
  String history = '';

  bool hasError = false;
  bool _justEvaluated = false;

  /// Live preview of the result while typing (empty if not useful).
  String get preview {
    if (_justEvaluated || hasError) return '';
    final hasOperation = expression.contains('%') ||
        expression.split('').skip(1).any(binaryOps.contains);
    if (!hasOperation) return '';
    final value = ExpressionEvaluator.tryEvaluate(_trimmed(expression));
    return value == null ? '' : formatNumber(value);
  }

  String get display {
    if (hasError) return 'Error';
    return expression.isEmpty ? '0' : expression;
  }

  String get _last =>
      expression.isEmpty ? '' : expression[expression.length - 1];

  /// Start index of the number token at the end of the expression.
  int _currentNumberStart() {
    var i = expression.length;
    while (i > 0 && _isNumberChar(expression[i - 1])) {
      i--;
    }
    return i;
  }

  String get _currentNumber => expression.substring(_currentNumberStart());

  /// Drops trailing operators and dots so a half-typed expression evaluates.
  static String _trimmed(String expr) {
    while (expr.isNotEmpty &&
        (binaryOps.contains(expr[expr.length - 1]) ||
            expr[expr.length - 1] == '.')) {
      expr = expr.substring(0, expr.length - 1);
    }
    return expr;
  }

  void _startFresh() {
    expression = '';
    history = '';
    hasError = false;
    _justEvaluated = false;
  }

  /// Keeps the previous result but lets the user keep typing after it.
  void _continueFromResult() {
    _justEvaluated = false;
    history = '';
  }

  void clear() => _startFresh();

  void backspace() {
    if (hasError || _justEvaluated) {
      _startFresh();
      return;
    }
    if (expression.isNotEmpty) {
      expression = expression.substring(0, expression.length - 1);
    }
  }

  void inputDigit(String digit) {
    if (hasError || _justEvaluated) _startFresh();
    if (_last == '%') expression += opMul;
    final current = _currentNumber;
    if (current == '0') {
      // Avoid leading zeros like "007".
      expression = expression.substring(0, expression.length - 1) + digit;
      return;
    }
    if (current.replaceAll('.', '').length >= 15) return;
    expression += digit;
  }

  void inputDecimal() {
    if (hasError || _justEvaluated) _startFresh();
    final current = _currentNumber;
    if (current.contains('.') || current.contains('e')) return;
    if (_last == '%') expression += opMul;
    expression += (expression.isEmpty || !_isDigit(_last)) ? '0.' : '.';
  }

  void inputOperator(String op) {
    if (hasError) _startFresh();
    _continueFromResult();
    if (_last == '.') {
      expression = expression.substring(0, expression.length - 1);
    }
    // Replace any trailing operator(s), including a dangling unary minus.
    while (expression.isNotEmpty && binaryOps.contains(_last)) {
      expression = expression.substring(0, expression.length - 1);
    }
    if (expression.isEmpty) {
      if (op == opSub) expression = opSub; // allow a leading negative sign
      return;
    }
    expression += op;
  }

  void inputPercent() {
    if (hasError) return;
    _continueFromResult();
    if (_isDigit(_last)) expression += '%';
  }

  /// Toggles the sign of the number at the end of the expression.
  void toggleSign() {
    if (hasError) return;
    _continueFromResult();
    var end = expression.length;
    while (end > 0 && expression[end - 1] == '%') {
      end--;
    }
    var start = end;
    while (start > 0 && _isNumberChar(expression[start - 1])) {
      start--;
    }
    if (start == end) return; // No number to negate.
    final hasUnaryMinus = start > 0 &&
        expression[start - 1] == opSub &&
        (start - 1 == 0 || binaryOps.contains(expression[start - 2]));
    if (hasUnaryMinus) {
      expression =
          expression.substring(0, start - 1) + expression.substring(start);
    } else {
      expression =
          '${expression.substring(0, start)}$opSub${expression.substring(start)}';
    }
  }

  void evaluate() {
    if (hasError || _justEvaluated) return;
    final expr = _trimmed(expression);
    if (expr.isEmpty) return;
    final value = ExpressionEvaluator.tryEvaluate(expr);
    history = expr;
    if (value == null) {
      hasError = true;
      return;
    }
    expression = formatNumber(value);
    _justEvaluated = true;
  }
}
