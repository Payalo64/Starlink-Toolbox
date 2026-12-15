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
}
