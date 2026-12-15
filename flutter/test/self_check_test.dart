import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:starlink_toolbox/report_database.dart';
import 'package:starlink_toolbox/self_check.dart';

void main() {
  sqfliteFfiInit();
  test('pure checks pass and absent SQLite is skipped', () async {
    final r=await SelfCheck.run();
    expect(r.length,6);
    expect(r.take(5).every((c)=>c.state==CheckState.passed),isTrue);
    expect(r.last.state,CheckState.skipped);
  });
  test('temporary SQLite round trip passes', () async {
    final r=await SelfCheck.run(openTemporaryDatabase:()=>ReportDatabase.open(
      factory:databaseFactoryFfi,path:inMemoryDatabasePath));
    expect(r.every((c)=>c.state==CheckState.passed),isTrue);
  });
  test('database error is reported without leaking exception', () async {
    final r=await SelfCheck.run(openTemporaryDatabase:() async {
      throw StateError('synthetic failure');
    });
    expect(r.last.id,'sqlite');
    expect(r.last.state,CheckState.failed);
    expect(r.take(5).every((c)=>c.state==CheckState.passed),isTrue);
  });
}
