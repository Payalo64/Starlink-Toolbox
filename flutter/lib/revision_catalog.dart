import 'debugdata_viewer.dart';

/// Session-only reference of distinct hardware revision labels from imported
/// files. Not a device inventory: no IDs, counts of units or firmware history.
class RevisionCatalog {
  static const limit=100;
  final Set<(String,String)> _entries={};
  List<(String,String)> get entries {
    final rows=_entries.toList();
    rows.sort((a,b){
      final kind=a.$1.compareTo(b.$1);
      return kind!=0?kind:a.$2.compareTo(b.$2);
    });
    return List.unmodifiable(rows);
  }

  int add(Map<String,dynamic> details) {
    var added=0;
    for(final kind in ['dish','router']){
      final section=DebugDataViewer.object(details[kind]);
      final revision=DebugDataViewer.version(section?['hardwareVersion']);
      if(revision==null || _entries.length>=limit) continue;
      if(_entries.add((kind,revision))) added++;
    }
    return added;
  }

  void remove((String,String) entry)=>_entries.remove(entry);
  void clear()=>_entries.clear();
}
