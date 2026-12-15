import 'dart:convert';
import 'analyzer.dart';

/// Read-only interpretation of imported diagnostic JSON. Does not access a
/// device, retain the original source, or decode embedded binary payloads.
class DebugDataViewer {
  static const maintenanceAlerts = [
    'thermalThrottle', 'thermalShutdown', 'motorsStuck',
    'powerSupplyThermalThrottle', 'powerSupplyThermalShutdown',
  ];

  static Map<String,dynamic>? object(Object? value) =>
    value is Map<String,dynamic> ? value : null;

  static String? version(Object? value) {
    if(value is! String || value.isEmpty || value.length>160) return null;
    return RegExp(r'^[A-Za-z0-9][A-Za-z0-9._+-]*$').hasMatch(value) ? value : null;
  }

  static Map<String,dynamic>? device(Object? value) {
    final envelope=object(value);
    if(envelope==null) return null;
    final nested=object(envelope['status']) ?? envelope;
    final status=object(nested['rawStatus']) ?? nested;
    final info=object(status['deviceInfo']);
    final hardware=version(info?['hardwareVersion']);
    final software=version(info?['softwareVersion']);
    final rawAlerts=object(status['alerts']);
    final alerts=<String,bool>{};
    if(rawAlerts!=null) {
      for(final name in maintenanceAlerts) {
        final v=rawAlerts[name];
        if(v is bool) alerts[name]=v;
      }
    }
    if(hardware==null && software==null && alerts.isEmpty) return null;
    return {
      if(hardware!=null) 'hardwareVersion':hardware,
      if(software!=null) 'softwareVersion':software,
      'maintenanceAlerts':alerts,
    };
  }

  /// Existing structure validation is retained before extracting known fields.
  /// Returned diagnostic data is session-only; the existing history and exports
  /// continue to use their explicit aggregate allowlists.
  static Map<String,dynamic> inspect(String source) {
    final result=Analyzer.inspect(source);
    final root=object(jsonDecode(source.replaceFirst(RegExp(r'^\uFEFF'),'')));
    final body=object(root?['debugData']) ?? root;
    final dish=device(body?['dish']);
    final router=device(body?['router']);
    if(dish!=null || router!=null) {
      result['deviceDetails']={
        if(dish!=null) 'dish':dish,
        if(router!=null) 'router':router,
      };
    }
    return result;
  }
}
