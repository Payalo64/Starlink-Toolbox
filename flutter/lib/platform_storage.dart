import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'report_database.dart';

/// Desktop databases remain in the current user's application data directory.
String desktopDataPath(Map<String,String> env, {required bool windows}) {
  if (windows) {
    final root = env['LOCALAPPDATA'];
    if (root == null || root.trim().isEmpty) {
      throw const FileSystemException('Local application data unavailable');
    }
    return [root,'PayalnikTech','StarlinkToolbox'].join(r'\');
  }
  final xdg = env['XDG_DATA_HOME'];
  final home = env['HOME'];
  final root = xdg != null && xdg.startsWith('/') ? xdg :
    (home != null && home.startsWith('/') ? [home,'.local','share'].join('/') : null);
  if (root == null) throw const FileSystemException('Local application data unavailable');
  return [root,'payalnik-tech','starlink-toolbox'].join('/');
}

Future<ReportDatabase> openPlatformReports() async {
  if (!Platform.isWindows && !Platform.isLinux) return ReportDatabase.open();
  final directory = Directory(desktopDataPath(Platform.environment,windows:Platform.isWindows));
  await directory.create(recursive:true);
  sqfliteFfiInit();
  return ReportDatabase.open(factory:databaseFactoryFfi,
    path:[directory.path,'toolbox_reports.db'].join(Platform.pathSeparator));
}

/// Isolated database for synthetic checks; never opens the user's history file.
Future<ReportDatabase> openSelfCheckDatabase() async {
  if(Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    return ReportDatabase.open(factory:databaseFactoryFfi,path:':memory:');
  }
  return ReportDatabase.open(path:':memory:');
}
