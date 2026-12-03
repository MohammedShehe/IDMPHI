import 'package:flutter_test/flutter_test.dart';
import 'package:idmphi_app/providers/language_provider.dart';
import 'package:idmphi_app/services/local_chat_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('language preference persists in local app settings', () async {
    final sqlite = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(sqlite.close);
    final database = await LocalChatDatabase.fromDatabase(sqlite);
    final language = LanguageProvider(database: database);
    await language.initialize();

    expect(language.currentLanguage, AppLanguage.swahili);
    await language.setLanguage(AppLanguage.english);

    final restoredLanguage = LanguageProvider(database: database);
    await restoredLanguage.initialize();
    expect(restoredLanguage.currentLanguage, AppLanguage.english);

    language.dispose();
    restoredLanguage.dispose();
  });
}
