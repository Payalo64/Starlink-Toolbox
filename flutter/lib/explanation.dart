import 'app_version.dart';

class Explanation {
  static String text(Map<String, dynamic> r, {required bool uk}) {
    if (r['scope'] != 'structure-only') throw const FormatException('scope');
    String t(String u, String e) => uk ? u : e;
    final q = r['quality'] as Map;
    final lines = <String>[
      'STARLINK TOOLBOX — $appVersion Alpha',
      t('Структурний звіт JSON', 'JSON structure report'), '',
      t('Вузли', 'Nodes') + ': ' + r['nodes'].toString(),
      t('Ключі', 'Keys') + ': ' + r['keys'].toString(),
      t('Глибина', 'Depth') + ': ' + r['depth'].toString(),
      t('Порожні об’єкти', 'Empty objects') + ': ' + q['emptyObjects'].toString(),
      t('Порожні масиви', 'Empty arrays') + ': ' + q['emptyArrays'].toString(),
      t('Порожні рядки', 'Empty strings') + ': ' + q['emptyStrings'].toString(),
      t('Числа поза діапазоном', 'Non-finite numbers') + ': ' + q['nonFiniteNumbers'].toString(), '',
      t('Вузли включають корінь і вкладені значення. Глибина кореня дорівнює нулю.', 'Nodes include the root and nested values. Root depth is zero.'),
      if (['emptyObjects','emptyArrays','emptyStrings'].any((k) => (q[k] as int) > 0))
        t('Порожні значення можуть бути допустимими.', 'Empty values may be valid.'),
      if ((q['nonFiniteNumbers'] as int) > 0)
        t('Частина чисел не представлена скінченним числом.', 'Some numbers are not representable as finite numbers.'),
      t('Це не оцінка справності обладнання.', 'This is not an equipment health assessment.'),
    ];
    return lines.join('\n') + '\n';
  }
}
