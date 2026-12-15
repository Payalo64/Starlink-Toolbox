import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'report_database.dart';

/// Windows stores the database in the current user's local app-data folder.
/// Android retains the existing native sqflite backend and database path.
Future<ReportDatabase> openPlatformReports() async {
  if (!Platform.isWindows) return ReportDatabase.open();
  final root = Platform.environment['LOCALAPPDATA'];
  if (root == null || root.trim().isEmpty) {
    throw const FileSystemException('Local application data unavailable');
  }
  final sep = Platform.pathSeparator;
  final directory = Directory([root,'PayalnikTech','StarlinkToolbox'].join(sep));
  await directory.create(recursive:true);
  sqfliteFfiInit();
  return ReportDatabase.open(factory:databaseFactoryFfi,
    path:[directory.path,'toolbox_reports.db'].join(sep));
}
