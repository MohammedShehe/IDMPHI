import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

Future<String> initAndGetDatabasePath(String dbName) async {
  databaseFactory = databaseFactoryFfiWeb;
  return dbName;
}

void switchToNoWebWorker() {
  databaseFactory = databaseFactoryFfiWebNoWebWorker;
}
