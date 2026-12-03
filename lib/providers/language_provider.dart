import 'package:flutter/foundation.dart';

import '../services/local_chat_database.dart';

enum AppLanguage { swahili, english }

class LanguageProvider with ChangeNotifier {
  final LocalChatDatabase? _database;
  AppLanguage _currentLanguage = AppLanguage.swahili;

  LanguageProvider({LocalChatDatabase? database}) : _database = database;

  AppLanguage get currentLanguage => _currentLanguage;
  bool get isSwahili => _currentLanguage == AppLanguage.swahili;

  Future<void> initialize() async {
    final savedLanguage = await _database?.appSetting('app_language');
    _currentLanguage = AppLanguage.values.firstWhere(
      (language) => language.name == savedLanguage,
      orElse: () => AppLanguage.swahili,
    );
  }

  Future<void> toggleLanguage() =>
      setLanguage(isSwahili ? AppLanguage.english : AppLanguage.swahili);

  Future<void> setLanguage(AppLanguage lang) async {
    if (_currentLanguage == lang) return;
    await _database?.saveAppSetting('app_language', lang.name);
    _currentLanguage = lang;
    notifyListeners();
  }

  String t(String sw, String en) {
    return isSwahili ? sw : en;
  }
}
