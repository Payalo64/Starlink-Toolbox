import 'package:flutter_test/flutter_test.dart';
import 'package:starlink_toolbox/debugdata_viewer.dart';
import 'package:starlink_toolbox/device_maintenance_report.dart';

Map<String,dynamic> devices(String json) =>
  DebugDataViewer.inspect(json)['deviceDetails'] as Map<String,dynamic>;

void main(){
  test('maintenance report preserves unknown and explicit false separately',(){
    final d=devices('{"dish":{"deviceInfo":{"hardwareVersion":"fixture"},"alerts":{"thermalThrottle":false,"thermalShutdown":true}}}');
    final r=DeviceMaintenanceReport.text(d,uk:false);
    expect(r,contains('Thermal throttling: No'));
    expect(r,contains('Thermal shutdown: Yes'));
    expect(r,contains('Motors stuck: Unknown'));
    expect(r,contains('Software version: Unknown'));
    expect(r,contains('Not live status'));
  });
  test('compares firmware labels without claiming upgrade or same device',(){
    final a=devices('{"dish":{"deviceInfo":{"hardwareVersion":"fixture","softwareVersion":"build.a"}}}');
    final b=devices('{"dish":{"deviceInfo":{"hardwareVersion":"fixture","softwareVersion":"build.b"}}}');
    final r=DeviceMaintenanceReport.comparison(a,b,uk:false);
    expect(r,contains('fixture → fixture (matches)'));
    expect(r,contains('build.a → build.b (differs)'));
    expect(r,contains('device identity is not established'));
  });
  test('missing device or version is insufficient data',(){
    final a=devices('{"dish":{"deviceInfo":{"hardwareVersion":"fixture"}}}');
    final b=devices('{"router":{"deviceInfo":{"softwareVersion":"build.b"}}}');
    final r=DeviceMaintenanceReport.comparison(a,b,uk:false);
    expect(r,contains('fixture → Unknown (insufficient data)'));
    expect(r,contains('Unknown → build.b (insufficient data)'));
  });
  test('report ignores unsupported metadata',(){
    final d=devices('{"dish":{"deviceInfo":{"hardwareVersion":"fixture","id":"SECRET"},"alerts":{"other":true}}}');
    expect(DeviceMaintenanceReport.text(d,uk:false),isNot(contains('SECRET')));
    expect(DeviceMaintenanceReport.text(d,uk:true),contains('Невідомо'));
  });
}
