import 'package:flutter_test/flutter_test.dart';
import 'package:starlink_toolbox/history.dart';
void main() {
  const good = {'nodes':3,'keys':1,'depth':2};
  test('history whitelist',()=>expect(HistoryStore.summary({...good,'private':'hidden'}),good));
  test('partial recovery',()=>expect(HistoryStore.restore('[{"nodes":3,"keys":1,"depth":2},null]'),[good]));
  test('invalid counts',()=>expect(()=>HistoryStore.summary({...good,'nodes':0}),throwsFormatException));
  test('round trip',()=>expect(HistoryStore.restore(HistoryStore.encode([good])),[good]));
  test('bounded records',()=>expect(HistoryStore.restore(HistoryStore.encode(List.filled(40,good))).length,30));
}
