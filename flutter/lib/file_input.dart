import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

/// Bound both bytes and idle time. No filenames or raw contents in errors.
Future<String> readJsonText(Stream<List<int>> stream, int limit, {
  Duration idleTimeout = const Duration(seconds:15),
}) async {
  final bytes = BytesBuilder(copy:true);
  try {
    await for (final chunk in stream.timeout(idleTimeout)) {
      if (chunk.length > limit - bytes.length) throw const FormatException('size');
      bytes.add(chunk);
    }
  } on TimeoutException {
    throw const FormatException('timeout');
  }
  try {
    return utf8.decode(bytes.takeBytes());
  } on FormatException {
    throw const FormatException('invalid');
  }
}
