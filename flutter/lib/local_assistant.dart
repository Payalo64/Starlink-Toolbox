import 'history.dart';

/// Deterministic explanations of aggregate JSON structure only.
/// No model, external requests, identifiers, or equipment-health inference.
class LocalAssistant {
  static String summary(Map<String,dynamic> report, {required bool uk}) {
    if (report['scope'] != 'structure-only') throw const FormatException('scope');
    final r = HistoryStore.summary(report);
    String t(String u,String e)=>uk?u:e;
    final lines = <String>[
      t('Структурні показники','Structure metrics'),
      t('Вузли: ','Nodes: ')+r['nodes'].toString(),
      t('Ключі: ','Keys: ')+r['keys'].toString(),
      t('Глибина: ','Depth: ')+r['depth'].toString(),
      t('Корінь враховано як один вузол.','The root counts as one node.'),
      t('Лічильники не визначають вміст або правильність схеми.','Counts do not establish content or schema validity.'),
    ];
    if(r['depth']==0) {
      lines.add(t('Кореневий об’єкт або масив не має дочірніх вузлів.','The root object or array has no child nodes.'));
    }
    return lines.join('\n');
  }

  static String comparison(Map<String,dynamic> baseline, Map<String,dynamic> current,{required bool uk}) {
    if(baseline['scope']!='structure-only'||current['scope']!='structure-only') {
      throw const FormatException('scope');
    }
    final a=HistoryStore.summary(baseline), b=HistoryStore.summary(current);
    String t(String u,String e)=>uk?u:e;
    final lines=<String>[t('Поточний звіт мінус базовий','Current report minus baseline')];
    for(final k in HistoryStore.fields) {
      final d=b[k]!-a[k]!;
      final name=switch(k){
        'nodes'=>t('Вузли','Nodes'),
        'keys'=>t('Ключі','Keys'),
        _=>t('Глибина','Depth'),
      };
      lines.add(name+': '+(d>0?'+':'')+d.toString());
    }
    if(HistoryStore.fields.every((k)=>a[k]==b[k])) {
      lines.add(t('Три лічильники збігаються; це не доводить ідентичність файлів.',
        'The three counts match; this does not prove that the files are identical.'));
    }
    lines.add(t('Зміни лічильників не є діагностикою обладнання.',
      'Changes in counts do not diagnose equipment.'));
    return lines.join('\n');
  }

  static String help(String topic,{required bool uk}) {
    return switch(topic) {
      'nodes'=>uk?'Вузол — кожне значення JSON, включно з коренем.':'A node is every JSON value, including the root.',
      'keys'=>uk?'Ключі — властивості всіх об’єктів JSON. Елементи масиву не є ключами.':'Keys are properties of all JSON objects. Array elements are not keys.',
      'depth'=>uk?'Глибина — найбільша кількість переходів від кореня. Корінь має глибину 0.':'Depth is the maximum number of edges from the root. Root depth is 0.',
      'privacy'=>uk?'Помічник працює з агрегованими лічильниками. Вони теж можуть бути чутливими.':'The assistant uses aggregate counts. These can still be sensitive.',
      _=>throw const FormatException('topic'),
    };
  }
}
