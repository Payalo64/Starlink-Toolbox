import 'package:starlink_toolbox/equipment_model.dart';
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
    expect(find.text('Інженерний центр'),findsOneWidget);
    expect(find.text('Імпорт JSON'),findsNothing);
    await tester.tap(find.text('Інструменти'));await tester.pumpAndSettle();
    expect(find.text('Офлайн-режим'),findsNothing);
    final clear = tester.widget<TextButton>(find.widgetWithText(TextButton,'Очистити'));
    expect(clear.onPressed,isNull);
    final reports=find.text('Технічний звіт');
    await tester.ensureVisible(reports);await tester.pumpAndSettle();
    await tester.tap(reports.hitTestable());await tester.pumpAndSettle();
    final advanced=find.text('Додатково: структура JSON');
    await tester.ensureVisible(advanced);await tester.pumpAndSettle();
    await tester.tap(advanced.hitTestable());await tester.pumpAndSettle();
    expect(find.text('Офлайн-режим'),findsOneWidget);
    expect(find.text('Не імпортовано'),findsOneWidget);
    expect(find.text('0/30'),findsOneWidget);
    expect(find.text('Без гарантії збереження'),findsOneWidget);
  });
  testWidgets('dashboard restores counts and opens history shortcut',(tester) async {
    SharedPreferences.setMockInitialValues({
      'toolbox.uk':true,'toolbox.structure.history.v1':'[{"nodes":3,"keys":1,"depth":2}]'
    });
    final prefs=await SharedPreferences.getInstance();
    await tester.pumpWidget(Toolbox(prefs:prefs));await tester.pumpAndSettle();
    expect(find.text('1/30'),findsNothing);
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
    await tester.tap(find.text('Інструменти'));await tester.pumpAndSettle();
    final shortcut=find.text('Переглянути історію');
    await tester.ensureVisible(shortcut);await tester.pumpAndSettle();
    await tester.tap(shortcut.hitTestable());await tester.pumpAndSettle();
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
  testWidgets('maintenance report opens and disables exports when empty',(tester) async {
    await tester.pumpWidget(const Toolbox());await tester.pumpAndSettle();
    final shortcut=find.text('Технічний звіт');
    await tester.ensureVisible(shortcut);await tester.pumpAndSettle();
    await tester.tap(shortcut.hitTestable());await tester.pumpAndSettle();
    final button=tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton,'Технічний TXT'));
    expect(button.onPressed,isNull);
    expect(find.text('Імпортуй підтримуваний діагностичний файл на вкладці «Інструменти».'),findsOneWidget);
  });
  testWidgets('reference works without a file',(tester) async {
    await tester.pumpWidget(const Toolbox());await tester.pumpAndSettle();
    await tester.tap(find.text('Довідник'));await tester.pumpAndSettle();
    expect(find.text('Довідник повідомлень'),findsOneWidget);
    await tester.enterText(find.byType(TextField),'thermalShutdown');
    await tester.pumpAndSettle();
    expect(find.text('Теплове вимкнення'),findsOneWidget);
    expect(find.text('Заклинювання механізму'),findsNothing);
  });
  testWidgets('models can be searched and expanded without import',(tester) async {
    await tester.pumpWidget(const Toolbox());await tester.pumpAndSettle();
    await tester.tap(find.text('Довідник'));await tester.pumpAndSettle();
    await tester.tap(find.text('Моделі'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'Standard Circular');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('Standard Circular')),findsOneWidget);
    expect(find.text('Enterprise'),findsNothing);
    await tester.tap(find.descendant(of:find.byKey(const ValueKey('Standard Circular')),matching:find.text('Standard Circular')));await tester.pumpAndSettle();
    expect(find.text('Моторизований механізм'),findsOneWidget);
  });
  testWidgets('offline model comparison opens without imported data',(tester) async {
    await tester.pumpWidget(const Toolbox());await tester.pumpAndSettle();
    await tester.tap(find.text('Довідник'));await tester.pumpAndSettle();
    await tester.tap(find.text('Моделі'));await tester.pumpAndSettle();
    await tester.tap(find.text('Порівняти моделі'));await tester.pumpAndSettle();
    expect(find.byType(DropdownButton<EquipmentModel>),findsNWidgets(2));
    expect(find.text('Порівняння лише наявних довідкових ознак.'),findsOneWidget);
  });
  testWidgets('compact dashboard on narrow screen',(tester) async {
    tester.view.physicalSize=const Size(360,780);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const Toolbox());await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    expect(find.text('Термінал').hitTestable(),findsOneWidget);
    await tester.tap(find.text('Пристрої'));await tester.pumpAndSettle();
    expect(find.text('Термінал Starlink'),findsOneWidget);
  });
}
