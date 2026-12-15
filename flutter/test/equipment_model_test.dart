import 'package:flutter_test/flutter_test.dart';
import 'package:starlink_toolbox/equipment_model.dart';

void main(){
  test('ten distinct kit names',(){
    expect(EquipmentModel.all.length,10);
    expect(EquipmentModel.all.map((m)=>m.name).toSet().length,10);
  });
  test('case insensitive search and blank query',(){
    expect(EquipmentModel.search(' MINI ').single.name,'Mini');
    expect(EquipmentModel.search('performance').length,3);
    expect(EquipmentModel.search('').length,10);
    expect(EquipmentModel.search('nonexistent'),isEmpty);
  });
  test('physical reference preserves missing details',(){
    final circular=EquipmentModel.search('Standard Circular').single;
    expect(circular.shapeLabel(uk:true),'Кругла');
    expect(circular.motor,isTrue);
    expect(circular.routerLabel(uk:false),'Not specified');
    expect(circular.kickstand,isNull);
    final mini=EquipmentModel.search('Mini').single;
    expect(mini.motor,isFalse);
    expect(mini.routerLabel(uk:false),'Integrated Wi-Fi');
  });
}
