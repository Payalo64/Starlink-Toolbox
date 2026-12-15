import 'package:flutter_test/flutter_test.dart';
import 'package:starlink_toolbox/user_guide.dart';

void main() {
  test('guide includes all seven sections in both languages', () {
    for(final uk in [true,false]) {
      final sections=UserGuide.sections(uk:uk,android:true);
      expect(sections.length,7);
      expect(sections.every((s)=>s.$1.isNotEmpty&&s.$2.isNotEmpty),isTrue);
    }
  });
  test('desktop guide does not promise PDF export', () {
    final section=UserGuide.sections(uk:false,android:false).firstWhere((s)=>s.$1=='Export');
    expect(section.$2,contains('PDF is Android-only'));
  });
  test('guide explains the offline scope', () {
    final text=UserGuide.sections(uk:false,android:true).map((s)=>s.$2).join(' ');
    expect(text,contains('not equipment diagnosis'));
    expect(text,contains('5 MiB'));
    expect(text,contains('30 records'));
  });
}
