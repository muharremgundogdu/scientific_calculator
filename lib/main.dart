import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:math_expressions/math_expressions.dart';

void main() {
  runApp(const CalculatorApp());
}

class CalculatorApp extends StatelessWidget {
  const CalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Bilimsel Hesap Makinesi',
      theme: ThemeData.dark(),
      home: const CalculatorPage(),
    );
  }
}

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  String _expression = '';
  String _display = '0';
  String _lastAnswer = '0';
  final List<CalculationHistoryEntry> _history = [];
  bool _isDegreeMode = true;
  bool _resultShown = false;

  static const Set<String> _functions = {'sin', 'cos', 'tan', 'log', 'ln', '√'};
  static const Set<String> _operators = {'+', '-', '×', '÷', '^'};

  void _onButtonPressed(String value) {
    setState(() {
      if (value == 'C') {
        _clear();
      } else if (value == '⌫') {
        _backspace();
      } else if (value == 'Hist') {
        _history.clear();
      } else if (value == 'DEG/RAD') {
        _isDegreeMode = !_isDegreeMode;
      } else if (value == '=') {
        _calculate();
      } else if (value == '±') {
        _toggleSign();
      } else if (_functions.contains(value)) {
        _insertFunction(value);
      } else if (_operators.contains(value)) {
        _insertOperator(value);
      } else if (value == 'π' || value == 'e' || value == 'Ans') {
        _insertConstant(value);
      } else {
        _insertValue(value);
      }
    });
  }

  void _clear() {
    _expression = '';
    _display = '0';
    _resultShown = false;
  }

  void _showError(String message) {
    _display = message;
    _expression = '';
    _resultShown = true;
  }

  void _useHistoryResult(CalculationHistoryEntry entry) {
    setState(() {
      _expression = entry.result;
      _display = entry.result;
      _lastAnswer = entry.result;
      _resultShown = true;
    });
  }

  void _backspace() {
    if (_resultShown) {
      _clear();
      return;
    }

    if (_expression.isEmpty) return;

    for (final functionName in ['sin(', 'cos(', 'tan(', 'log(', 'ln(', '√(']) {
      if (_expression.endsWith(functionName)) {
        _expression = _expression.substring(
          0,
          _expression.length - functionName.length,
        );
        _updateDisplay();
        return;
      }
    }

    _expression = _expression.substring(0, _expression.length - 1);
    _updateDisplay();
  }

  void _insertFunction(String functionName) {
    final functionText = '$functionName(';

    if (_resultShown) {
      _resultShown = false;
    }

    if (_expression.isEmpty || _expression == '0') {
      _expression = functionText;
    } else if (_endsWithOperatorOrOpenParenthesis(_expression)) {
      _expression += functionText;
    } else {
      _expression = '$functionName($_expression)';
    }

    _updateDisplay();
  }

  void _insertOperator(String operator) {
    if (_expression.isEmpty) {
      if (operator == '-') {
        _expression = '-';
      }
      _updateDisplay();
      return;
    }

    _resultShown = false;

    if (_operators.contains(_expression.characters.last)) {
      _expression = _expression.substring(0, _expression.length - 1) + operator;
    } else {
      _expression += operator;
    }

    _updateDisplay();
  }

  void _insertConstant(String constant) {
    if (_resultShown) {
      _expression = '';
      _resultShown = false;
    }

    if (_needsImplicitMultiplication()) {
      _expression += '×';
    }

    _expression += constant;
    _updateDisplay();
  }

  void _insertValue(String value) {
    if (_resultShown) {
      _expression = '';
      _resultShown = false;
    }

    if (value == '.') {
      _insertDecimalPoint();
      return;
    }

    if (value == '(' && _needsImplicitMultiplication()) {
      _expression += '×';
    }

    if (_expression == '0' && value != ')') {
      _expression = value;
    } else {
      _expression += value;
    }

    _updateDisplay();
  }

  void _insertDecimalPoint() {
    final lastNumber = RegExp(
      r'(\d+\.?\d*)$',
    ).firstMatch(_expression)?.group(0);

    if (lastNumber == null || lastNumber.contains('.')) {
      _expression += lastNumber == null ? '0.' : '';
    } else {
      _expression += '.';
    }

    _updateDisplay();
  }

  void _toggleSign() {
    if (_expression.isEmpty) {
      _expression = '-';
      _updateDisplay();
      return;
    }

    _resultShown = false;

    final lastNumberMatch = RegExp(r'(\d+\.?\d*)$').firstMatch(_expression);
    if (lastNumberMatch != null) {
      final number = lastNumberMatch.group(0)!;
      final start = lastNumberMatch.start;
      final hasMinusBeforeNumber = start > 0 && _expression[start - 1] == '-';

      if (hasMinusBeforeNumber &&
          (start == 1 ||
              _operators.contains(_expression[start - 2]) ||
              _expression[start - 2] == '(')) {
        _expression =
            '${_expression.substring(0, start - 1)}$number${_expression.substring(lastNumberMatch.end)}';
      } else {
        _expression =
            '${_expression.substring(0, start)}-$number${_expression.substring(lastNumberMatch.end)}';
      }
    } else if (_expression.startsWith('-(') && _expression.endsWith(')')) {
      _expression = _expression.substring(2, _expression.length - 1);
    } else {
      _expression = '-($_expression)';
    }

    _updateDisplay();
  }

  void _calculate() {
    if (_expression.isEmpty) {
      return;
    }

    try {
      final expressionToEvaluate = _completeMissingParentheses(_expression);

      if (_hasExtraClosingParenthesis(expressionToEvaluate)) {
        _showError('Parantez hatası');
        return;
      }

      if (_endsWithOperatorOrOpenParenthesis(expressionToEvaluate)) {
        _showError('Eksik ifade');
        return;
      }

      final result = _evaluate(expressionToEvaluate);

      if (result.isNaN || result.isInfinite) {
        _showError('Tanımsız sonuç');
      } else {
        final formattedResult = _formatResult(result);
        _addHistory(expressionToEvaluate, formattedResult);
        _display = formattedResult;
        _expression = formattedResult;
        _lastAnswer = formattedResult;
        _resultShown = true;
      }
    } on FormatException catch (error) {
      _showError(error.message);
    } catch (_) {
      _showError('Geçersiz ifade');
    }
  }

  void _addHistory(String expression, String result) {
    _history.insert(0, CalculationHistoryEntry(expression, result));

    if (_history.length > 6) {
      _history.removeLast();
    }
  }

  double _evaluate(String expression) {
    final normalized = _normalizeExpression(expression);
    final withFunctionsSolved = _solveFunctions(normalized);
    final parser = GrammarParser();
    final parsedExpression = parser.parse(withFunctionsSolved);

    return RealEvaluator().evaluate(parsedExpression).toDouble();
  }

  String _normalizeExpression(String expression) {
    return expression
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('Ans', '($_lastAnswer)')
        .replaceAll('π', 'pi');
  }

  String _solveFunctions(String expression) {
    var solved = expression;
    const functionNames = ['sin', 'cos', 'tan', 'log', 'ln', 'sqrt'];

    solved = solved.replaceAll('√(', 'sqrt(');

    var index = 0;
    while (index < solved.length) {
      final functionName = functionNames.firstWhere(
        (name) => solved.startsWith('$name(', index),
        orElse: () => '',
      );

      if (functionName.isEmpty) {
        index++;
        continue;
      }

      final openParenthesis = index + functionName.length;
      final closeParenthesis = _findMatchingParenthesis(
        solved,
        openParenthesis,
      );
      if (closeParenthesis == -1) {
        throw const FormatException('Eksik parantez');
      }

      final argument = solved.substring(openParenthesis + 1, closeParenthesis);
      final argumentValue = _evaluate(argument);
      final functionValue = _applyFunction(functionName, argumentValue);
      solved =
          '${solved.substring(0, index)}($functionValue)${solved.substring(closeParenthesis + 1)}';
      index = 0;
    }

    return solved;
  }

  double _applyFunction(String functionName, double value) {
    switch (functionName) {
      case 'sin':
        return math.sin(_angleValue(value));
      case 'cos':
        return math.cos(_angleValue(value));
      case 'tan':
        return math.tan(_angleValue(value));
      case 'log':
        if (value <= 0) throw const FormatException('Log tanımsız');
        return math.log(value) / math.ln10;
      case 'ln':
        if (value <= 0) throw const FormatException('Ln tanımsız');
        return math.log(value);
      case 'sqrt':
        if (value < 0) throw const FormatException('Kök tanımsız');
        return math.sqrt(value);
      default:
        throw FormatException('Bilinmeyen fonksiyon: $functionName');
    }
  }

  double _angleValue(double value) {
    return _isDegreeMode ? value * math.pi / 180 : value;
  }

  int _findMatchingParenthesis(String text, int openParenthesisIndex) {
    var depth = 0;

    for (var i = openParenthesisIndex; i < text.length; i++) {
      if (text[i] == '(') {
        depth++;
      } else if (text[i] == ')') {
        depth--;
        if (depth == 0) return i;
      }
    }

    return -1;
  }

  bool _hasExtraClosingParenthesis(String text) {
    var depth = 0;

    for (final character in text.characters) {
      if (character == '(') depth++;
      if (character == ')') depth--;
      if (depth < 0) return true;
    }

    return false;
  }

  String _completeMissingParentheses(String text) {
    var depth = 0;

    for (final character in text.characters) {
      if (character == '(') depth++;
      if (character == ')') depth--;
      if (depth < 0) return text;
    }

    return '$text${')' * depth}';
  }

  bool _endsWithOperatorOrOpenParenthesis(String text) {
    if (text.isEmpty) return true;

    final last = text.characters.last;
    return _operators.contains(last) || last == '(';
  }

  bool _needsImplicitMultiplication() {
    if (_expression.isEmpty) return false;

    final last = _expression.characters.last;
    return RegExp(r'\d').hasMatch(last) ||
        last == ')' ||
        last == 'π' ||
        last == 'e' ||
        _expression.endsWith('Ans');
  }

  String _formatResult(double value) {
    const precision = 1e-10;
    final rounded = value.roundToDouble();

    if ((value - rounded).abs() < precision) {
      return rounded.toInt().toString();
    }

    var text = value.toStringAsPrecision(12);

    if (text.contains('e')) {
      return text;
    }

    text = text.replaceFirst(RegExp(r'\.?0+$'), '');
    return text == '-0' ? '0' : text;
  }

  void _updateDisplay() {
    _display = _expression.isEmpty ? '0' : _expression;
  }

  Widget _calcButton(String text, {Color? color}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: color ?? const Color(0xFF242428),
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 17),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () => _onButtonPressed(text),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buttonRow(List<String> buttons) {
    return Expanded(
      child: Row(
        children: buttons.map((button) {
          Color? color;

          if (button == 'C') {
            color = const Color(0xFFB91C1C);
          } else if (button == '=') {
            color = const Color(0xFFF59E0B);
          } else if (button == 'DEG/RAD') {
            color = const Color(0xFF0F766E);
          } else if (button == 'Hist') {
            color = const Color(0xFF374151);
          } else if (button == 'Ans' || button == '±') {
            color = const Color(0xFF52525B);
          } else if (_operators.contains(button)) {
            color = const Color(0xFF334155);
          } else if (_functions.contains(button)) {
            color = const Color(0xFF3F3F46);
          }

          return _calcButton(button, color: color);
        }).toList(),
      ),
    );
  }

  Widget _historyPanel() {
    return Expanded(
      child: Align(
        alignment: Alignment.bottomRight,
        child: _history.isEmpty
            ? const Text(
                'Geçmiş yok',
                style: TextStyle(color: Colors.white38, fontSize: 14),
              )
            : ListView.separated(
                reverse: true,
                shrinkWrap: true,
                itemCount: _history.length,
                separatorBuilder: (_, _) => const SizedBox(height: 4),
                itemBuilder: (context, index) {
                  final entry = _history[index];

                  return InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _useHistoryResult(entry),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 3,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            entry.expression,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '= ${entry.result}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101010),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                alignment: Alignment.bottomRight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        Text(
                          _isDegreeMode ? 'DEG' : 'RAD',
                          style: const TextStyle(
                            color: Colors.tealAccent,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Flexible(
                          child: Text(
                            'Ans: $_lastAnswer',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _historyPanel(),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      height: 1,
                      color: Colors.white10,
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: Text(
                        _display,
                        style: const TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 6,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Column(
                  children: [
                    _buttonRow(['C', '⌫', 'Hist', 'DEG/RAD']),
                    _buttonRow(['sin', 'cos', 'tan', '×']),
                    _buttonRow(['√', '^', 'log', '÷']),
                    _buttonRow(['ln', 'π', 'e', '-']),
                    _buttonRow(['7', '8', '9', '+']),
                    _buttonRow(['4', '5', '6', '=']),
                    _buttonRow(['1', '2', '3', '±']),
                    _buttonRow(['0', '00', 'Ans', '.']),
                    _buttonRow(['(', ')']),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CalculationHistoryEntry {
  const CalculationHistoryEntry(this.expression, this.result);

  final String expression;
  final String result;
}
