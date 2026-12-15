import 'dart:convert';

class HistoryStore {
  static const key = 'toolbox.structure.history.v1';
  static const limit = 30;
  static const fields = ['nodes', 'keys', 'depth'];
  static Map<String,int> summary(Object? value) {
    if (value is! Map) throw const FormatException('history');
    final out = <String,int>{};
    for (final field in fields) {
      final n = value[field];
      if (n is! int || n < 0 || n > 100000) throw const FormatException('history');
      out[field] = n;
    }
    if (out['nodes']! < 1 || out['keys']! >= out['nodes']! || out['depth']! > 64 || out['depth']! >= out['nodes']!) {
      throw const FormatException('history');
    }
    return out;
  }
  static List<Map<String,int>> restore(String? raw) {
    if (raw == null || raw.length > 16384) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final valid = <Map<String,int>>[];
      for (final item in decoded.take(limit)) {
        try { valid.add(summary(item)); } on FormatException { continue; }
      }
      return valid;
    } catch (_) { return []; }
  }
  static String encode(List<Map<String,int>> rows) => jsonEncode(rows.take(limit).map(summary).toList());
}
