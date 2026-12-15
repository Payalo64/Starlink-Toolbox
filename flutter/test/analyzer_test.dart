import 'package:flutter_test/flutter_test.dart';
import 'package:starlink_toolbox/analyzer.dart';
import 'dart:convert';
void main() {
  test('counts and depth', () {final r=Analyzer.inspect('{"x":[1,null,true]}');expect(r['nodes'],5);expect(r['depth'],2);expect(r['keys'],1);});
  test('array root',()=>expect(Analyzer.inspect('[]')['rootType'],'array'));
  test('invalid/scalar',(){for(final s in ['{','1','null','"a"']) {expect(()=>Analyzer.inspect(s),throwsFormatException);}});
  test('UTF-8 BOM',()=>expect(Analyzer.inspect('\uFEFF{}')['nodes'],1));
  test('privacy',(){final r=jsonEncode(Analyzer.inspect('{"secret_name":"secret_value"}'));expect(r, isNot(contains('secret_name')));expect(r,isNot(contains('secret_value')));});
  test('empty values',(){final q=Analyzer.inspect('{"x":{},"y":[],"z":""}')['quality'];expect(q['emptyObjects'],1);expect(q['emptyArrays'],1);expect(q['emptyStrings'],1);});
  test('depth cap',()=>expect(()=>Analyzer.inspect(List.filled(66,'[').join()+'0'+List.filled(66,']').join()),throwsFormatException));
  test('size cap',()=>expect(()=>Analyzer.inspect(List.filled(Analyzer.maxBytes+1,'a').join()),throwsFormatException));
  test('compare',()=>expect(Analyzer.compare(Analyzer.inspect('{}'),Analyzer.inspect('{"x":1}'))['summary']['nodes'],1));
}
