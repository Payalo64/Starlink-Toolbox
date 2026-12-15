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
import 'debugdata_viewer.dart';
import 'device_maintenance_report.dart';
import 'revision_catalog.dart';
import 'maintenance_reference.dart';
import 'equipment_model.dart';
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
  try {
    reports = await openPlatformReports();
    if (prefs != null) {
      await reports.migrateLegacy(prefs.getString(HistoryStore.key));
      // Delete the old copy only after SQLite commits the migration.
      try { await prefs.remove(HistoryStore.key); } catch (_) {}
    }
    initialHistory = await reports.load();
  } catch (_) {
    databaseFailed = true;
    try { await reports?.close(); } catch (_) {}
    reports = null;
    // Do not revive potentially stale legacy records or overwrite the DB.
  }
  runApp(Toolbox(prefs:prefs, database:reports, initialHistory:initialHistory,
    databaseFailed:databaseFailed));
}
class Toolbox extends StatefulWidget {
  final SharedPreferences? prefs;
  final ReportDatabase? database;
  final List<Map<String,int>>? initialHistory;
  final bool databaseFailed;
  const Toolbox({super.key, this.prefs, this.database, this.initialHistory,
    this.databaseFailed = false});
  @override State<Toolbox> createState() => _ToolboxState();
}
class _ToolboxState extends State<Toolbox> {
  bool uk = true, dark = true, busy = false;
  final persistence = PersistenceStatus();
  bool get storageFailed => persistence.historyFailed || widget.databaseFailed;
  int tab = 0;
  Map<String,dynamic>? report, baseline;
  Map<String,dynamic>? importedDevices, baselineDevices;
  final history = <Map<String,int>>[];
  final revisions=RevisionCatalog();
  String? catalogNotice;
  bool syntheticReport=false;
  String? notice;
  Future<void> writes = Future<void>.value();
  @override void initState() {
    super.initState();
    persistence.historyFailed = widget.databaseFailed;
    try {
      uk = widget.prefs?.getBool('toolbox.uk') ?? true;
      dark = widget.prefs?.getBool('toolbox.dark') ?? true;
      history.addAll(widget.initialHistory ?? HistoryStore.restore(widget.prefs?.getString(HistoryStore.key)));
    } catch (_) { persistence.preferencesFailed = true; persistence.historyFailed = true; }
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
  Future<void> analyze(Future<String?> Function() load,{bool demo=false}) async {
    if (busy) return;
    setState(() { busy = true; notice = null; catalogNotice=null; });
    try {
      final source = await load();
      if (source == null) return;
      final r = await compute(DebugDataViewer.inspect, source);
      final details=r.remove('deviceDetails');
      if (mounted) setState(() { report = r; importedDevices=details is Map<String,dynamic>?details:null; syntheticReport=demo; notice = demo?'demo':'ok'; });
    } catch (e) {
      if (mounted) setState(() { report = null; importedDevices=null; syntheticReport=false; notice = e is FormatException ? e.message : 'read'; });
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
    'demo' => t('Синтетичний приклад, не дані реального пристрою.','Synthetic example, not actual device data.'),
    'ok' => t('Файл прочитано. Дані відображають стан на момент створення звіту.', 'File read. Data describes the report capture, not live status.'),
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
  String maintenanceLabel(String name)=>switch(name){
    'thermalThrottle'=>t('Теплове обмеження','Thermal throttling'),
    'thermalShutdown'=>t('Теплове вимкнення','Thermal shutdown'),
    'motorsStuck'=>t('Заклинювання двигунів','Motors stuck'),
    'powerSupplyThermalThrottle'=>t('Теплове обмеження блока живлення','Power supply thermal throttling'),
    'powerSupplyThermalShutdown'=>t('Теплове вимкнення блока живлення','Power supply thermal shutdown'),
    _=>name,
  };
  Widget deviceDetails() {
    final devices=importedDevices;
    if(devices==null) {
      return panel(t('Дані обладнання','Device details'),[
        Text(report==null?t('Імпортуй DebugData з офіційного застосунку Starlink.','Import DebugData from the official Starlink app.'):
          t('У файлі немає підтримуваних полів термінала або роутера.','No supported dish or router fields found in the file.')),
      ]);
    }
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(t('Імпортований звіт — не поточний стан пристрою.','Imported report — not current device status.')),
      for(final kind in ['dish','router'])
        if(devices[kind] is Map) panel(kind=='dish'?t('Термінал Starlink','Starlink dish'):t('Роутер Starlink','Starlink router'),[
          Text(t('Апаратна ревізія','Hardware revision'),style:const TextStyle(fontWeight:FontWeight.bold)),
          SelectableText((devices[kind] as Map)['hardwareVersion']?.toString()??'—'),
          const SizedBox(height:8),
          Text(t('Версія ПЗ','Software version'),style:const TextStyle(fontWeight:FontWeight.bold)),
          SelectableText((devices[kind] as Map)['softwareVersion']?.toString()??'—'),
          const Divider(),
          Text(t('Повідомлення обладнання у файлі','Equipment alerts in file')),
          if(((devices[kind] as Map)['maintenanceAlerts'] as Map).isEmpty)
            Text(t('Немає підтримуваних полів повідомлень.','No supported alert fields.')),
          for(final e in ((devices[kind] as Map)['maintenanceAlerts'] as Map).entries)
            ListTile(dense:true,
              leading:Icon(e.value==true?Icons.warning_amber:Icons.info_outline),
              title:Text(maintenanceLabel(e.key.toString())),
              subtitle:Text(e.value==true?DeviceMaintenanceReport.explanation(e.key.toString(),uk:uk):t('Не зафіксовано у звіті','Not reported in file'))),
        ]),
    ]);
  }
  Widget revisionCatalog()=>panel(t('Довідник ревізій','Revision reference'),[
    Text(t('Унікальні назви ревізій лише на час сеансу. Це не облік окремих пристроїв.','Distinct revision labels for this session only. This is not an inventory of individual devices.')),
    OutlinedButton.icon(icon:const Icon(Icons.bookmark_add_outlined),
      onPressed:busy||syntheticReport||importedDevices==null?null:()=>setState((){
        final count=revisions.add(importedDevices!);
        catalogNotice=count==0?'none':'added';
      }),label:Text(t('Додати ревізії зі звіту','Add revisions from report'))),
    if(catalogNotice!=null) Text(catalogNotice=='added'?t('Довідник оновлено.','Reference updated.'):t('Немає нових ревізій або досягнуто ліміт.','No new revisions or limit reached.')),
    if(revisions.entries.isEmpty) Text(t('Довідник порожній.','Reference is empty.')),
    for(final entry in revisions.entries) ListTile(dense:true,
      leading:Icon(entry.$1=='dish'?Icons.satellite_alt:Icons.router),
      title:SelectableText(entry.$2),
      subtitle:Text(entry.$1=='dish'?t('Термінал','Dish'):t('Роутер','Router')),
      trailing:IconButton(icon:const Icon(Icons.delete_outline),tooltip:t('Прибрати ревізію','Remove revision'),
        onPressed:()=>setState((){revisions.remove(entry);catalogNotice=null;}))),
    TextButton(onPressed:revisions.entries.isEmpty?null:()=>setState((){revisions.clear();catalogNotice=null;}),
      child:Text(t('Очистити довідник','Clear reference'))),
  ]);
  Widget importTools()=>panel(t('Імпорт Starlink DebugData','Import Starlink DebugData'),[
      Text(t('Локальний перегляд полів діагностичного файлу.','Local view of diagnostic file fields.')),
      const SizedBox(height:12),
      Wrap(spacing:8,runSpacing:8,children:[
        FilledButton.icon(onPressed:busy?null:pick,icon:const Icon(Icons.file_open),label:Text(t('Імпорт JSON','Import JSON'))),
        OutlinedButton.icon(onPressed:busy?null:()=>analyze(() async=>
          (await Clipboard.getData(Clipboard.kTextPlain))?.text),
          icon:const Icon(Icons.content_paste),label:Text(t('Вставити JSON','Paste JSON'))),
        OutlinedButton(onPressed:busy?null:()=>analyze(() async=>'{"dish":{"deviceInfo":{"hardwareVersion":"fixture_dish","softwareVersion":"fixture.v1"},"alerts":{"thermalShutdown":true}},"router":{"deviceInfo":{"hardwareVersion":"fixture_router"}}}',demo:true),child:Text(t('Синтетичне демо','Synthetic demo'))),
        TextButton(onPressed:busy||(report==null&&baseline==null&&notice==null)?null:()=>setState((){report=null;baseline=null;importedDevices=null;baselineDevices=null;notice=null;catalogNotice=null;syntheticReport=false;}),child:Text(t('Очистити','Clear')))
      ]),
      if(busy) const LinearProgressIndicator(),
      if(notice!=null) Text(message(notice!)),
    ]);
  String referenceQuery='';
  Widget toolTile(IconData icon,String title,String subtitle,int target)=>Card.outlined(
    child:ListTile(leading:Icon(icon,size:28),title:Text(title,style:const TextStyle(fontWeight:FontWeight.w600)),
      subtitle:Text(subtitle),trailing:const Icon(Icons.chevron_right),
      onTap:()=>setState(()=>tab=target)));
  Widget overview()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    panel(t('Інженерний центр','Engineering center'),[
      Text(t('Локальні інструменти та довідники','Local tools and reference')),
      if(syntheticReport) Text(t('ДЕМОНСТРАЦІЙНІ ДАНІ','SYNTHETIC DATA')),
      if(!syntheticReport) Text(t('Немає прямого підключення','No live connection')),
    ]),
    toolTile(Icons.satellite_alt,t('Термінал','Dish'),t('Апаратна ревізія та версія ПЗ','Hardware revision and software version'),5),
    toolTile(Icons.router,t('Роутер','Router'),t('Інформація з діагностичного файлу','Information from diagnostic file'),6),
    toolTile(Icons.warning_amber,t('Повідомлення','Alerts'),t('Офлайн-довідник повідомлень','Offline alert glossary'),2),
    toolTile(Icons.menu_book_outlined,t('Моделі обладнання','Equipment models'),t('Назви офіційних комплектів','Official kit names'),7),
    toolTile(Icons.compare_arrows,t('Порівняти звіти','Compare reports'),t('Версії з двох файлів','Versions from two files'),8),
    toolTile(Icons.description_outlined,t('Технічний звіт','Maintenance report'),t('Перегляд звіту','Report preview'),9),
    toolTile(Icons.history,t('Переглянути історію','View history'),t('Структурні записи','Structural records'),10),
  ]);
  Widget equipmentPage(String kind){
    final d=importedDevices?[kind];
    final data=d is Map?d:null;
    final alerts=data?['maintenanceAlerts'];
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      panel(kind=='dish'?t('Термінал Starlink','Starlink dish'):t('Роутер Starlink','Starlink router'),[
        Text(syntheticReport?t('Демонстраційні дані','Synthetic data'):t('Немає прямого підключення','No live connection')),
        for(final key in DeviceMaintenanceReport.versionFields)
          ListTile(dense:true,title:Text(DeviceMaintenanceReport.label(key,uk:uk)),
            subtitle:SelectableText(DeviceMaintenanceReport.value(data?[key],uk:uk))),
        if(data==null) Text(t('Дані не завантажено. Довідник доступний без імпорту.','No data loaded. Reference is available without import.')),
        if(alerts is Map) for(final e in alerts.entries)
          ListTile(dense:true,leading:Icon(e.value==true?Icons.warning_amber:Icons.info_outline),
            title:Text(maintenanceLabel(e.key.toString())),
            subtitle:Text(DeviceMaintenanceReport.value(e.value,uk:uk))),
      ]),
      toolTile(Icons.swap_horiz,kind=='dish'?t('Роутер','Router'):t('Термінал','Dish'),t('Інший розділ обладнання','Other equipment section'),kind=='dish'?6:5),
      toolTile(Icons.menu_book_outlined,t('Моделі обладнання','Equipment models'),t('Загальний довідник','General reference'),7),
      toolTile(Icons.warning_amber,t('Повідомлення','Alerts'),t('Термінологія','Terminology'),2),
      TextButton(onPressed:()=>setState(()=>tab=0),child:Text(t('На головну','Home'))),
    ]);
  }
  Widget glossary()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    referenceSwitch(false),
    panel(t('Довідник повідомлень','Alert glossary'),[
    Text(t('Загальні визначення, не оцінка справності.','General definitions, not a health assessment.')),
    TextFormField(initialValue:referenceQuery,onChanged:(v)=>setState(()=>referenceQuery=v),decoration:InputDecoration(
      prefixIcon:const Icon(Icons.search),hintText:t('Пошук за назвою або кодом','Search name or code'))),
    if(MaintenanceReference.search(referenceQuery).isEmpty) Text(t('Нічого не знайдено','No results')),
    for(final e in MaintenanceReference.search(referenceQuery)) ListTile(
      title:Text(uk?e.$2:e.$3),subtitle:Text(e.$1+'\n'+(uk?e.$4:e.$5))),
  ]),
    ExpansionTile(title:Text(t('Правила обслуговування','Maintenance guidelines')),children:[maintenanceGuide()]),
  ]);
  String modelQuery='';
  Widget referenceSwitch(bool modelsSelected)=>Wrap(spacing:8,children:[
    ChoiceChip(label:Text(t('Повідомлення','Alerts')),selected:tab==2,onSelected:(_)=>setState(()=>tab=2)),
    ChoiceChip(label:Text(t('Моделі','Models')),selected:modelsSelected,onSelected:(_)=>setState(()=>tab=7)),
    ChoiceChip(label:Text(t('Прошивки','Firmware')),selected:tab==11,onSelected:(_)=>setState(()=>tab=11)),
  ]);
  Widget maintenanceGuide()=>panel(t('Обслуговування','Maintenance'),[
    for(final item in [
      (t('Корпус','Enclosure'),t('Перевірити наявність видимих пошкоджень. Не розбирати герметичний корпус.','Check for visible damage. Do not disassemble sealed housing.')),
      (t('Кабелі','Cables'),t('Перед оглядом роз’ємів відключити живлення. Не використовувати пошкоджені кабелі.','Disconnect power before inspecting connectors. Do not use damaged cables.')),
      (t('Блок живлення','Power supply'),t('Не відкривати блок живлення. За ознак пошкодження звернутися до сервісу.','Do not open the power supply. Contact service if damaged.')),
      (t('Документація','Documentation'),t('Використовувати інструкції виробника для конкретної моделі.','Follow manufacturer instructions for the specific model.')),
    ]) ExpansionTile(title:Text(item.$1),children:[Padding(padding:const EdgeInsets.all(12),child:Text(item.$2))]),
  ]);
  Widget firmwareReference()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    referenceSwitch(false),
    panel(t('Довідник програмного забезпечення','Software reference'),[
      ListTile(leading:const Icon(Icons.satellite_alt),title:Text(t('ПЗ термінала','Terminal software')),subtitle:Text(t('Окрема версія програмного забезпечення обладнання.','Separate equipment software version.'))),
      ListTile(leading:const Icon(Icons.router),title:Text(t('ПЗ роутера','Router software')),subtitle:Text(t('Не слід ототожнювати з версією термінала.','Not the same as the terminal version.'))),
      ListTile(leading:const Icon(Icons.phone_android),title:Text(t('Мобільний застосунок','Mobile application')),subtitle:Text(t('Версія застосунку не є версією прошивки.','App version is not firmware version.'))),
      const Divider(),
      Text(t('Номери версій','Version labels'),style:const TextStyle(fontWeight:FontWeight.bold)),
      Text(t('Різні позначення не доводять порядок випуску або сумісність. Каталог не визначає актуальність прошивки.','Different labels do not establish release order or compatibility. This reference does not determine firmware currency.')),
      const SelectableText('https://starlink.com/support'),
    ]),
  ]);
  EquipmentModel modelA=EquipmentModel.all.first;
  EquipmentModel modelB=EquipmentModel.all.last;
  Widget modelComparison()=>panel(t('Порівняння моделей','Compare models'),[
    for(final first in [true,false])
      DropdownButton<EquipmentModel>(
        isExpanded:true,value:first?modelA:modelB,
        items:EquipmentModel.all.map((m)=>DropdownMenuItem(value:m,child:Text(m.name))).toList(),
        onChanged:(m){if(m!=null)setState((){if(first){modelA=m;}else{modelB=m;}});}),
    for(final field in [
      (t('Форма','Shape'),modelA.shapeLabel(uk:uk),modelB.shapeLabel(uk:uk)),
      (t('Механізм','Mechanism'),modelA.motor?t('Так','Yes'):t('Ні','No'),modelB.motor?t('Так','Yes'):t('Ні','No')),
      (t('Роутер','Router'),modelA.routerLabel(uk:uk),modelB.routerLabel(uk:uk)),
    ]) ...[
      const Divider(),
      Text(field.$1,style:const TextStyle(fontWeight:FontWeight.bold)),
      Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Expanded(child:Text(field.$2)),const SizedBox(width:12),Expanded(child:Text(field.$3)),
      ]),
    ],
    Text(t('Порівняння лише наявних довідкових ознак.','Comparison of available reference attributes only.')),
  ]);
  Widget models()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    referenceSwitch(true),
    ExpansionTile(title:Text(t('Порівняти моделі','Compare models')),children:[modelComparison()]),
    panel(t('Моделі Starlink','Starlink models'),[
      Text(t('Попередній офлайн-довідник. Характеристики потребують звірки з документацією виробника. Не автоматичне визначення ревізії.','Preliminary offline reference. Attributes require verification against manufacturer documentation. Not automatic revision identification.')),
      TextFormField(initialValue:modelQuery,onChanged:(v)=>setState(()=>modelQuery=v),
        decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:t('Пошук моделі','Find model'))),
      if(EquipmentModel.search(modelQuery).isEmpty) Text(t('Нічого не знайдено','No results')),
      for(final model in EquipmentModel.search(modelQuery)) ExpansionTile(
        key:ValueKey(model.name),
        leading:const Icon(Icons.satellite_alt),title:Text(model.name),
        subtitle:Text(model.shapeLabel(uk:uk)),
        children:[
          ListTile(dense:true,title:Text(t('Форма','Shape')),subtitle:Text(model.shapeLabel(uk:uk))),
          ListTile(dense:true,title:Text(t('Моторизований механізм','Motorized mechanism')),subtitle:Text(model.motor?t('Так','Yes'):t('Ні','No'))),
          ListTile(dense:true,title:Text(t('Роутер у довіднику','Router in reference')),subtitle:Text(model.routerLabel(uk:uk))),
          if(model.kickstand==true) ListTile(dense:true,title:Text(t('Відкидна підставка','Kickstand')),subtitle:Text(t('Так','Yes'))),
        ]),
      const SelectableText(EquipmentModel.source),
    ]),
    revisionCatalog(),
  ]);
  Widget toolsPage()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    importTools(),
    toolTile(Icons.compare_arrows,t('Порівняти звіти','Compare reports'),t('Два файли','Two files'),8),
    toolTile(Icons.description_outlined,t('Технічний звіт','Maintenance report'),t('Перегляд та експорт','Preview and export'),9),
    toolTile(Icons.history,t('Переглянути історію','View history'),t('Локальні записи','Local records'),10),
  ]);
  int get navIndex=>switch(tab){0=>0,5||6=>1,2||7||11=>2,3||8||9||10=>3,4=>4,_=>0};
  Widget maintenancePanel(){
    final devices=importedDevices;
    final preview=devices==null?null:DeviceMaintenanceReport.text(devices,uk:uk);
    final export=syntheticReport||busy?null:preview;
    return panel(t('Технічний звіт','Maintenance report'),[
      if(preview==null) Text(t('Імпортуй підтримуваний діагностичний файл на вкладці «Інструменти».','Import a supported diagnostic file in Tools.')),
      if(syntheticReport) Text(t('ДЕМОНСТРАЦІЙНІ ДАНІ — експорт вимкнено.','SYNTHETIC DATA — export disabled.')),
      Text(t('Версії та повідомлення з файлу. Перед поширенням перевір вміст.','Versions and alerts from the file. Review contents before sharing.')),
      if(preview!=null) SelectableText(preview),
      Wrap(spacing:8,runSpacing:8,children:[
        copyButton(t('Копіювати технічний звіт','Copy maintenance report'),export),
        saveFileButton('txt',export,name:'starlink-maintenance',label:t('Технічний TXT','Maintenance TXT')),
        if(Platform.isAndroid) saveFileButton('pdf',export,name:'starlink-maintenance',label:t('Технічний PDF','Maintenance PDF')),
      ]),
      if(!Platform.isAndroid) Text(t('PDF доступний лише на Android.','PDF is Android-only.')),
    ]);
  }
  Widget structuralTools()=>ExpansionTile(
    title:Text(t('Додатково: структура JSON','Advanced: JSON structure')),
    children:[
      dashboardStatus(),
    if(report!=null) panel(t('Структура','Structure'),[
      Wrap(spacing:18,runSpacing:8,children:[for(final k in ['nodes','keys','depth']) Column(children:[
        Text(report![k].toString(),style:const TextStyle(fontSize:28)),
        Text(switch(k){'nodes'=>t('Вузли','Nodes'),'keys'=>t('Ключі','Keys'),_=>t('Глибина','Depth')})
      ])]),
      for(final e in (report!['counts'] as Map).entries) ListTile(dense:true,title:Text(switch(e.key){'object'=>t('Об’єкти','Objects'),'array'=>t('Масиви','Arrays'),'string'=>t('Рядки','Strings'),'number'=>t('Числа','Numbers'),'boolean'=>t('Логічні значення','Booleans'),'null'=>t('Null-значення','Null values'),_=>e.key.toString()}),trailing:Text(e.value.toString()))
    ]),
    if(report!=null) panel(t('Локальний помічник','Local assistant'),[
      SelectableText(Explanation.text(report!,uk:uk)),
      copyButton(t('Копіювати TXT','Copy TXT'),Explanation.text(report!,uk:uk))
    ]),
      assistantHelp(),
    ],
  );
  Widget comparison()=>panel(t('Порівняння звітів','Compare reports'),[
    Text(t('Зафіксуйте базу, потім імпортуйте інший файл.','Set the baseline, then import another file.')),
    FilledButton(onPressed:report==null||busy?null:()=>setState((){baseline=report;baselineDevices=importedDevices;}),child:Text(t('Зафіксувати базу','Set baseline'))),
    OutlinedButton(onPressed:baseline==null?null:()=>setState((){baseline=null;baselineDevices=null;}),child:Text(t('Скинути базу','Reset baseline'))),
    if(baselineDevices!=null&&importedDevices!=null)...[
      const Divider(),
      Text(t('Версії обладнання у двох файлах','Equipment versions in two files'),style:const TextStyle(fontWeight:FontWeight.bold)),
      SelectableText(DeviceMaintenanceReport.comparison(baselineDevices!,importedDevices!,uk:uk)),
    ],
    if(baseline!=null&&report!=null)...[
      const Divider(),
      SelectableText(LocalAssistant.comparison(baseline!,report!,uk:uk)),
      copyButton(t('Копіювати пояснення','Copy explanation'),LocalAssistant.comparison(baseline!,report!,uk:uk)),
      SelectableText(pretty(Analyzer.compare(baseline!,report!))),
    ]
  ]);
  bool exporting = false;
  static const exportChannel = MethodChannel('ua.payalnik.toolbox/export');
  Widget saveFileButton(String format, String? value,{String name='starlink-toolbox-report',String? label}) => Builder(builder:(ctx) =>
    OutlinedButton.icon(icon:const Icon(Icons.save_alt),
      label:Text(label??(t('Зберегти файл','Save file')+' '+format.toUpperCase())),
      onPressed:value==null||exporting?null:() async {
        setState(()=>exporting=true);
        String? message;
        try {
          final bool? saved;
          if(Platform.isWindows || Platform.isLinux) {
            final destination = await getSaveLocation(
              suggestedName:name+'.'+format,
              acceptedTypeGroups:[XTypeGroup(label:format.toUpperCase(),extensions:[format])]);
            if(destination==null) {
              saved=false;
            } else {
              await XFile.fromData(utf8.encode(value),name:name+'.'+format)
                .saveTo(destination.path);
              saved=true;
            }
          } else {
            saved=await exportChannel.invokeMethod<bool>('saveReport',{'format':format,'text':value,'name':name});
          }
          if(saved==true) message=t('Файл збережено','File saved');
        } catch (_) {
          message=t('Не вдалося зберегти файл','Unable to save file');
        } finally {
          if(mounted) setState(()=>exporting=false);
        }
        if(ctx.mounted&&message!=null) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(message)));
      }));
  Widget reports()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    maintenancePanel(),
    revisionCatalog(),
    structuralTools(),
    panel(t('Структурний звіт','Structure report'),[
    Text(t('Лише агреговані лічильники; вони також можуть бути чутливими.','Aggregate counts only; these may still be sensitive.')),
    copyButton(t('Копіювати JSON','Copy JSON'),report==null?null:pretty(report)),
    Text(t('Файловий експорт містить лише три лічильники. Обери локальну папку; хмарний провайдер може синхронізувати файл.','File export contains only three counters. Choose a local folder; a cloud provider may sync the file.')),
    Wrap(spacing:8,runSpacing:8,children:[
      saveFileButton('json',report==null?null:ReportExport.json(report)),
      saveFileButton('txt',report==null?null:ReportExport.text(report,uk:uk)),
      if(Platform.isAndroid) saveFileButton('pdf',report==null?null:ReportExport.text(report,uk:uk)),
    ]),
    if(!Platform.isAndroid) Text(t('PDF поки доступний лише на Android.','PDF is currently Android-only.')),
    if(report!=null) SelectableText(pretty(report))
  ])]);
  Widget historyPanel()=>panel(t('Історія','History'),[
    Text(t('До 30 записів, лише три лічильники. Ручне збереження.','Up to 30 entries, three counts only. Manual save.')),
    if(widget.database!=null) const Text('SQLite'),
    if(persistence.historyPending) Text(t('Запис історії триває…','Saving history…')),
    if(storageFailed) ...[
      Text(t('Збереження не підтверджено. Перевір сховище.','Persistence unconfirmed. Check storage.')),
      if(widget.database!=null) OutlinedButton(onPressed:persistence.historyPending?null:()=>persist(rows:true),
        child:Text(t('Повторити запис','Retry saving')))
      else Text(t('База історії не відкрилась. Записи діють лише до закриття програми; перезапусти її, щоб повторити спробу.',
        'History database did not open. Records last only until the app closes; restart it to try again.')),
    ],
    FilledButton(onPressed:report==null||busy?null:(){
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
  Widget settings()=>panel(t('Налаштування','Settings'),[
    SwitchListTile(title:Text(t('Українська мова','Ukrainian language')),value:uk,onChanged:(v)=>changePreferences(language:v)),
    SwitchListTile(title:Text(t('Темна тема','Dark theme')),value:dark,onChanged:(v)=>changePreferences(theme:v)),
    TextButton(onPressed:()=>changePreferences(language:true,theme:true),child:Text(t('Скинути налаштування','Reset preferences'))),
    Text((widget.database==null&&widget.prefs==null)||storageFailed?t('Локальний запис недоступний або не підтверджений.','Local storage unavailable or unconfirmed.'):t('Локальне сховище доступне.','Local storage available.')),
    if(persistence.preferencesFailed) Text(t('Запис налаштувань не підтверджено.','Preferences save unconfirmed.')),
    const Divider(),
    Text(t('Конфіденційність','Privacy'),style:const TextStyle(fontWeight:FontWeight.bold)),
    Text(t('Вихідні JSON-файли не зберігаються у базі історії. Технічні звіти можуть містити імпортовані версії та повідомлення.','Source JSON files are not stored in history. Maintenance reports may contain imported versions and alerts.')),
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
          Text(t('Офлайн-перегляд полів діагностичних файлів та структури JSON. Без підключення до обладнання.','Offline diagnostic file field viewer and JSON structure analysis. No device connection.')),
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
      switch(tab){0=>overview(),5=>equipmentPage('dish'),6=>equipmentPage('router'),2=>glossary(),7=>models(),11=>firmwareReference(),3=>toolsPage(),8=>comparison(),9=>reports(),10=>historyPanel(),_=>settings()}])))),
    bottomNavigationBar:NavigationBar(height:64,selectedIndex:navIndex,onDestinationSelected:(i)=>setState(()=>tab=i==1?5:i),destinations:[
      NavigationDestination(icon:const Icon(Icons.dashboard_outlined),label:t('Огляд','Overview')),
      NavigationDestination(icon:const Icon(Icons.satellite_alt),label:t('Пристрої','Devices')),
      NavigationDestination(icon:const Icon(Icons.menu_book_outlined),label:t('Довідник','Reference')),
      NavigationDestination(icon:const Icon(Icons.build_outlined),label:t('Інструменти','Tools')),
      NavigationDestination(icon:const Icon(Icons.settings_outlined),label:t('Опції','Settings'))
    ])));
}
