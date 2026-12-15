import 'package:flutter_test/flutter_test.dart';
import 'package:starlink_toolbox/revision_catalog.dart';

void main(){
  test('distinct labels are not counts of devices',(){
    final c=RevisionCatalog();
    final details=<String,dynamic>{
      'dish':<String,dynamic>{'hardwareVersion':'fixture_rev','id':'SECRET'},
      'router':<String,dynamic>{'hardwareVersion':'fixture_rev'},
    };
    expect(c.add(details),2);
    expect(c.add(details),0);
    expect(c.entries,[('dish','fixture_rev'),('router','fixture_rev')]);
    expect(c.entries.toString(),isNot(contains('SECRET')));
  });
  test('rejects absent or malformed revision values',(){
    final c=RevisionCatalog();
    expect(c.add({'dish':<String,dynamic>{'softwareVersion':'fixture'},
      'router':<String,dynamic>{'hardwareVersion':'not a label'}}),0);
    expect(c.entries,isEmpty);
  });
  test('sorts labels, removes an entry, then clears',(){
    final c=RevisionCatalog();
    for(final name in ['z','a','m']){
      c.add({'dish':<String,dynamic>{'hardwareVersion':name}});
    }
    expect(c.entries,[('dish','a'),('dish','m'),('dish','z')]);
    c.remove(('dish','m'));
    expect(c.entries,[('dish','a'),('dish','z')]);
    c.clear();
    expect(c.entries,isEmpty);
  });
  test('bounded size and immutable view',(){
    final c=RevisionCatalog();
    for(var i=0;i<RevisionCatalog.limit+1;i++){
      c.add({'dish':<String,dynamic>{'hardwareVersion':'fixture_'+i.toString()}});
    }
    expect(c.entries.length,RevisionCatalog.limit);
    expect(()=>c.entries.clear(),throwsUnsupportedError);
  });
}
