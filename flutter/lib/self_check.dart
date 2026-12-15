import 'dart:convert';
import 'analyzer.dart';
import 'history.dart';
import 'local_assistant.dart';
import 'report_database.dart';
import 'report_export.dart';

enum CheckState { passed, failed, skipped }

class CheckResult {
  final String id;
  final CheckState state;
  const CheckResult(this.id, this.state);
}

class SelfCheck {
  static Future<List<CheckResult>> run({
    Future<ReportDatabase> Function()? openTemporaryDatabase,
  }) async {
    final results = <CheckResult>[];
    Future<void> check(String id, Future<bool> Function() operation) async {
      try {
        results.add(CheckResult(id, await operation() ? CheckState.passed : CheckState.failed));
      } catch (_) {
        results.add(CheckResult(id, CheckState.failed));
      }
    }

    await check('json', () async {
      final r = Analyzer.inspect('{"demo":[1,null]}');
      return r['nodes']==4 && r['keys']==1 && r['depth']==2;
    });
    await check('invalid', () async {
      try { Analyzer.inspect('{'); } on FormatException catch(e) {
        return e.message=='invalid';
      }
      return false;
    });
    await check('compare', () async {
      final a=Analyzer.inspect('[]'), b=Analyzer.inspect('[1,2]');
      final delta=Analyzer.compare(a,b)['summary'] as Map;
      return delta['nodes']==2 && delta['depth']==1 && delta['keys']==0;
    });
    await check('export', () async {
      final r=Analyzer.inspect('{"fixture":"synthetic"}');
      final decoded=jsonDecode(ReportExport.json(r)) as Map;
      return decoded.length==4 && decoded['scope']=='structure-only-summary' &&
        decoded['nodes']==2 && decoded['keys']==1 && decoded['depth']==1 &&
        ReportExport.csv([HistoryStore.summary(r)])=='nodes,keys,depth\r\n2,1,1\r\n';
    });
    await check('assistant', () async {
      final a=Analyzer.inspect('{"a":1}'), b=Analyzer.inspect('{"b":2}');
      return LocalAssistant.comparison(a,b,uk:false).contains('does not prove');
    });

    if(openTemporaryDatabase==null) {
      results.add(const CheckResult('sqlite',CheckState.skipped));
    } else {
      await check('sqlite', () async {
        final db=await openTemporaryDatabase();
        try {
          const row={'nodes':3,'keys':1,'depth':2};
          await db.replace([row]);
          final read=await db.load();
          final ok=read.length==1 && HistoryStore.fields.every((k)=>read.single[k]==row[k]);
          await db.replace([]);
          return ok && (await db.load()).isEmpty;
        } finally {
          await db.close();
        }
      });
    }
    return List.unmodifiable(results);
  }
}
