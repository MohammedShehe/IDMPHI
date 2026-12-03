import 'package:flutter/foundation.dart';

import '../models/sign_language_type.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/local_chat_database.dart';

class AuthProvider with ChangeNotifier {
  final LocalChatDatabase? _database;
  final AuthService _authService;
  late UserModel _currentUser = _emptyUser();
  bool _isSignedIn = false;

  AuthProvider({LocalChatDatabase? database, AuthService? authService})
    : _database = database,
      _authService = authService ?? AuthService();

  UserModel get currentUser => _currentUser;
  bool get isSignedIn => _isSignedIn;

  bool hasRole(UserRole role) => _isSignedIn && _currentUser.role == role;

  bool canAccess({required Set<UserRole> allowedRoles}) =>
      _isSignedIn && allowedRoles.contains(_currentUser.role);

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    required SignLanguageType signLanguage,
  }) async {
    final account = await _authService.register(
      name: name,
      email: email,
      password: password,
      role: role.name,
      preferredSignLanguage: signLanguage.name,
    );
    _applyAccount(account);
  }

  Future<void> signIn({required String email, required String password}) async {
    final account = await _authService.signIn(email: email, password: password);
    _applyAccount(account);
  }

  void _applyAccount(AuthAccount account) {
    final role = UserRole.values.firstWhere(
      (value) => value.name == account.role,
      orElse: () => UserRole.deafUser,
    );
    final language = SignLanguageType.values.firstWhere(
      (value) => value.name == account.preferredSignLanguage,
      orElse: () => SignLanguageType.tsl,
    );
    _currentUser = _user(
      id: account.id,
      name: account.name,
      email: account.email,
      role: role,
      signLanguage: language,
    );
    _isSignedIn = true;
    notifyListeners();
  }

  Future<void> initialize() async {
    await _authService.initialize();
    final session = await _authService.restoreSession();
    if (session != null) {
      final role = UserRole.values.firstWhere(
        (value) => value.name == session.role,
        orElse: () => UserRole.deafUser,
      );
      final language = SignLanguageType.values.firstWhere(
        (value) => value.name == session.preferredSignLanguage,
        orElse: () => SignLanguageType.tsl,
      );
      _currentUser = _user(
        id: session.id,
        name: session.name,
        email: session.email,
        role: role,
        signLanguage: language,
      );
      _isSignedIn = true;
      notifyListeners();
      return;
    }
    final profile = await _database?.localProfile();
    if (profile == null) return;
    final roleName = profile['role'] as String?;
    final languageName = profile['preferredSignLanguage'] as String?;
    final role = UserRole.values.firstWhere(
      (value) => value.name == roleName,
      orElse: () => UserRole.deafUser,
    );
    final language = SignLanguageType.values.firstWhere(
      (value) => value.name == languageName,
      orElse: () => SignLanguageType.tsl,
    );
    _currentUser = _user(
      id: 'local_user',
      name: profile['name'] as String,
      email: '',
      role: role,
      signLanguage: language,
    );
    _isSignedIn = true;
  }

  Future<void> setLocalProfile({
    required String name,
    required UserRole role,
    required SignLanguageType signLanguage,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Jina haliwezi kuwa tupu.');
    }
    await _database?.saveLocalProfile(
      name: trimmedName,
      role: role.name,
      preferredSignLanguage: signLanguage.name,
    );
    _currentUser = _user(
      id: 'local_user',
      name: trimmedName,
      email: '',
      role: role,
      signLanguage: signLanguage,
    );
    _isSignedIn = true;
    notifyListeners();
  }

  Future<void> signOut() async {
    await _authService.signOut();
    await _database?.clearLocalProfile();
    _currentUser = _emptyUser();
    _isSignedIn = false;
    notifyListeners();
  }

  Future<void> updateSignLanguagePreference(
    SignLanguageType signLanguage,
  ) async {
    _currentUser.preferredSignLanguage = signLanguage;
    _currentUser.accessibilityConfig.preferredSignLanguage = signLanguage;
    await _persistProfile();
    notifyListeners();
  }

  Future<void> updateUserName(String name) async {
    if (name.trim().isEmpty) return;
    _currentUser.name = name.trim();
    await _persistProfile();
    notifyListeners();
  }

  Future<void> updateUserRole(UserRole role) async {
    _currentUser.role = role;
    await _persistProfile();
    notifyListeners();
  }

  void updateCaptionFontSize(double sizeSp) {
    _currentUser.accessibilityConfig.captionFontSizeSp = sizeSp;
    notifyListeners();
  }

  void toggleHighContrast(bool enabled) {
    _currentUser.accessibilityConfig.highContrastEnabled = enabled;
    notifyListeners();
  }

  void toggleSignWindow(bool show) {
    _currentUser.accessibilityConfig.showSignLanguageWindow = show;
    notifyListeners();
  }

  Future<void> _persistProfile() async {
    if (!_isSignedIn) return;
    await _database?.saveLocalProfile(
      name: _currentUser.name,
      role: _currentUser.role.name,
      preferredSignLanguage: _currentUser.preferredSignLanguage.name,
    );
  }

  UserModel _user({
    String id = 'local_user',
    required String name,
    String email = '',
    required UserRole role,
    required SignLanguageType signLanguage,
  }) {
    return UserModel(
      id: id,
      name: name,
      email: email,
      role: role,
      preferredSignLanguage: signLanguage,
      accessibilityConfig: AccessibilityConfig(
        captionFontSizeSp: 22,
        highContrastEnabled: true,
        showSignLanguageWindow: true,
        preferredSignLanguage: signLanguage,
      ),
    );
  }

  UserModel _emptyUser() => _user(
    name: '',
    role: UserRole.deafUser,
    signLanguage: SignLanguageType.tsl,
  );
}
