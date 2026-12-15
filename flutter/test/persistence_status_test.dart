import 'package:flutter_test/flutter_test.dart';
import 'package:starlink_toolbox/persistence_status.dart';

void main() {
  test('preferences success cannot hide history failure', () {
    final s=PersistenceStatus();
    s.begin(rows:true);
    s.finish(rowsOk:false);
    s.finish(preferencesOk:true);
    expect(s.historyFailed,isTrue);
    expect(s.historyPending,isFalse);
  });
  test('history success cannot hide preferences failure', () {
    final s=PersistenceStatus();
    s.finish(preferencesOk:false);
    s.begin(rows:true);
    s.finish(rowsOk:true);
    expect(s.preferencesFailed,isTrue);
    expect(s.historyFailed,isFalse);
  });
  test('queued writes stay pending until all complete', () {
    final s=PersistenceStatus();
    s.begin(rows:true);
    s.begin(rows:true);
    s.finish(rowsOk:true);
    expect(s.historyPending,isTrue);
    s.finish(rowsOk:false);
    expect(s.historyPending,isFalse);
    expect(s.historyFailed,isTrue);
  });
  test('successful retry clears only its own error', () {
    final s=PersistenceStatus();
    s.finish(preferencesOk:false,rowsOk:false);
    s.begin(rows:true);
    s.finish(rowsOk:true);
    expect(s.historyFailed,isFalse);
    expect(s.preferencesFailed,isTrue);
  });
}
