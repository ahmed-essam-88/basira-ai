import 'arabic.dart';

/// Tiny safe arithmetic evaluator: + - * / ^ % and parentheses.
class Calc {
  static String _words(String s) {
    var t = normalize(westernDigits(s), keepMath: true);
    final map = <String, String>{
      'زائد': '+', 'زايد': '+', 'يضاف الي': '+', 'plus': '+', 'add': '+',
      'ناقص': '-', 'ناقصه': '-', 'minus': '-', 'subtract': '-',
      'مضروب في': '*', 'ضرب': '*', 'اضرب': '*', 'times': '*', 'multiplied by': '*', 'multiply': '*', 'x': '*',
      'مقسوم علي': '/', 'قسمه': '/', 'قسم': '/', 'علي': '/', 'divided by': '/', 'over': '/', 'divide': '/',
    };
    // longest keys first
    final keys = map.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
    for (final k in keys) {
      t = t.replaceAll(RegExp('(^| )${RegExp.escape(normalize(k))}( |\$)'), ' ${map[k]} ');
    }
    return t;
  }

  /// Returns null when the text is not a valid expression.
  static double? eval(String input) {
    var s = _words(input);
    s = s.replaceAll(RegExp(r'[^0-9+\-*/^%(). ]'), ' ').replaceAll(' ', '');
    if (s.isEmpty || !RegExp(r'[0-9]').hasMatch(s) || !RegExp(r'[+\-*/^%]').hasMatch(s)) return null;
    final p = _P(s);
    try {
      final v = p.expr();
      if (p.i != s.length) return null;
      if (v.isNaN || v.isInfinite) return null;
      return v;
    } catch (_) {
      return null;
    }
  }

  static String fmt(double v) {
    if (v == v.roundToDouble() && v.abs() < 1e15) return v.toStringAsFixed(0);
    var s = v.toStringAsFixed(6);
    s = s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
    return s;
  }
}

class _P {
  _P(this.s);
  final String s;
  int i = 0;
  double expr() {
    var v = term();
    while (i < s.length && (s[i] == '+' || s[i] == '-')) {
      final op = s[i++];
      final r = term();
      v = op == '+' ? v + r : v - r;
    }
    return v;
  }

  double term() {
    var v = power();
    while (i < s.length && (s[i] == '*' || s[i] == '/' || s[i] == '%')) {
      final op = s[i++];
      final r = power();
      if (op == '*') {
        v *= r;
      } else if (op == '/') {
        if (r == 0) throw Exception('div0');
        v /= r;
      } else {
        v = v % r;
      }
    }
    return v;
  }

  double power() {
    final b = unary();
    if (i < s.length && s[i] == '^') {
      i++;
      final e = power();
      double r = 1;
      final n = e.round();
      if (n != e || n.abs() > 64) throw Exception('pow');
      for (var k = 0; k < n.abs(); k++) {
        r *= b;
      }
      return n < 0 ? 1 / r : r;
    }
    return b;
  }

  double unary() {
    if (i < s.length && s[i] == '-') {
      i++;
      return -unary();
    }
    if (i < s.length && s[i] == '+') {
      i++;
      return unary();
    }
    return atom();
  }

  double atom() {
    if (i < s.length && s[i] == '(') {
      i++;
      final v = expr();
      if (i >= s.length || s[i] != ')') throw Exception('paren');
      i++;
      return v;
    }
    final st = i;
    while (i < s.length && (RegExp(r'[0-9.]').hasMatch(s[i]))) {
      i++;
    }
    if (st == i) throw Exception('num');
    return double.parse(s.substring(st, i));
  }
}
