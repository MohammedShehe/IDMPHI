import 'dart:io' show Directory, Platform;

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<String> initAndGetDatabasePath(String dbName) async {
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    try {
      final supportDir = await getApplicationSupportDirectory();
      final dbDir = Directory(p.join(supportDir.path, 'idmphi_data'));
      if (!await dbDir.exists()) {
        await dbDir.create(recursive: true);
      }
      return p.join(dbDir.path, dbName);
    } catch (_) {
      try {
        final docs = await getApplicationDocumentsDirectory();
        return p.join(docs.path, dbName);
      } catch (_) {
        return dbName;
      }
    }
  } else {
    // Android & iOS
    final databasesPath = await getDatabasesPath();
    return p.join(databasesPath, dbName);
  }
}

void switchToNoWebWorker() {}
