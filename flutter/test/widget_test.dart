import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starlink_toolbox/main.dart';
void main(){
  testWidgets('overview and settings navigation',(tester) async {
    await tester.pumpWidget(const Toolbox());await tester.pumpAndSettle();
    expect(find.text('STARLINK TOOLBOX'),findsOneWidget);
    await tester.tap(find.text('Опції'));await tester.pumpAndSettle();
    expect(find.text('Налаштування'),findsOneWidget);
    await tester.tap(find.text('Українська мова'));await tester.pumpAndSettle();
    expect(find.text('Settings'),findsWidgets);
  });
  testWidgets('restore saved language',(tester) async {
    SharedPreferences.setMockInitialValues({'toolbox.uk':false,'toolbox.dark':false});
    final prefs=await SharedPreferences.getInstance();
    await tester.pumpWidget(Toolbox(prefs:prefs));await tester.pumpAndSettle();
    expect(find.text('Overview'),findsOneWidget);
  });
  testWidgets('dashboard shows truthful empty state and history count',(tester) async {
    await tester.pumpWidget(const Toolbox());await tester.pumpAndSettle();
    expect(find.text('Офлайн-режим'),findsOneWidget);
    expect(find.text('Не імпортовано'),findsOneWidget);
    expect(find.text('0/30'),findsOneWidget);
    expect(find.text('Без гарантії збереження'),findsOneWidget);
    final clear = tester.widget<TextButton>(find.widgetWithText(TextButton,'Очистити'));
    expect(clear.onPressed,isNull);
  });
  testWidgets('dashboard restores counts and opens history shortcut',(tester) async {
    SharedPreferences.setMockInitialValues({
      'toolbox.uk':true,'toolbox.structure.history.v1':'[{"nodes":3,"keys":1,"depth":2}]'
    });
    final prefs=await SharedPreferences.getInstance();
    await tester.pumpWidget(Toolbox(prefs:prefs));await tester.pumpAndSettle();
    expect(find.text('1/30'),findsOneWidget);
    final shortcut=find.text('Переглянути історію');
    await tester.ensureVisible(shortcut);
    await tester.pumpAndSettle();
    expect(shortcut.hitTestable(),findsOneWidget);
    await tester.tap(shortcut.hitTestable());await tester.pumpAndSettle();
    expect(find.text('Зберегти звіт').hitTestable(),findsOneWidget);
    expect(find.text('Вузли: 3'),findsOneWidget);
  });
  testWidgets('cancel clearing history preserves existing entry',(tester) async {
    SharedPreferences.setMockInitialValues({
      'toolbox.structure.history.v1':'[{"nodes":3,"keys":1,"depth":2}]'
    });
    final prefs=await SharedPreferences.getInstance();
    await tester.pumpWidget(Toolbox(prefs:prefs));await tester.pumpAndSettle();
    await tester.tap(find.text('Історія'));await tester.pumpAndSettle();
    await tester.tap(find.text('Видалити історію'));await tester.pumpAndSettle();
    expect(find.text('Очистити історію?'),findsOneWidget);
    await tester.tap(find.text('Скасувати'));await tester.pumpAndSettle();
    expect(find.text('Вузли: 3'),findsOneWidget);
  });
  testWidgets('about dialog can open and close',(tester) async {
    await tester.pumpWidget(const Toolbox());await tester.pumpAndSettle();
    await tester.tap(find.text('Опції'));await tester.pumpAndSettle();
    final about=find.text('Про програму');
    await tester.ensureVisible(about);await tester.pumpAndSettle();
    await tester.tap(about.hitTestable());await tester.pumpAndSettle();
    expect(find.text('Незалежний прототип. Не афілійований зі SpaceX.'),findsOneWidget);
    await tester.tap(find.text('Закрити'));await tester.pumpAndSettle();
    expect(find.byType(AlertDialog),findsNothing);
  });
  testWidgets('compact dashboard on narrow screen',(tester) async {
    tester.view.physicalSize=const Size(360,780);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const Toolbox());await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    expect(find.text('Імпорт JSON').hitTestable(),findsOneWidget);
  });
  testWidgets('synthetic report is labelled and cannot enter history',(tester) async {
    await tester.pumpWidget(const Toolbox());
    await tester.pumpAndSettle();
    final dynamic state = tester.state(find.byType(Toolbox));
    await tester.runAsync(() async {
      await state.analyze(() async => '{"example":[]}', demo:true);
    });
    await tester.pumpAndSettle();
    expect(find.text('Синтетичний звіт — не дані обладнання.'),findsOneWidget);
    await tester.tap(find.text('Порівняння'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Зафіксувати базу'));
    await tester.pumpAndSettle();
    expect(find.text('Порівняння містить синтетичні дані.'),findsOneWidget);
    await tester.tap(find.text('Історія'));
    await tester.pumpAndSettle();
    expect(find.text('Синтетичні звіти не зберігаються в історії.'),findsOneWidget);
    final button=tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Зберегти звіт'));
    expect(button.onPressed,isNull);
  });

  testWidgets('comparison shows measured before and after values',(tester) async {
    await tester.pumpWidget(const Toolbox());
    await tester.pumpAndSettle();
    final dynamic state=tester.state(find.byType(Toolbox));
    await tester.runAsync(() async {
      await state.analyze(() async => '{}',demo:true);
    });
    await tester.pumpAndSettle();
    await tester.tap(find.text('Порівняння'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Зафіксувати базу'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await state.analyze(() async => '[1,2]',demo:true);
    });
    await tester.pumpAndSettle();
    expect(find.text('Тип кореня: Об’єкт → Масив'),findsOneWidget);
    final nodes=find.widgetWithText(ListTile,'Вузли');
    expect(nodes,findsOneWidget);
    expect(find.descendant(of:nodes,matching:find.text('1 → 3')),findsOneWidget);
    expect(find.descendant(of:nodes,matching:find.text('+2')),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  testWidgets('corrupt language preference preserves theme and valid history',(tester) async {
    SharedPreferences.setMockInitialValues({
      'toolbox.uk':'bad-type','toolbox.dark':false,
    });
    final prefs=await SharedPreferences.getInstance();
    await tester.pumpWidget(Toolbox(prefs:prefs,initialHistory:const [
      {'nodes':3,'keys':1,'depth':2}
    ]));
    await tester.pumpAndSettle();
    expect(find.text('1/30'),findsOneWidget);
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,ThemeMode.light);
    await tester.tap(find.text('Опції'));
    await tester.pumpAndSettle();
    expect(find.text('Збереження налаштувань не підтверджено.'),findsOneWidget);
    await tester.tap(find.text('Повторити запис налаштувань'));
    await tester.pumpAndSettle();
    expect(prefs.getBool('toolbox.uk'),isTrue);
    expect(prefs.getBool('toolbox.dark'),isFalse);
    expect(find.text('Збереження налаштувань не підтверджено.'),findsNothing);
  });
  testWidgets('corrupt legacy history does not hide valid preferences',(tester) async {
    SharedPreferences.setMockInitialValues({
      'toolbox.uk':false,'toolbox.dark':false,
      'toolbox.structure.history.v1':42,
    });
    final prefs=await SharedPreferences.getInstance();
    await tester.pumpWidget(Toolbox(prefs:prefs));
    await tester.pumpAndSettle();
    expect(find.text('Overview'),findsOneWidget);
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,ThemeMode.light);
    expect(find.text('0/30'),findsOneWidget);
    expect(find.text('Persistence unconfirmed'),findsOneWidget);
  });

  testWidgets('equipment family search filters and restores query',(tester) async {
    await tester.pumpWidget(const Toolbox());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Моделі'));
    await tester.pumpAndSettle();
    expect(find.text('Standard'),findsOneWidget);
    expect(find.text('Mini'),findsOneWidget);
    final search=find.byKey(const ValueKey('equipment-reference-search'));
    await tester.enterText(search,'mini');
    await tester.pumpAndSettle();
    expect(find.text('Mini'),findsOneWidget);
    expect(find.text('Standard'),findsNothing);
    await tester.tap(find.text('Огляд'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Моделі'));
    await tester.pumpAndSettle();
    expect(find.text('mini'),findsOneWidget);
    expect(find.text('Standard'),findsNothing);
    await tester.enterText(search,'not-a-kit');
    await tester.pumpAndSettle();
    expect(find.text('Збігів немає'),findsOneWidget);
  });

  testWidgets('status reference searches documented messages and handles unknown labels',(tester) async {
    await tester.pumpWidget(const Toolbox());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Моделі'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Повідомлення'));
    await tester.pumpAndSettle();
    final search=find.byKey(const ValueKey('status-reference-search'));
    await tester.ensureVisible(search);
    await tester.pumpAndSettle();
    await tester.enterText(search,'booting');
    await tester.pumpAndSettle();
    expect(find.text('Booting'),findsOneWidget);
    expect(find.text('Searching'),findsNothing);
    final tile=find.byKey(const ValueKey('status-Booting'));
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Booting').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Термінал повідомляє про запуск. Це не підтвердження поломки.'),findsOneWidget);
    await tester.ensureVisible(search);
    await tester.enterText(search,'unknown-message');
    await tester.pumpAndSettle();
    expect(find.text('Невідоме повідомлення'),findsOneWidget);
    expect(find.text('Booting'),findsNothing);
  });

  testWidgets('reference supports multiword bilingual search and firmware help',(tester) async {
    await tester.pumpWidget(const Toolbox());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Моделі'));
    await tester.pumpAndSettle();
    final modelSearch=find.byKey(const ValueKey('equipment-reference-search'));
    await tester.enterText(modelSearch,'  ACTUATED   комплект ');
    await tester.pumpAndSettle();
    expect(find.text('Standard Actuated'),findsOneWidget);
    expect(find.text('Standard'),findsNothing);
    await tester.tap(find.text('Повідомлення'));
    await tester.pumpAndSettle();
    final statusSearch=find.byKey(const ValueKey('status-reference-search'));
    await tester.ensureVisible(statusSearch);
    await tester.pumpAndSettle();
    await tester.enterText(statusSearch,"від'єднано");
    await tester.pumpAndSettle();
    expect(find.text('Disconnected'),findsOneWidget);
    expect(find.text('Booting'),findsNothing);
    await tester.tap(find.text('Прошивки'));
    await tester.pumpAndSettle();
    final firmware=find.text('Автоматичні оновлення');
    await tester.ensureVisible(firmware);
    await tester.pumpAndSettle();
    await tester.tap(firmware.hitTestable());
    await tester.pumpAndSettle();
    expect(find.textContaining('Виробник зазначає'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  testWidgets('dashboard reference shortcut opens selected section',(tester) async {
    await tester.pumpWidget(const Toolbox());
    await tester.pumpAndSettle();
    final shortcut=find.text('Довідка про прошивки');
    await tester.ensureVisible(shortcut);
    await tester.pumpAndSettle();
    await tester.tap(shortcut.hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Автоматичні оновлення'),findsOneWidget);
    expect(find.byKey(const ValueKey('equipment-reference-search')),findsNothing);
    await tester.tap(find.text('Обладнання'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('equipment-reference-search')),findsOneWidget);
  });

}
