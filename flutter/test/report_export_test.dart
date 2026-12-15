import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:starlink_toolbox/report_export.dart';

void main() {
  const summary = {'nodes':3,'keys':1,'depth':2};
  test('JSON export contains only the allowed counters', () {
    expect(jsonDecode(ReportExport.json({...summary,'private':'secret'})),
      {'scope':'structure-only-summary',...summary});
  });
  test('Ukrainian text has Cyrillic labels and no unexpected data', () {
    final s = ReportExport.text({...summary,'secret':42},uk:true);
    expect(s,contains('Вузли: 3'));
    expect(s,isNot(contains('secret')));
    expect(s,contains('не оцінка справності'));
  });
  test('English text identifies limitations', () {
    expect(ReportExport.text(summary,uk:false),contains('not an equipment health assessment'));
  });
  test('CSV preserves order and columns', () {
    expect(ReportExport.csv([summary,{'nodes':1,'keys':0,'depth':0}]),
      'nodes,keys,depth\r\n3,1,2\r\n1,0,0\r\n');
  });
  test('CSV is bounded and rejects invalid rows', () {
    expect(ReportExport.csv(List.filled(40,summary)).trim().split('\r\n').length,31);
    expect(()=>ReportExport.csv([{'nodes':0,'keys':0,'depth':0}]),throwsFormatException);
  });
}
