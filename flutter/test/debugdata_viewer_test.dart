import 'package:flutter_test/flutter_test.dart';
import 'package:starlink_toolbox/debugdata_viewer.dart';

void main() {
  test('older top-level dish format preserves actual version fields', () {
    final r=DebugDataViewer.inspect('{"dish":{"deviceInfo":{"hardwareVersion":"rev3_proto2","softwareVersion":"fixture.release"},"alerts":{"thermalThrottle":true,"thermalShutdown":false}}}');
    final d=r['deviceDetails']['dish'];
    expect(d['hardwareVersion'],'rev3_proto2');
    expect(d['softwareVersion'],'fixture.release');
    expect(d['maintenanceAlerts'],{'thermalThrottle':true,'thermalShutdown':false});
  });
  test('nested status and rawStatus normalize both devices', () {
    final r=DebugDataViewer.inspect('{"dish":{"status":{"deviceInfo":{"hardwareVersion":"fixture_dish"}}},"router":{"rawStatus":{"deviceInfo":{"hardwareVersion":"fixture_router","softwareVersion":"fixture.v1"}}}}');
    expect(r['deviceDetails']['dish']['hardwareVersion'],'fixture_dish');
    expect(r['deviceDetails']['router']['softwareVersion'],'fixture.v1');
  });
  test('wrapped debugData supported', () {
    final r=DebugDataViewer.inspect('{"debugData":{"dish":{"rawStatus":{"deviceInfo":{"hardwareVersion":"fixture"}}}}}');
    expect(r['deviceDetails']['dish']['hardwareVersion'],'fixture');
  });
  test('unrelated and malformed device fields do not become a report', () {
    expect(DebugDataViewer.inspect('{"dish":{"deviceInfo":{"id":"SECRET","softwareVersion":123}}}')['deviceDetails'],isNull);
    expect(DebugDataViewer.inspect('{"dish":42,"router":{"status":[]}}')['deviceDetails'],isNull);
  });
  test('excludes identifying and unknown fields, ignores binary payload', () {
    final r=DebugDataViewer.inspect('{"dish":{"deviceInfo":{"hardwareVersion":"fixture","id":"SECRET"},"_proto":"SECRET","alerts":{"unknown":true,"thermalThrottle":"true"}}}');
    expect(r.toString(),isNot(contains('SECRET')));
    expect(r['deviceDetails']['dish']['maintenanceAlerts'],isEmpty);
    expect(r['deviceDetails']['dish'].keys,containsAll(['hardwareVersion','maintenanceAlerts']));
  });
  test('missing alerts never synthesized as false', () {
    final r=DebugDataViewer.inspect('{"dish":{"deviceInfo":{"hardwareVersion":"fixture"}}}');
    expect(r['deviceDetails']['dish']['maintenanceAlerts'],isEmpty);
  });
  test('invalid JSON still rejected', () {
    expect(()=>DebugDataViewer.inspect('{'),throwsFormatException);
  });
}
