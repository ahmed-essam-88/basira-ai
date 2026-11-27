import 'package:flutter_test/flutter_test.dart';
import 'package:basira_ai/core/calc.dart';
import 'package:basira_ai/core/arabic.dart';

void main() {
  test('calc basic', () {
    expect(Calc.eval('12 * 4 + 3'), 51);
    expect(Calc.eval('5 زائد 3'), 8);
    expect(Calc.eval('10 divided by 4'), 2.5);
    expect(Calc.eval('hello'), null);
  });
  test('normalize', () {
    expect(normalize('أَهْلاً بالبصيرة'), 'اهلا بالبصيره');
    expect(westernDigits('١٢٣'), '123');
  });
}
