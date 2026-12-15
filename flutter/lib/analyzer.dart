import 'dart:convert';

class Analyzer {
  static const maxBytes = 5 * 1024 * 1024;
  static const maxNodes = 100000;
  static const maxDepth = 64;
  static const groups = {
    'device': ['deviceinfo','dishinfo','routerinfo','device','hardwareversion','softwareversion'],
    'dish': ['dish','dishstatus','dishgetstatus'],
    'router': ['router','routerstatus','routergetstatus'],
    'alerts': ['alerts','alert','errors','warnings'],
    'status': ['status','getstatus','devicestatus'],
    'diagnostics': ['debugdata','diagnostics','debug','diagnosticdata'],
  };
  static void checkNesting(String source) {
    var depth = 0;
    var quoted = false, escaped = false;
    for (final c in source.codeUnits) {
      if (quoted) {
        if (escaped) { escaped = false; }
        else if (c == 92) { escaped = true; }
        else if (c == 34) { quoted = false; }
        continue;
      }
      if (c == 34) { quoted = true; }
      else if (c == 123 || c == 91) {
        if (++depth > maxDepth + 1) throw const FormatException('complex');
      } else if (c == 125 || c == 93) { depth--; }
    }
  }
  static Map<String, dynamic> inspect(String source) {
    if (utf8.encode(source).length > maxBytes) throw const FormatException('size');
    checkNesting(source);
    dynamic root;
    try { root = jsonDecode(source.replaceFirst(RegExp(r'^\uFEFF'), '')); }
    on FormatException { throw const FormatException('invalid'); }
    if (root is! Map && root is! List) throw const FormatException('scalar');
    final counts = {for (final k in ['object','array','string','number','boolean','null']) k: 0};
    final found = {for (final k in groups.keys) k: 0};
    final quality = {for (final k in ['emptyObjects','emptyArrays','emptyStrings','nonFiniteNumbers']) k: 0};
    final levels = <int>[];
    final stack = <(dynamic, int)>[(root, 0)];
    var nodes = 0, keys = 0, depth = 0;
    while (stack.isNotEmpty) {
      final (value, d) = stack.removeLast();
      if (++nodes > maxNodes || d > maxDepth) throw const FormatException('complex');
      if (d > depth) depth = d;
      while (levels.length <= d) { levels.add(0); }
      levels[d]++;
      final type = value == null ? 'null' : value is Map ? 'object' : value is List ? 'array' : value is String ? 'string' : value is bool ? 'boolean' : 'number';
      counts[type] = counts[type]! + 1;
      if (value is Map) {
        if (value.isEmpty) quality['emptyObjects'] = quality['emptyObjects']! + 1;
        for (final entry in value.entries) {
          keys++;
          final normalized = entry.key.toString().toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
          for (final group in groups.entries) {
            if (group.value.contains(normalized)) found[group.key] = found[group.key]! + 1;
          }
          stack.add((entry.value, d + 1));
        }
      } else if (value is List) {
        if (value.isEmpty) quality['emptyArrays'] = quality['emptyArrays']! + 1;
        for (final child in value) { stack.add((child, d + 1)); }
      } else if (value is String && value.isEmpty) {
        quality['emptyStrings'] = quality['emptyStrings']! + 1;
      } else if (value is num && !value.isFinite) {
        quality['nonFiniteNumbers'] = quality['nonFiniteNumbers']! + 1;
      }
    }
    return {'format':'JSON','version':'0.7.0-alpha','scope':'structure-only','rootType':root is Map ? 'object' : 'array','nodes':nodes,'keys':keys,'depth':depth,'counts':counts,'found':found,'quality':quality,'levels':levels};
  }
  static Map<String, dynamic> compare(Map<String,dynamic> a, Map<String,dynamic> b) {
    Map<String,int> delta(Map x, Map y) => {for (final k in x.keys) k.toString(): (y[k] as int) - (x[k] as int)};
    return {'scope':'structure-only-delta','version':'0.7.0-alpha','summary':{for(final k in ['nodes','keys','depth']) k: (b[k] as int)-(a[k] as int)},'counts':delta(a['counts'] as Map,b['counts'] as Map),'quality':delta(a['quality'] as Map,b['quality'] as Map)};
  }
}
