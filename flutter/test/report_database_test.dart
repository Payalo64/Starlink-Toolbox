import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:starlink_toolbox/report_database.dart';

void main() {
  sqfliteFfiInit();
  late ReportDatabase db;
  const a = {'nodes':3,'keys':1,'depth':2};
  const b = {'nodes':5,'keys':2,'depth':1};
  setUp(() async {
    db = await ReportDatabase.open(factory:databaseFactoryFfi,path:inMemoryDatabasePath);
  });
  tearDown(() async { await db.close(); });
  test('stores ordered summary rows', () async {
    await db.replace([b,a]);
    expect(await db.load(),[b,a]);
  });
  test('strips unexpected fields', () async {
    await db.replace([{...a,'private':123}]);
    expect(await db.load(),[a]);
  });
  test('bounds history', () async {
    await db.replace(List.filled(40,a));
    expect((await db.load()).length,30);
  });
  test('migrates existing preferences only once', () async {
    const old = '[{"nodes":3,"keys":1,"depth":2}]';
    await db.migrateLegacy(old);
    expect(await db.load(),[a]);
    await db.replace([]);
    await db.migrateLegacy(old);
    expect(await db.load(),isEmpty);
  });
  test('invalid rows cannot erase existing data', () async {
    await db.replace([a]);
    await expectLater(db.replace([{'nodes':0,'keys':0,'depth':0}]),throwsFormatException);
    expect(await db.load(),[a]);
  });
  test('migration preserves existing SQLite records', () async {
    await db.replace([b]);
    await db.migrateLegacy('[{"nodes":3,"keys":1,"depth":2}]');
    expect(await db.load(),[b]);
  });
  test('partly damaged legacy records recovered', () async {
    await db.migrateLegacy('[null,{"nodes":3,"keys":1,"depth":2}]');
    expect(await db.load(),[a]);
  });
}
