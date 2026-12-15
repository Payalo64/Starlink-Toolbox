import 'dart:convert';
import 'dart:io';
import 'package:file_selector/file_selector.dart';
import 'file_input.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'analyzer.dart';
import 'app_version.dart';
import 'explanation.dart';
import 'history.dart';
import 'report_database.dart';
import 'platform_storage.dart';
import 'report_export.dart';
import 'local_assistant.dart';
import 'persistence_status.dart';
import 'self_check.dart';
import 'user_guide.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SharedPreferences? prefs;
  try { prefs = await SharedPreferences.getInstance(); } catch (_) {}
  ReportDatabase? reports;
  var initialHistory = <Map<String,int>>[];
  var databaseFailed = false;
  var legacyMigrationFailed = false;
  try {
    reports = await openPlatformReports();
    if (prefs != null) {
      try {
        await reports.migrateLegacy(prefs.getString(HistoryStore.key));
        // Delete the old copy only after SQLite commits the migration.
        if (!await prefs.remove(HistoryStore.key)) legacyMigrationFailed = true;
      } catch (_) {
        // A damaged legacy preference or a failed migration must not hide
        // existing SQLite rows. Leave the legacy copy untouched.
        legacyMigrationFailed = true;
      }
    }
    initialHistory = await reports.load();
  } catch (_) {
    databaseFailed = true;
    try { await reports?.close(); } catch (_) {}
    reports = null;
    // Do not revive potentially stale legacy records or overwrite the DB.
  }
  runApp(Toolbox(prefs:prefs, database:reports, initialHistory:initialHistory,
    databaseFailed:databaseFailed,legacyMigrationFailed:legacyMigrationFailed));
}
class Toolbox extends StatefulWidget {
  final SharedPreferences? prefs;
  final ReportDatabase? database;
  final List<Map<String,int>>? initialHistory;
  final bool databaseFailed;
  final bool legacyMigrationFailed;
  const Toolbox({super.key, this.prefs, this.database, this.initialHistory,
    this.databaseFailed = false, this.legacyMigrationFailed = false});
  @override State<Toolbox> createState() => _ToolboxState();
}
class _ToolboxState extends State<Toolbox> {
  bool uk = true, dark = true, busy = false;
  final persistence = PersistenceStatus();
  bool get storageFailed => persistence.historyFailed || widget.databaseFailed;
  int tab = 0;
  Map<String,dynamic>? report, baseline;
  bool reportIsDemo = false, baselineIsDemo = false;
  final history = <Map<String,int>>[];
  String? notice;
  Future<void> writes = Future<void>.value();
  @override void initState() {
    super.initState();
    persistence.historyFailed = widget.databaseFailed;
    // A bad preference must never hide valid SQLite history or prevent the
    // other preference from being restored.
    persistence.preferencesFailed = widget.prefs == null;
    try {
      uk = widget.prefs?.getBool('toolbox.uk') ?? true;
    } catch (_) { persistence.preferencesFailed = true; }
    try {
      dark = widget.prefs?.getBool('toolbox.dark') ?? true;
    } catch (_) { persistence.preferencesFailed = true; }
    try {
      history.addAll(widget.initialHistory ??
        HistoryStore.restore(widget.prefs?.getString(HistoryStore.key)));
    } catch (_) { persistence.historyFailed = true; }
  }
  String t(String u, String e) => uk ? u : e;
  String pretty(Object? v) => const JsonEncoder.withIndent('  ').convert(v);
  void persist({bool preferences = false, bool rows = false}) {
    final p = widget.prefs;
    final db = widget.database;
    final u = uk, d = dark;
    final snapshot = history.map(HistoryStore.summary).toList();
    setState(()=>persistence.begin(rows:rows));
    writes = writes.then((_) async {
      bool? preferencesOk, rowsOk;
      if (preferences) {
        try {
          if (p == null) { preferencesOk = false; }
          else {
            final a = await p.setBool('toolbox.uk', u);
            final b = await p.setBool('toolbox.dark', d);
            preferencesOk = a && b;
          }
        } catch (_) { preferencesOk = false; }
      }
      if (rows) {
        try {
          if (db != null) { await db.replace(snapshot); rowsOk = true; }
          else if (!widget.databaseFailed && p != null && widget.initialHistory == null) {
            rowsOk = snapshot.isEmpty ? await p.remove(HistoryStore.key)
              : await p.setString(HistoryStore.key, HistoryStore.encode(snapshot));
          } else { rowsOk = false; }
        } catch (_) { rowsOk = false; }
      }
      if (mounted) setState(()=>persistence.finish(preferencesOk:preferencesOk,rowsOk:rowsOk));
    });
  }
  void changePreferences({bool? language, bool? theme}) {
    setState(() { uk = language ?? uk; dark = theme ?? dark; });
    persist(preferences:true);
  }
  Future<void> analyze(Future<String?> Function() load, {bool demo = false}) async {
    if (busy) return;
    setState(() { busy = true; notice = null; });
    try {
      final source = await load();
      if (source == null) return;
      final r = await compute(Analyzer.inspect, source);
      if (mounted) setState(() { report = r; reportIsDemo = demo; notice = 'ok'; });
    } catch (e) {
      if (mounted) setState(() { report = null; reportIsDemo = false; notice = e is FormatException ? e.message : 'read'; });
    } finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> pick() => analyze(() async {
    const jsonType = XTypeGroup(label: 'JSON', extensions: ['json'], mimeTypes: ['application/json', 'text/plain']);
    final file = await openFile(acceptedTypeGroups: [jsonType]);
    if (file == null) return null;
    if (await file.length().timeout(const Duration(seconds:15),onTimeout:()=>throw const FormatException('timeout')) > Analyzer.maxBytes) throw const FormatException('size');
    return readJsonText(file.openRead(), Analyzer.maxBytes);
  });
  String message(String code) => switch(code) {
    'ok' => t('Структуру проаналізовано. Це не оцінка справності.', 'Structure analyzed. This is not a health assessment.'),
    'size' => t('Файл перевищує 5 МіБ.', 'File exceeds 5 MiB.'),
    'timeout' => t('Читання файлу перервано: джерело не відповідає.', 'File reading stopped: source did not respond.'),
    'complex' => t('JSON надто складний.', 'JSON is too complex.'),
    'scalar' => t('Очікується об’єкт або масив.', 'Expected an object or array.'),
    'invalid' => t('Некоректний JSON або UTF-8.', 'Invalid JSON or UTF-8.'),
    _ => t('Не вдалося прочитати файл.', 'Unable to read file.'),
  };
  Widget panel(String heading, List<Widget> children) => Card(child: Padding(padding:const EdgeInsets.all(16),
    child:Column(crossAxisAlignment:CrossAxisAlignment.stretch, children:[
      Text(heading,style:const TextStyle(fontSize:18,fontWeight:FontWeight.w600)),
      const SizedBox(height:12),...children
    ])));
  Widget copyButton(String label, String? value) => Builder(builder:(context) => OutlinedButton.icon(
    icon:const Icon(Icons.copy),label:Text(label),onPressed:value==null?null:() async {
      bool ok = true;
      try { await Clipboard.setData(ClipboardData(text:value)); } catch (_) { ok = false; }
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(ok?t('Скопійовано','Copied'):t('Помилка копіювання','Copy failed'))));
    }));
  Widget dashboardTile(IconData icon, String label, String value, String detail) =>
    Card.outlined(margin:const EdgeInsets.all(2),child:Padding(
      padding:const EdgeInsets.all(9),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[
          Icon(icon,size:16),const SizedBox(width:5),
          Expanded(child:Text(label,style:const TextStyle(fontSize:12))),
        ]),
        const SizedBox(height:4),
        Text(value,style:const TextStyle(fontSize:19,fontWeight:FontWeight.w600)),
        Text(detail,style:const TextStyle(fontSize:11)),
      ])));
  Widget dashboardStatus() => Builder(builder:(context){
    final colors = Theme.of(context).colorScheme;
    final storageOk = (widget.database != null || widget.prefs != null) && !storageFailed && !persistence.historyPending;
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Card(color:colors.secondaryContainer,child:Padding(padding:const EdgeInsets.all(10),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[Icon(Icons.shield_outlined,color:colors.onSecondaryContainer),
            const SizedBox(width:8),Expanded(child:Text(t('Офлайн-режим','Offline mode'),
              style:TextStyle(fontSize:15,fontWeight:FontWeight.bold,color:colors.onSecondaryContainer)))]),
          const SizedBox(height:6),
          Text(t('Локальний аналіз. Без підключення до обладнання.',
            'Local analysis. No equipment connection.'),
            style:TextStyle(fontSize:12,color:colors.onSecondaryContainer)),
        ]))),
      LayoutBuilder(builder:(ctx,c){
        final tiles = [
          dashboardTile(Icons.description_outlined,t('Поточний звіт','Current report'),
            report==null?'—':report!['nodes'].toString(),
            report==null?t('Не імпортовано','Not imported'):t('Вузли JSON','JSON nodes')),
          dashboardTile(Icons.history,t('Збережені звіти','Saved reports'),
            history.length.toString()+'/30',t('Локальна історія','Local history')),
          dashboardTile(Icons.compare_arrows,t('Базовий звіт','Baseline'),
            baseline==null?'—':baseline!['nodes'].toString(),
            baseline==null?t('Не вибрано','Not selected'):t('Вузли JSON','JSON nodes')),
          dashboardTile(Icons.storage_outlined,t('Сховище','Storage'),
            storageOk?t('Доступне','Available'):t('Сеанс','Session'),
            storageOk?(widget.database!=null?'SQLite':t('Локальні записи','Local records')):t('Без гарантії збереження','Persistence unconfirmed')),
        ];
        final columns=c.maxWidth>=680?4:c.maxWidth>=280?2:1;
        final width=(c.maxWidth-(columns-1)*4)/columns;
        return Wrap(spacing:4,runSpacing:4,children:[
          for(final tile in tiles) SizedBox(width:width,child:tile)
        ]);
      }),
    ]);
  });
  Widget quickAccess() => panel(t('Швидкий доступ','Quick access'),[
    ListTile(leading:const Icon(Icons.compare_arrows),title:Text(t('Порівняти структури','Compare structures')),
      subtitle:Text(t('Вибір базового звіту','Select a baseline report')),trailing:const Icon(Icons.chevron_right),
      onTap:()=>setState(()=>tab=1)),
    ListTile(leading:const Icon(Icons.description_outlined),title:Text(t('Відкрити звіти','Open reports')),
      subtitle:Text(t('Агреговані дані та копіювання','Aggregate data and copying')),trailing:const Icon(Icons.chevron_right),
      onTap:()=>setState(()=>tab=2)),
    ListTile(leading:const Icon(Icons.history),title:Text(t('Переглянути історію','View history')),
      subtitle:Text(t('Збережені структурні звіти','Saved structure reports')),trailing:const Icon(Icons.chevron_right),
      onTap:()=>setState(()=>tab=3)),
  ]);
  String assistantTopic = 'nodes';
  Widget assistantHelp() => panel(t('Довідка помічника','Assistant help'),[
    Text(t('Локальні правила, без ШІ-моделі та мережевих запитів.','Local rules, no AI model or network requests.')),
    Wrap(spacing:6,runSpacing:4,children:[
      for(final topic in ['nodes','keys','depth','privacy'])
        ChoiceChip(label:Text(switch(topic){
          'nodes'=>t('Вузли','Nodes'),'keys'=>t('Ключі','Keys'),
          'depth'=>t('Глибина','Depth'),_=>t('Приватність','Privacy')}),
          selected:assistantTopic==topic,onSelected:(_)=>setState(()=>assistantTopic=topic)),
    ]),
    SelectableText(LocalAssistant.help(assistantTopic,uk:uk)),
    if(report!=null)...[
      const Divider(),
      SelectableText(LocalAssistant.summary(report!,uk:uk)),
    ],
  ]);
  Widget structuralQuality(Map<String,dynamic> data) {
    final quality = data['quality'] as Map;
    final levels = (data['levels'] as List).cast<int>();
    final peak = levels.fold<int>(1,(max,n)=>n>max?n:max);
    return panel(t('Якість структури','Structure quality'),[
      Text(t('Лише властивості JSON, не діагноз обладнання.',
        'JSON properties only, not an equipment diagnosis.')),
      for(final entry in quality.entries) ListTile(dense:true,
        title:Text(switch(entry.key){
          'emptyObjects'=>t('Порожні об’єкти','Empty objects'),
          'emptyArrays'=>t('Порожні масиви','Empty arrays'),
          'emptyStrings'=>t('Порожні рядки','Empty strings'),
          'nonFiniteNumbers'=>t('Нескінченні числа','Non-finite numbers'),
          _=>entry.key.toString(),
        }),trailing:Text(entry.value.toString())),
      const Divider(),
      Text(t('Розподіл вузлів за глибиною','Nodes by depth'),
        style:const TextStyle(fontWeight:FontWeight.bold)),
      for(var i=0;i<levels.length;i++) Padding(
        padding:const EdgeInsets.symmetric(vertical:4),
        child:Row(children:[
          SizedBox(width:32,child:Text(i.toString())),
          Expanded(child:LinearProgressIndicator(
            value:levels[i]/peak,
            semanticsLabel:t('Рівень','Level')+' '+i.toString(),
            semanticsValue:levels[i].toString())),
          const SizedBox(width:8),
          SizedBox(width:56,child:Text(levels[i].toString(),textAlign:TextAlign.end)),
        ])),
    ]);
  }
  Widget overview() => Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    dashboardStatus(),
    panel(t('Локальний аналіз JSON','Local JSON analysis'),[
      Text(t('Офлайн. Лише структура, без оцінки стану обладнання.','Offline. Structure only, no equipment health assessment.')),
      const SizedBox(height:12),
      Wrap(spacing:8,runSpacing:8,children:[
        FilledButton.icon(onPressed:busy?null:pick,icon:const Icon(Icons.file_open),label:Text(t('Імпорт JSON','Import JSON'))),
        OutlinedButton(onPressed:busy?null:()=>analyze(() async=>'{"example":{"a":1,"b":[],"c":null}}',demo:true),child:Text(t('Синтетичне демо','Synthetic demo'))),
        TextButton(onPressed:busy||(report==null&&baseline==null&&notice==null)?null:()=>setState((){report=null;baseline=null;reportIsDemo=false;baselineIsDemo=false;notice=null;}),child:Text(t('Очистити','Clear')))
      ]),
      if(busy) const LinearProgressIndicator(),
      if(notice!=null) Text(message(notice!)),
      if(report!=null && reportIsDemo) Text(t('Синтетичний звіт — не дані обладнання.','Synthetic report — not equipment data.')),
    ]),
    if(report==null) panel(t('Перші кроки','Getting started'),[
      Text(t('1. Імпортуй JSON або відкрий синтетичне демо.',
        '1. Import JSON or open the synthetic demo.')),
      const SizedBox(height:6),
      Text(t('2. Переглянь структурний звіт і за потреби збережи його в історії.',
        '2. Review the structure report and optionally save it to history.')),
    ]),
    if(report!=null) panel(t('Структура','Structure'),[
      Wrap(spacing:18,runSpacing:8,children:[for(final k in ['nodes','keys','depth']) Column(children:[
        Text(report![k].toString(),style:const TextStyle(fontSize:28)),
        Text(switch(k){'nodes'=>t('Вузли','Nodes'),'keys'=>t('Ключі','Keys'),_=>t('Глибина','Depth')})
      ])]),
      for(final e in (report!['counts'] as Map).entries) ListTile(dense:true,title:Text(switch(e.key){'object'=>t('Об’єкти','Objects'),'array'=>t('Масиви','Arrays'),'string'=>t('Рядки','Strings'),'number'=>t('Числа','Numbers'),'boolean'=>t('Логічні значення','Booleans'),'null'=>t('Null-значення','Null values'),_=>e.key.toString()}),trailing:Text(e.value.toString()))
    ]),
    if(report!=null) structuralQuality(report!),
    if(report!=null) panel(t('Локальний помічник','Local assistant'),[
      SelectableText(Explanation.text(report!,uk:uk)),
      copyButton(t('Копіювати TXT','Copy TXT'),Explanation.text(report!,uk:uk))
    ]),
    assistantHelp(),
    panel(t('Інженерні довідники','Technical references'),[
      for(final (index,label,icon) in <(int,String,IconData)>[
        (0,t('Каталог моделей','Model catalog'),Icons.devices_outlined),
        (1,t('Довідник повідомлень','Status message reference'),Icons.info_outline),
        (2,t('Довідка про прошивки','Firmware reference'),Icons.system_update_alt),
      ]) ListTile(leading:Icon(icon),title:Text(label),trailing:const Icon(Icons.chevron_right),
        onTap:()=>setState((){referenceSection=index;tab=5;})),
    ]),
    quickAccess(),
  ]);
  Widget comparisonMetrics(Map<String,dynamic> a, Map<String,dynamic> b) {
    final rows = <(String,int,int)>[
      for(final key in ['nodes','keys','depth'])
        (switch(key){'nodes'=>t('Вузли','Nodes'),'keys'=>t('Ключі','Keys'),
          _=>t('Глибина','Depth')},a[key] as int,b[key] as int),
      for(final key in ['object','array','string','number','boolean','null'])
        (switch(key){'object'=>t('Об’єкти','Objects'),'array'=>t('Масиви','Arrays'),
          'string'=>t('Рядки','Strings'),'number'=>t('Числа','Numbers'),
          'boolean'=>t('Логічні значення','Booleans'),_=>t('Null-значення','Null values')},
          (a['counts'] as Map)[key] as int,(b['counts'] as Map)[key] as int),
    ];
    String rootLabel(Object? v)=>v=='object'?t('Об’єкт','Object'):t('Масив','Array');
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(t('База → Поточний звіт','Baseline → Current report'),
        style:const TextStyle(fontWeight:FontWeight.bold)),
      Text(t('Тип кореня: ','Root type: ')+rootLabel(a['rootType'])+' → '+rootLabel(b['rootType'])),
      for(final (label,before,after) in rows)
        ListTile(dense:true,contentPadding:EdgeInsets.zero,
          title:Text(label),
          subtitle:Text('$before → $after'),
          trailing:Text(after>before?'+${after-before}':'${after-before}')),
      Text(t('Нульова різниця не доводить ідентичність вмісту.',
        'Zero difference does not establish identical content.')),
    ]);
  }
  Widget comparison()=>panel(t('Порівняння структури','Structure comparison'),[
    Text(t('Зафіксуйте базу, потім імпортуйте інший файл.','Set the baseline, then import another file.')),
    FilledButton(onPressed:report==null||busy?null:()=>setState((){baseline=report;baselineIsDemo=reportIsDemo;}),child:Text(t('Зафіксувати базу','Set baseline'))),
    OutlinedButton(onPressed:baseline==null?null:()=>setState((){baseline=null;baselineIsDemo=false;}),child:Text(t('Скинути базу','Reset baseline'))),
    if(baseline!=null&&report!=null)...[
      const Divider(),
      if(baselineIsDemo || reportIsDemo) Text(t('Порівняння містить синтетичні дані.','Comparison includes synthetic data.')),
      SelectableText(LocalAssistant.comparison(baseline!,report!,uk:uk)),
      copyButton(t('Копіювати пояснення','Copy explanation'),LocalAssistant.comparison(baseline!,report!,uk:uk)),
      comparisonMetrics(baseline!,report!),
      ExpansionTile(title:Text(t('Технічні подробиці JSON','Technical JSON details')),
        children:[SelectableText(pretty(Analyzer.compare(baseline!,report!)))]),
    ]
  ]);
  bool exporting = false;
  static const exportChannel = MethodChannel('ua.payalnik.toolbox/export');
  Widget saveFileButton(String format, String? value) => Builder(builder:(ctx) =>
    OutlinedButton.icon(icon:const Icon(Icons.save_alt),
      label:Text(t('Зберегти файл','Save file')+' '+format.toUpperCase()),
      onPressed:value==null||exporting?null:() async {
        setState(()=>exporting=true);
        String? message;
        try {
          final bool? saved;
          if(Platform.isWindows || Platform.isLinux) {
            final destination = await getSaveLocation(
              suggestedName:'starlink-toolbox-report.'+format,
              acceptedTypeGroups:[XTypeGroup(label:format.toUpperCase(),extensions:[format])]);
            if(destination==null) {
              saved=false;
            } else {
              await XFile.fromData(utf8.encode(value),name:'starlink-toolbox-report.'+format)
                .saveTo(destination.path);
              saved=true;
            }
          } else {
            saved=await exportChannel.invokeMethod<bool>('saveReport',{'format':format,'text':value});
          }
          if(saved==true) message=t('Файл збережено','File saved');
        } catch (_) {
          message=t('Не вдалося зберегти файл','Unable to save file');
        } finally {
          if(mounted) setState(()=>exporting=false);
        }
        if(ctx.mounted&&message!=null) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(message)));
      }));
  Widget reports()=>panel(t('Структурний звіт','Structure report'),[
    Text(t('Лише агреговані лічильники; вони також можуть бути чутливими.','Aggregate counts only; these may still be sensitive.')),
    if(report!=null && reportIsDemo) Text(t('Синтетичний звіт — не дані обладнання.','Synthetic report — not equipment data.')),
    copyButton(t('Копіювати JSON','Copy JSON'),report==null?null:pretty(report)),
    Text(t('Файловий експорт містить лише три лічильники. Обери локальну папку; хмарний провайдер може синхронізувати файл.','File export contains only three counters. Choose a local folder; a cloud provider may sync the file.')),
    Wrap(spacing:8,runSpacing:8,children:[
      saveFileButton('json',report==null?null:ReportExport.json(report)),
      saveFileButton('txt',report==null?null:ReportExport.text(report,uk:uk)),
      if(Platform.isAndroid) saveFileButton('pdf',report==null?null:ReportExport.text(report,uk:uk)),
    ]),
    if(!Platform.isAndroid) Text(t('PDF поки доступний лише на Android.','PDF is currently Android-only.')),
    if(report!=null) SelectableText(pretty(report))
  ]);
  Widget historyPanel()=>panel(t('Історія','History'),[
    Text(t('До 30 записів, лише три лічильники. Ручне збереження.','Up to 30 entries, three counts only. Manual save.')),
    if(widget.database!=null) const Text('SQLite'),
    if(widget.legacyMigrationFailed) Text(t('Перенесення старої історії або очищення старої копії не підтверджено. Поточні записи SQLite доступні, якщо база відкрилася.',
      'Legacy history migration or cleanup is unconfirmed. Current SQLite records are available if the database opened.')),
    if(persistence.historyPending) Text(t('Запис історії триває…','Saving history…')),
    if(storageFailed) ...[
      Text(t('Збереження не підтверджено. Перевір сховище.','Persistence unconfirmed. Check storage.')),
      if(widget.database!=null) OutlinedButton(onPressed:persistence.historyPending?null:()=>persist(rows:true),
        child:Text(t('Повторити запис','Retry saving')))
      else Text(t('База історії не відкрилась. Записи діють лише до закриття програми; перезапусти її, щоб повторити спробу.',
        'History database did not open. Records last only until the app closes; restart it to try again.')),
    ],
    if(report!=null && reportIsDemo) Text(t('Синтетичні звіти не зберігаються в історії.','Synthetic reports are not saved to history.')),
    FilledButton(onPressed:report==null||busy||reportIsDemo?null:(){
      setState(() {history.insert(0,HistoryStore.summary(report)); if(history.length>30) history.removeLast();});
      persist(rows:true);
    },child:Text(t('Зберегти звіт','Save report'))),
    saveFileButton('csv',history.isEmpty?null:ReportExport.csv(history)),
    copyButton(t('Копіювати CSV','Copy CSV'),history.isEmpty?null:ReportExport.csv(history)),
    Builder(builder:(dialogContext)=>TextButton(onPressed:history.isEmpty?null:() async {
      final confirmed = await showDialog<bool>(context:dialogContext,builder:(ctx)=>AlertDialog(
        title:Text(t('Очистити історію?','Clear history?')),
        content:Text(t('Усі збережені структурні звіти буде видалено.','All saved structure reports will be deleted.')),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(t('Скасувати','Cancel'))),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(t('Видалити','Delete')))
        ]));
      if(confirmed==true && mounted){setState(history.clear);persist(rows:true);}
    },child:Text(t('Видалити історію','Clear history')))),
    for(final entry in history.asMap().entries) ListTile(
      title:Text(t('Вузли','Nodes')+': '+entry.value['nodes'].toString()),
      subtitle:Text(t('Ключі','Keys')+': '+entry.value['keys'].toString()+' · '+t('Глибина','Depth')+': '+entry.value['depth'].toString()),
      trailing:IconButton(icon:const Icon(Icons.delete_outline),tooltip:t('Видалити','Delete'),onPressed:(){setState(()=>history.removeAt(entry.key));persist(rows:true);}))
  ]);
  bool checkingModules=false;
  List<CheckResult>? checkResults;
  String checkLabel(String id)=>switch(id){
    'json'=>t('JSON-аналізатор','JSON analyzer'),
    'invalid'=>t('Відхилення некоректного JSON','Invalid JSON rejection'),
    'compare'=>t('Порівняння','Comparison'),
    'export'=>t('Формування звіту','Report generation'),
    'assistant'=>t('Локальний помічник','Local assistant'),
    _=>t('SQLite: тимчасова база','SQLite: temporary database'),
  };
  Future<void> runModuleChecks() async {
    if(checkingModules) return;
    setState((){checkingModules=true;checkResults=null;});
    try {
      final results=await SelfCheck.run(openTemporaryDatabase:openSelfCheckDatabase);
      if(mounted) setState(()=>checkResults=results);
    } finally {
      if(mounted) setState(()=>checkingModules=false);
    }
  }
  Widget moduleChecks()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Text(t('Самоперевірка модулів','Module self-check'),style:const TextStyle(fontWeight:FontWeight.bold)),
    Text(t('Синтетичні дані та тимчасова SQLite. Не перевіряє обладнання, реальні файли або PDF.','Synthetic data and temporary SQLite. Does not test equipment, real files or PDF.')),
    const SizedBox(height:6),
    OutlinedButton.icon(onPressed:checkingModules?null:runModuleChecks,
      icon:const Icon(Icons.fact_check_outlined),label:Text(t('Запустити перевірку','Run self-check'))),
    if(checkingModules) const LinearProgressIndicator(),
    if(checkResults!=null)...[
      Text(checkResults!.where((r)=>r.state==CheckState.passed).length.toString()+'/'+checkResults!.length.toString()+' '+t('пройдено','passed')),
      for(final r in checkResults!) ListTile(dense:true,
        leading:Icon(switch(r.state){CheckState.passed=>Icons.check_circle_outline,CheckState.failed=>Icons.error_outline,CheckState.skipped=>Icons.remove_circle_outline}),
        title:Text(checkLabel(r.id)),
        subtitle:Text(switch(r.state){
          CheckState.passed=>t('Пройдено','Passed'),
          CheckState.failed=>t('Помилка','Failed'),
          CheckState.skipped=>t('Пропущено','Skipped'),
        })),
    ],
  ]);
  int referenceSection = 0;
  Widget referenceHub() => Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Wrap(spacing:8,runSpacing:4,children:[
      for(final (index,label,icon) in <(int,String,IconData)>[
        (0,t('Обладнання','Equipment'),Icons.devices_outlined),
        (1,t('Повідомлення','Messages'),Icons.info_outline),
        (2,t('Прошивки','Firmware'),Icons.system_update_alt),
      ]) ChoiceChip(label:Text(label),avatar:Icon(icon,size:18),
        selected:referenceSection==index,
        onSelected:(_)=>setState(()=>referenceSection=index)),
    ]),
    switch(referenceSection){0=>equipmentReference(),1=>statusReference(),_=>firmwareReference()},
  ]);
  String normalizeReference(String value) => value.toLowerCase()
      .replaceAll(RegExp("[’'ʼ]"),'').replaceAll(RegExp(r'\s+'),' ').trim();
  bool referenceMatches(String query, List<String> fields) {
    final words=normalizeReference(query).split(' ').where((word)=>word.isNotEmpty);
    final text=normalizeReference(fields.join(' '));
    return words.every(text.contains);
  }
  Widget firmwareReference() => panel(t('Довідка про прошивки','Firmware reference'),[
    Text(t('Програмне забезпечення пристрою та версія мобільного застосунку — різні показники.',
      'Device firmware and mobile app version are different identifiers.')),
    ExpansionTile(title:Text(t('Автоматичні оновлення','Automatic updates')),children:[
      Padding(padding:const EdgeInsets.all(8),child:Text(t(
        'Виробник зазначає, що оновлення завантажуються та встановлюються автоматично. Цей довідник не визначає доступність конкретної версії.',
        'The manufacturer describes automatic firmware download and installation. This reference does not determine availability of a particular version.'))),
      const SelectableText('https://starlink.com/sb/support/article/44b964f6-a538-d7c1-b893-b02822f444b5'),
    ]),
    ExpansionTile(title:Text(t('Версія та статус оновлення','Version and update status')),children:[
      Padding(padding:const EdgeInsets.all(8),child:Text(t(
        'Перевіряти актуальні дані потрібно в офіційному застосунку або підтримці. Локальний довідник не має доступу до сервера оновлень.',
        'Consult the official app or support for current information. This offline reference cannot access update servers.'))),
      const SelectableText('https://starlink.com/us/support/article/5483745b-f8f0-d9c4-4d57-17c35a7c233a'),
    ]),
    Text(t('Немає завантаження, встановлення або зміни прошивок.',
      'No firmware downloading, installation or modification.')),
  ]);
  String statusQuery = '';
  Widget statusReference() {
    final entries = <(String,String,String,String,String)>[
      ('Booting','Запуск','Термінал повідомляє про запуск. Це не підтвердження поломки.',
        'The terminal reports startup. This does not establish a fault.',
        'https://starlink.com/us/support/article/718b444d-e8c2-eeee-c214-beecc96e44ae'),
      ('Searching','Пошук','Повідомлення про пошук з’єднання. Причину не можна визначити лише за назвою стану.',
        'The app reports a connection search. The label alone does not establish the cause.',
        'https://starlink.com/us/support/article/8dd04f1b-f7b3-882c-3827-a660c5fe48c7'),
      ('Disconnected','Від’єднано','Програма повідомляє про відсутність з’єднання.',
        'The app reports that it is disconnected.',
        'https://starlink.com/tt/support/article/8c2013d8-844d-75bc-ed2b-2d696a5834ed'),
    ];
    final results=entries.where((e)=>referenceMatches(statusQuery,[e.$1,e.$2,e.$3,e.$4]));
    return panel(t('Довідник повідомлень','Status message reference'),[
      Text(t('Ручний пошук публічних повідомлень. Без автоматичної діагностики або підключення.',
        'Manual lookup of public messages. No automatic diagnosis or connection.')),
      const SizedBox(height:8),
      TextFormField(key:const ValueKey('status-reference-search'),initialValue:statusQuery,
        decoration:InputDecoration(prefixIcon:const Icon(Icons.search),
          labelText:t('Пошук повідомлення','Find a status message')),
        onChanged:(v)=>setState(()=>statusQuery=v)),
      if(results.isEmpty) Text(t('Невідоме повідомлення','Unknown message')),
      for(final entry in results) ExpansionTile(
        key:ValueKey('status-'+entry.$1),
        title:Text(entry.$1),
        subtitle:Text(t(entry.$2,entry.$1== 'Booting'?'Startup':entry.$1=='Searching'?'Connection search':'Disconnected')),
        children:[
          Padding(padding:const EdgeInsets.all(8),child:Text(t(entry.$3,entry.$4))),
          Padding(padding:const EdgeInsets.all(8),child:SelectableText(entry.$5)),
        ]),
      Text(t('Джерело: Starlink Help Center. За невідомими повідомленнями звертайся до офіційної підтримки.',
        'Source: Starlink Help Center. Contact official support for unknown messages.')),
    ]);
  }
  String referenceQuery = '';
  Widget equipmentReference() {
    final entries = <(String,String,String)>[
      ('Standard', 'Стандартний комплект', 'Standard kit'),
      ('Standard Actuated', 'Стандартний комплект з механізмом позиціювання', 'Standard kit with actuated mount'),
      ('Mini', 'Компактний комплект', 'Compact kit'),
      ('Performance', 'Окрема серія комплектів Performance', 'Performance kit family'),
    ];
    final results=entries.where((e)=>referenceMatches(referenceQuery,[e.$1,e.$2,e.$3])).toList();
    return panel(t('Довідник обладнання','Equipment reference'),[
      Text(t('Каталог сімейств. Не визначає модель, ревізію або активацію автоматично.',
        'Family catalog. Does not automatically identify model, revision or activation.')),
      const SizedBox(height:8),
      TextFormField(key:const ValueKey('equipment-reference-search'),initialValue:referenceQuery,
        decoration:InputDecoration(prefixIcon:const Icon(Icons.search),
          labelText:t('Пошук моделі','Find a model')),
        onChanged:(v)=>setState(()=>referenceQuery=v)),
      if(results.isEmpty) Text(t('Збігів немає','No matches')),
      for(final entry in results) ListTile(contentPadding:EdgeInsets.zero,
        leading:const Icon(Icons.devices_outlined),title:Text(entry.$1),
        subtitle:Text(t(entry.$2,entry.$3))),
      const Divider(),
      Text(t('Джерело: офіційний довідник Starlink «What Starlink Kit do I have?»',
        'Source: official Starlink Help Center, “What Starlink Kit do I have?”')),
      const SelectableText('https://starlink.com/us/support/article/61d2f65f-85b8-a5b2-9bad-b3c2f27379d6'),
    ]);
  }
  Widget settings()=>panel(t('Налаштування','Settings'),[
    SwitchListTile(title:Text(t('Українська мова','Ukrainian language')),value:uk,onChanged:(v)=>changePreferences(language:v)),
    SwitchListTile(title:Text(t('Темна тема','Dark theme')),value:dark,onChanged:(v)=>changePreferences(theme:v)),
    TextButton(onPressed:()=>changePreferences(language:true,theme:true),child:Text(t('Скинути налаштування','Reset preferences'))),
    Text((widget.database==null&&widget.prefs==null)||storageFailed?t('Локальний запис недоступний або не підтверджений.','Local storage unavailable or unconfirmed.'):t('Локальне сховище доступне.','Local storage available.')),
    if(persistence.preferencesFailed)...[
      Text(t('Збереження налаштувань не підтверджено.','Preferences persistence unconfirmed.')),
      if(widget.prefs!=null) OutlinedButton(onPressed:()=>persist(preferences:true),
        child:Text(t('Повторити запис налаштувань','Retry saving preferences'))),
    ],
    const Divider(),
    Text(t('Конфіденційність','Privacy'),style:const TextStyle(fontWeight:FontWeight.bold)),
    Text(t('Вихідні JSON-файли не зберігаються у базі історії. Копіювання звітів передає агреговані дані до системного буфера обміну.','Source JSON files are not stored in history. Copying reports sends aggregate data to the system clipboard.')),
    Text(t('Локальна SQLite не має окремого шифрування. Android-резервування вимкнено у конфігурації; експортовані файли та системні копії поза контролем програми.','Local SQLite is not separately encrypted. Android backup is disabled in configuration; exported files and system copies are outside app control.')),
    const Divider(),
    moduleChecks(),
    const Divider(),
    Builder(builder:(ctx)=>ListTile(
      leading:const Icon(Icons.menu_book_outlined),
      title:Text(t('Посібник користувача','User guide')),
      trailing:const Icon(Icons.chevron_right),
      onTap:()=>showDialog<void>(context:ctx,builder:(dialog)=>AlertDialog(
        title:Text(t('Посібник користувача','User guide')),
        content:SizedBox(width:460,child:SingleChildScrollView(child:Column(
          mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,
          children:[
            for(final section in UserGuide.sections(uk:uk,android:Platform.isAndroid))...[
              Text(section.$1,style:const TextStyle(fontWeight:FontWeight.bold)),
              const SizedBox(height:4),Text(section.$2),const SizedBox(height:12),
            ],
          ],
        ))),
        actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:Text(t('Закрити','Close')))],
      )),
    )),
    const Divider(),
    Builder(builder:(ctx)=>ListTile(
      leading:const Icon(Icons.info_outline),
      title:Text(t('Про програму','About')),
      subtitle:const Text('$appVersion Alpha'),
      trailing:const Icon(Icons.chevron_right),
      onTap:()=>showDialog<void>(context:ctx,builder:(dialog)=>AlertDialog(
        title:const Text('STARLINK TOOLBOX'),
        content:SingleChildScrollView(child:Column(
          mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('$appVersion Alpha • ПАЯЛЬНИК TECH 🇺🇦'),
          const SizedBox(height:8),
          Text(t('Незалежний прототип. Не афілійований зі SpaceX.','Independent prototype. Not affiliated with SpaceX.')),
          Text(t('Локальний аналіз JSON та офлайн-довідники.','Local JSON analysis and offline references.')),
        ])),
        actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:Text(t('Закрити','Close')))],
      )),
    )),
  ]);
  @override Widget build(BuildContext context)=>MaterialApp(
    debugShowCheckedModeBanner:false,locale:Locale(uk?'uk':'en'),supportedLocales:const [Locale('uk'),Locale('en')],
    localizationsDelegates:GlobalMaterialLocalizations.delegates,
    theme:ThemeData(useMaterial3:true,colorSchemeSeed:const Color(0xff039dcc),brightness:Brightness.light),
    darkTheme:ThemeData(useMaterial3:true,colorSchemeSeed:const Color(0xff39c9ee),brightness:Brightness.dark),
    themeMode:dark?ThemeMode.dark:ThemeMode.light,
    home:Scaffold(appBar:AppBar(title:const Text('STARLINK TOOLBOX'),leading:const Icon(Icons.satellite_alt)),
    body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:900),child:ListView(
      key:ValueKey<int>(tab),
      padding:const EdgeInsets.all(8),children:[const Text('$appVersion ALPHA • ПАЯЛЬНИК TECH',style:TextStyle(fontSize:12)),const SizedBox(height:4),
      switch(tab){0=>overview(),1=>comparison(),2=>reports(),3=>historyPanel(),4=>settings(),_=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[referenceHub()])}])))),
    bottomNavigationBar:NavigationBar(height:64,selectedIndex:tab,onDestinationSelected:(i)=>setState(()=>tab=i),destinations:[
      NavigationDestination(icon:const Icon(Icons.dashboard_outlined),label:t('Огляд','Overview')),
      NavigationDestination(icon:const Icon(Icons.compare_arrows),label:t('Порівняння','Compare')),
      NavigationDestination(icon:const Icon(Icons.description_outlined),label:t('Звіти','Reports')),
      NavigationDestination(icon:const Icon(Icons.history),label:t('Історія','History')),
      NavigationDestination(icon:const Icon(Icons.settings_outlined),label:t('Опції','Settings')),
      NavigationDestination(icon:const Icon(Icons.devices_outlined),label:t('Моделі','Models'))
    ])));
}
