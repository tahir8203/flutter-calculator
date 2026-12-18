import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'calculator_engine.dart';

void main() {
  runApp(const CalculatorApp());
}

class CalculatorApp extends StatelessWidget {
  const CalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calculator',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.dark,
        ),
      ),
      home: const CalculatorScreen(),
    );
  }
}

enum _KeyKind { digit, operator, function, equals }

class _Key {
  const _Key(this.label, this.kind, this.onPress, {this.icon});

  final String label;
  final _KeyKind kind;
  final void Function(CalculatorEngine engine) onPress;
  final IconData? icon;
}

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final CalculatorEngine _engine = CalculatorEngine();

  static _Key _digit(String d) =>
      _Key(d, _KeyKind.digit, (e) => e.inputDigit(d));
  static _Key _op(String o) =>
      _Key(o, _KeyKind.operator, (e) => e.inputOperator(o));

  static final List<List<_Key>> _rows = [
    [
      _Key('AC', _KeyKind.function, (e) => e.clear()),
      _Key('⌫', _KeyKind.function, (e) => e.backspace(),
          icon: Icons.backspace_outlined),
      _Key('%', _KeyKind.function, (e) => e.inputPercent()),
      _op(opDiv),
    ],
    [_digit('7'), _digit('8'), _digit('9'), _op(opMul)],
    [_digit('4'), _digit('5'), _digit('6'), _op(opSub)],
    [_digit('1'), _digit('2'), _digit('3'), _op(opAdd)],
    [
      _Key('±', _KeyKind.digit, (e) => e.toggleSign()),
      _digit('0'),
      _Key('.', _KeyKind.digit, (e) => e.inputDecimal()),
      _Key('=', _KeyKind.equals, (e) => e.evaluate()),
    ],
  ];

  void _press(_Key key) {
    HapticFeedback.selectionClick();
    setState(() => key.onPress(_engine));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Expanded(flex: 2, child: _buildDisplay(scheme)),
              const SizedBox(height: 12),
              Expanded(flex: 5, child: _buildKeypad(scheme)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDisplay(ColorScheme scheme) {
    final secondary = _engine.history.isNotEmpty
        ? _engine.history
        : (_engine.preview.isNotEmpty ? '= ${_engine.preview}' : '');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      alignment: Alignment.bottomRight,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SizedBox(
            height: 32,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                secondary,
                key: const Key('secondary'),
                style: TextStyle(
                  fontSize: 24,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 80,
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                _engine.display,
                key: const Key('display'),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 64,
                  fontWeight: FontWeight.w300,
                  color: _engine.hasError ? scheme.error : scheme.onSurface,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeypad(ColorScheme scheme) {
    return Column(
      children: [
        for (final row in _rows)
          Expanded(
            child: Row(
              children: [
                for (final key in row)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: _CalcButton(
                        calcKey: key,
                        scheme: scheme,
                        onPressed: () => _press(key),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CalcButton extends StatelessWidget {
  const _CalcButton({
    required this.calcKey,
    required this.scheme,
    required this.onPressed,
  });

  final _Key calcKey;
  final ColorScheme scheme;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (calcKey.kind) {
      _KeyKind.digit => (
          scheme.surfaceContainerHighest,
          scheme.onSurface,
        ),
      _KeyKind.function => (
          scheme.secondaryContainer,
          scheme.onSecondaryContainer,
        ),
      _KeyKind.operator => (
          scheme.primaryContainer,
          scheme.onPrimaryContainer,
        ),
      _KeyKind.equals => (scheme.primary, scheme.onPrimary),
    };

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Semantics(
          button: true,
          label: calcKey.label,
          child: Center(
            child: calcKey.icon != null
                ? Icon(calcKey.icon, color: fg, size: 28)
                : Text(
                    calcKey.label,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w500,
                      color: fg,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
