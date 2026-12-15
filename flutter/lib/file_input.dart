import 'dart:convert';

/// Decode locally, enforcing the limit even when the reported file size is wrong.
Future<String> readJsonText(Stream<List<int>> stream, int limit) async {
  final bytes = <int>[];
  await for (final chunk in stream) {
    if (chunk.length > limit - bytes.length) throw const FormatException('size');
    bytes.addAll(chunk);
  }
  try {
    return utf8.decode(bytes);
  } on FormatException {
    throw const FormatException('invalid');
  }
}
