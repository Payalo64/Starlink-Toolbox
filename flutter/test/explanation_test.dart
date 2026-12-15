import 'package:flutter_test/flutter_test.dart';
import 'package:starlink_toolbox/analyzer.dart';
import 'package:starlink_toolbox/explanation.dart';
void main() {
  test('Ukrainian explanation excludes source values and keys', () {
    final s = Explanation.text(Analyzer.inspect('{"SECRET_KEY":"SECRET_VALUE"}'), uk:true);
    expect(s, contains('Вузли: 2'));
    expect(s, isNot(contains('SECRET_')));
  });
  test('English explanation includes empty count and caution', () {
    final s = Explanation.text(Analyzer.inspect('{"a":[]}'), uk:false);
    expect(s, contains('Empty arrays: 1'));
    expect(s, contains('Empty values may be valid.'));
  });
  test('Unexpected scope is rejected', () {
    expect(() => Explanation.text({'scope':'other'}, uk:true), throwsFormatException);
  });
}
