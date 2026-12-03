import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'secure_data_service.dart';

class AuthException implements Exception {
  final String code;
  final String message;
  const AuthException(this.code, this.message);

  @override
  String toString() => message;
}

class AuthAccount {
  final String id;
  final String name;
  final String email;
  final String role;
  final String preferredSignLanguage;

  const AuthAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.preferredSignLanguage,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role,
    'preferredSignLanguage': preferredSignLanguage,
  };

  factory AuthAccount.fromJson(Map<String, dynamic> json) => AuthAccount(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    role: json['role'] as String,
    preferredSignLanguage: json['preferredSignLanguage'] as String? ?? 'tsl',
  );
}

class AuthService {
  AuthService({SecureDataService? secureData})
    : secureData = secureData ?? SecureDataService();

  final SecureDataService secureData;
  final Map<String, String> _credentialHashes = {};
  final Map<String, String> _credentialSalts = {};
  final Map<String, AuthAccount> _accounts = {};

  static const _accountsKey = 'idmphi_auth_accounts';

  Future<void> initialize() async {
    await secureData.initialize();
    const storage = FlutterSecureStorage();
    final encodedAccounts = await storage.read(key: _accountsKey);
    if (encodedAccounts != null) {
      final list = jsonDecode(encodedAccounts) as List<dynamic>;
      for (final item in list) {
        final account = AuthAccount.fromJson(
          Map<String, dynamic>.from(item as Map),
        );
        _accounts[account.email] = account;
        _credentialSalts[account.email] =
            await storage.read(key: 'idmphi_salt_${account.id}') ?? '';
        _credentialHashes[account.email] =
            await storage.read(key: 'idmphi_hash_${account.id}') ?? '';
      }
    }
  }

  Future<AuthAccount> register({
    required String name,
    required String email,
    required String password,
    required String role,
    required String preferredSignLanguage,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!const {'admin', 'host', 'interpreter', 'participant'}.contains(role)) {
      throw const AuthException(
        'invalid_role',
        'The selected account role is not permitted',
      );
    }
    if (name.trim().isEmpty) {
      throw const AuthException('invalid_name', 'Full name is required');
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalizedEmail)) {
      throw const AuthException('invalid_email', 'Enter a valid email address');
    }
    if (password.length < 10) {
      throw const AuthException(
        'weak_password',
        'Password must contain at least 10 characters',
      );
    }
    if (_accounts.containsKey(normalizedEmail)) {
      throw const AuthException('email_exists', 'An account already exists');
    }

    final id = '${DateTime.now().microsecondsSinceEpoch}_$normalizedEmail'
        .hashCode
        .toUnsigned(32)
        .toString();
    final salt = secureData.generateSalt();
    final hash = secureData.hashPassword(password, salt);
    const storage = FlutterSecureStorage();
    await storage.write(key: 'idmphi_salt_$id', value: salt);
    await storage.write(key: 'idmphi_hash_$id', value: hash);

    final account = AuthAccount(
      id: id,
      name: name.trim(),
      email: normalizedEmail,
      role: role,
      preferredSignLanguage: preferredSignLanguage,
    );
    _accounts[normalizedEmail] = account;
    _credentialSalts[normalizedEmail] = salt;
    _credentialHashes[normalizedEmail] = hash;
    await _persistAccounts();
    await secureData.saveSession(jsonEncode(account.toJson()));
    return account;
  }

  Future<AuthAccount> signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final account = _accounts[normalizedEmail];
    final salt = _credentialSalts[normalizedEmail];
    final expectedHash = _credentialHashes[normalizedEmail];
    if (account == null || salt == null || expectedHash == null) {
      throw const AuthException(
        'invalid_credentials',
        'Email or password is incorrect',
      );
    }
    final suppliedHash = secureData.hashPassword(password, salt);
    if (suppliedHash != expectedHash) {
      throw const AuthException(
        'invalid_credentials',
        'Email or password is incorrect',
      );
    }
    await secureData.saveSession(jsonEncode(account.toJson()));
    return account;
  }

  Future<AuthAccount?> restoreSession() async {
    final value = await secureData.readSession();
    if (value == null) return null;
    try {
      final account = AuthAccount.fromJson(
        Map<String, dynamic>.from(jsonDecode(value) as Map),
      );
      return _accounts.containsKey(account.email) ? account : null;
    } on FormatException {
      await signOut();
      return null;
    }
  }

  Future<void> signOut() => secureData.clearSession();

  Future<void> _persistAccounts() async {
    const storage = FlutterSecureStorage();
    final encoded = jsonEncode(
      _accounts.values.map((account) => account.toJson()).toList(),
    );
    await storage.write(key: _accountsKey, value: encoded);
  }
}
