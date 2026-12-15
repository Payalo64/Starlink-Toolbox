/// Offline maintenance glossary. General reference, not a live diagnosis.
class MaintenanceReference {
  static const entries=[
    ('thermalThrottle','Теплове обмеження','Thermal throttling',
      'Обладнання повідомило про обмеження через температуру.','Equipment reported a temperature-related limit.'),
    ('thermalShutdown','Теплове вимкнення','Thermal shutdown',
      'У звіті є ознака захисного вимкнення через температуру.','The report indicates a temperature-related protective shutdown.'),
    ('motorsStuck','Заклинювання механізму','Motors stuck',
      'Повідомлення про механічну перешкоду. Не всі моделі мають рухомий механізм.','A mechanical obstruction alert. Not all models have moving mechanisms.'),
    ('powerSupplyThermalThrottle','Теплове обмеження живлення','Power supply thermal throttling',
      'Повідомлення про температурне обмеження блока живлення.','A temperature-related power supply limit.'),
    ('powerSupplyThermalShutdown','Теплове вимкнення живлення','Power supply thermal shutdown',
      'Повідомлення про захисне вимкнення блока живлення.','A protective power supply shutdown alert.'),
  ];
  static List<(String,String,String,String,String)> search(String query) {
    final q=query.trim().toLowerCase();
    return entries.where((e)=>[e.$1,e.$2,e.$3,e.$4,e.$5].any((v)=>v.toLowerCase().contains(q))).toList();
  }
}
