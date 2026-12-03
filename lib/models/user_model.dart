import 'sign_language_type.dart';

class AccessibilityConfig {
  double captionFontSizeSp;
  bool highContrastEnabled;
  bool showSignLanguageWindow;
  SignLanguageType preferredSignLanguage;
  bool signVideoFpsPriority;

  AccessibilityConfig({
    this.captionFontSizeSp = 20.0,
    this.highContrastEnabled = true,
    this.showSignLanguageWindow = true,
    this.preferredSignLanguage = SignLanguageType.tsl,
    this.signVideoFpsPriority = true,
  });
}

class UserModel {
  final String id;
  String name;
  String email;
  UserRole role;
  SignLanguageType preferredSignLanguage;
  AccessibilityConfig accessibilityConfig;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.preferredSignLanguage,
    required this.accessibilityConfig,
  });
}
