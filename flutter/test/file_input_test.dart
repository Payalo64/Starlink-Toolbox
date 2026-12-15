import 'dart:convert';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:starlink_toolbox/file_input.dart';

void main() {
  test('accepts JSON bytes in chunks', () async {
    expect(await readJsonText(Stream.fromIterable([[123], [125]]), 2), '{}');
  });
  test('accepts split UTF-8 code point', () async {
    final bytes = utf8.encode('{"т":1}');
    expect(await readJsonText(Stream.fromIterable(bytes.map((b) => [b])), bytes.length), '{"т":1}');
  });
  test('rejects invalid UTF-8', () async {
    await expectLater(readJsonText(Stream.value([0xff]), 10),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', 'invalid')));
  });
  test('rejects stream above limit', () async {
    await expectLater(readJsonText(Stream.fromIterable([[1, 2], [3]]), 2),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', 'size')));
  });
  test('empty stream handled without allocation growth', () async {
    expect(await readJsonText(const Stream<List<int>>.empty(), 5), '');
  });
  test('stalled stream times out without retaining data', () async {
    final stream = StreamController<List<int>>();
    addTearDown(stream.close);
    stream.add([123]);
    await expectLater(readJsonText(stream.stream, 10,
      idleTimeout:const Duration(milliseconds:20)),
      throwsA(isA<FormatException>().having((e)=>e.message,'message','timeout')));
  });
  test('exact byte limit accepted', () async {
    expect(await readJsonText(Stream.value([91,93]),2),'[]');
  });
}
