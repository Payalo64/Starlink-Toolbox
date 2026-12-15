/// General public kit identification reference (not revision-to-model mapping).
class EquipmentModel {
  final String name, shape, router;
  final bool motor;
  final bool? kickstand;
  const EquipmentModel(this.name,this.shape,this.motor,{this.router='unknown',this.kickstand});

  static const source='https://starlink.com/support/article/61d2f65f-85b8-a5b2-9bad-b3c2f27379d6';
  static const all=[
    EquipmentModel('Standard Circular','round',true),
    EquipmentModel('Standard Actuated','rectangle',true),
    EquipmentModel('Standard 4','rectangle',false,router:'Router Mini',kickstand:true),
    EquipmentModel('Standard 4 X','rectangle',false,router:'Router 3',kickstand:true),
    EquipmentModel('V5','rectangle',false,router:'Router Mini',kickstand:true),
    EquipmentModel('Mini','rectangle',false,router:'integrated',kickstand:true),
    EquipmentModel('Enterprise','rectangle',false),
    EquipmentModel('Performance (Gen 1)','square',true),
    EquipmentModel('Performance (Gen 2)','square',false),
    EquipmentModel('Performance (Gen 3)','rectangle',false),
  ];
  static List<EquipmentModel> search(String query) {
    final q=query.trim().toLowerCase();
    return all.where((m)=>m.name.toLowerCase().contains(q)).toList(growable:false);
  }
  String shapeLabel({required bool uk})=>switch(shape){
    'round'=>uk?'Кругла':'Round',
    'square'=>uk?'Квадратна':'Square',
    _=>uk?'Прямокутна':'Rectangular',
  };
  String routerLabel({required bool uk})=>switch(router){
    'unknown'=>uk?'Не зазначено':'Not specified',
    'integrated'=>uk?'Вбудований Wi-Fi':'Integrated Wi-Fi',
    _=>router,
  };
}
