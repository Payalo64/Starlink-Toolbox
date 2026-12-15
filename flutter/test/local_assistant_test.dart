import 'package:flutter_test/flutter_test.dart';
import 'package:starlink_toolbox/analyzer.dart';
import 'package:starlink_toolbox/local_assistant.dart';

void main() {
  test('summary does not include private source content', () {
    final r=Analyzer.inspect('{"privateLabel":"secretValue"}');
    final s=LocalAssistant.summary(r,uk:true);
    expect(s,contains('Вузли: 2'));
    expect(s,isNot(contains('privateLabel')));
    expect(s,isNot(contains('secretValue')));
  });
  test('empty array explained without health inference', () {
    expect(LocalAssistant.summary(Analyzer.inspect('[]'),uk:false),contains('no child nodes'));
  });
  test('comparison signs and direction are correct', () {
    final a=Analyzer.inspect('{"a":[1,2]}'), b=Analyzer.inspect('{"b":1}');
    final s=LocalAssistant.comparison(a,b,uk:false);
    expect(s,contains('Nodes: -2'));
    expect(s,contains('Depth: -1'));
    expect(LocalAssistant.comparison(b,a,uk:false),contains('Nodes: +2'));
  });
  test('matching counts do not imply equal documents', () {
    final a=Analyzer.inspect('{"a":1}'), b=Analyzer.inspect('{"b":2}');
    expect(LocalAssistant.comparison(a,b,uk:false),contains('does not prove'));
  });
  test('unknown scope rejected', () {
    expect(()=>LocalAssistant.summary({'scope':'other'},uk:false),throwsFormatException);
  });
  test('help is restricted to fixed topics', () {
    expect(LocalAssistant.help('depth',uk:true),contains('глибину 0'));
    expect(()=>LocalAssistant.help('unknown',uk:false),throwsFormatException);
  });
}
