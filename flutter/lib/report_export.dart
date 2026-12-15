import 'dart:convert';
import 'app_version.dart';
import 'history.dart';

/// File exports use a strict allowlist of three aggregate counters.
class ReportExport {
  static String json(Object? report) => const JsonEncoder.withIndent('  ').convert({
    'scope':'structure-only-summary',
    ...HistoryStore.summary(report),
  }) + '\n';

  static String text(Object? report, {required bool uk}) {
    final r = HistoryStore.summary(report);
    return [
      'STARLINK TOOLBOX — $appVersion Alpha',
      uk ? 'Структурний звіт JSON' : 'JSON structure report',
      '',
      (uk ? 'Вузли: ' : 'Nodes: ') + r['nodes'].toString(),
      (uk ? 'Ключі: ' : 'Keys: ') + r['keys'].toString(),
      (uk ? 'Глибина: ' : 'Depth: ') + r['depth'].toString(),
      '',
      uk ? 'Це не оцінка справності обладнання.' : 'This is not an equipment health assessment.',
      uk ? 'Агреговані дані також можуть бути чутливими.' : 'Aggregate data may still be sensitive.',
    ].join('\n') + '\n';
  }

  static String csv(List<Map<String,int>> rows) {
    final validated = rows.take(HistoryStore.limit).map(HistoryStore.summary);
    return ['nodes,keys,depth', for(final r in validated)
      [r['nodes'],r['keys'],r['depth']].join(',')].join('\r\n') + '\r\n';
  }
}
