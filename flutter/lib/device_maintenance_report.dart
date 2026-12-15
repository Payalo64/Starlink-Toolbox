/// A read-only report of the explicitly imported maintenance fields.
/// No identifiers, location, network data, or live status.
class DeviceMaintenanceReport {
  static String label(String key,{required bool uk}) => switch(key) {
    'hardwareVersion'=>uk?'Апаратна ревізія':'Hardware revision',
    'softwareVersion'=>uk?'Версія ПЗ':'Software version',
    'thermalThrottle'=>uk?'Теплове обмеження':'Thermal throttling',
    'thermalShutdown'=>uk?'Теплове вимкнення':'Thermal shutdown',
    'motorsStuck'=>uk?'Заклинювання двигунів':'Motors stuck',
    'powerSupplyThermalThrottle'=>uk?'Теплове обмеження блока живлення':'Power supply thermal throttling',
    'powerSupplyThermalShutdown'=>uk?'Теплове вимкнення блока живлення':'Power supply thermal shutdown',
    _=>key,
  };

  static String explanation(String key,{required bool uk}) => switch(key) {
    'thermalThrottle'=>uk?'У звіті позначено теплове обмеження.':'The report flags thermal throttling.',
    'thermalShutdown'=>uk?'У звіті позначено теплове вимкнення.':'The report flags thermal shutdown.',
    'motorsStuck'=>uk?'У звіті позначено заклинювання механізму.':'The report flags a stuck motor mechanism.',
    'powerSupplyThermalThrottle'=>uk?'У звіті позначено теплове обмеження живлення.':'The report flags power supply thermal throttling.',
    'powerSupplyThermalShutdown'=>uk?'У звіті позначено теплове вимкнення живлення.':'The report flags power supply thermal shutdown.',
    _=>uk?'Невідоме повідомлення.':'Unknown alert.',
  };

  static const versionFields=['hardwareVersion','softwareVersion'];
  static const alertFields=['thermalThrottle','thermalShutdown','motorsStuck',
    'powerSupplyThermalThrottle','powerSupplyThermalShutdown'];

  static String value(Object? v,{required bool uk}) {
    if(v is bool) return v?(uk?'Так':'Yes'):(uk?'Ні':'No');
    if(v is String && v.isNotEmpty) return v;
    return uk?'Невідомо':'Unknown';
  }
  static Map? section(Map<String,dynamic> devices,String kind) {
    final d=devices[kind];
    return d is Map?d:null;
  }
  static String text(Map<String,dynamic> devices,{required bool uk}) {
    final lines=<String>[
      'STARLINK TOOLBOX',
      uk?'Звіт за імпортованими даними':'Imported data report',
      uk?'Не поточний стан та не оцінка справності.':'Not live status or a health assessment.',
    ];
    for(final kind in ['dish','router']) {
      final d=section(devices,kind);
      if(d==null) continue;
      lines.add('');
      lines.add(kind=='dish'?(uk?'Термінал':'Dish'):(uk?'Роутер':'Router'));
      for(final k in versionFields) {
        lines.add(label(k,uk:uk)+': '+value(d[k],uk:uk));
      }
      final alerts=d['maintenanceAlerts'];
      for(final k in alertFields) {
        final v=alerts is Map?alerts[k]:null;
        lines.add(label(k,uk:uk)+': '+value(v is bool?v:null,uk:uk));
        if(v==true) lines.add(explanation(k,uk:uk));
      }
    }
    return lines.join('\n');
  }

  /// Equality only: release labels are not assumed to have semantic ordering.
  static String comparison(Map<String,dynamic> before,Map<String,dynamic> after,
      {required bool uk}) {
    final lines=<String>[uk?'Порівняння полів двох файлів; ідентичність пристроїв не встановлена.':
      'Comparison of fields in two files; device identity is not established.'];
    for(final kind in ['dish','router']) {
      final a=section(before,kind), b=section(after,kind);
      if(a==null && b==null) continue;
      lines.add('');
      lines.add(kind=='dish'?(uk?'Термінал':'Dish'):(uk?'Роутер':'Router'));
      for(final key in versionFields) {
        final x=a?[key], y=b?[key];
        final status=x is! String || y is! String?(uk?'недостатньо даних':'insufficient data'):
          x==y?(uk?'збігається':'matches'):(uk?'відрізняється':'differs');
        lines.add(label(key,uk:uk)+': '+value(x,uk:uk)+' → '+value(y,uk:uk)+' ('+status+')');
      }
    }
    return lines.join('\n');
  }
}
