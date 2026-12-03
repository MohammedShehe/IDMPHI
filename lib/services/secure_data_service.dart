import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureDataService {
  SecureDataService({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  enc.Key? _dataKey;

  static const _dataKeyName = 'idmphi_data_aes_key';
  static const _sessionKeyName = 'idmphi_session';

  Future<void> initialize() async {
    var encodedKey = await _storage.read(key: _dataKeyName);
    if (encodedKey == null) {
      final random = Random.secure();
      final bytes = Uint8List.fromList(
        List<int>.generate(32, (_) => random.nextInt(256)),
      );
      encodedKey = base64UrlEncode(bytes);
      await _storage.write(key: _dataKeyName, value: encodedKey);
    }
    _dataKey = enc.Key(base64Url.decode(encodedKey));
  }

  void initializeEphemeral() {
    final random = Random.secure();
    final bytes = Uint8List.fromList(
      List<int>.generate(32, (_) => random.nextInt(256)),
    );
    _dataKey = enc.Key(bytes);
  }

  String encryptText(String plainText) {
    final key = _requireKey();
    final iv = enc.IV.fromSecureRandom(16);
    final encrypted = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm))
        .encrypt(plainText, iv: iv);
    return '${base64UrlEncode(iv.bytes)}:${encrypted.base64}';
  }

  String decryptText(String encryptedText) {
    final key = _requireKey();
    final parts = encryptedText.split(':');
    if (parts.length != 2) {
      throw const FormatException('Invalid encrypted value');
    }
    final iv = enc.IV(base64Url.decode(parts[0]));
    return enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm))
        .decrypt(enc.Encrypted(base64Decode(parts[1])), iv: iv);
  }

  Uint8List encryptBytes(Uint8List bytes) {
    final key = _requireKey();
    final iv = enc.IV.fromSecureRandom(16);
    final encrypted = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm))
        .encryptBytes(bytes, iv: iv);
    return Uint8List.fromList([...iv.bytes, ...base64Decode(encrypted.base64)]);
  }

  Uint8List decryptBytes(Uint8List bytes) {
    final key = _requireKey();
    if (bytes.length < 16)
      throw const FormatException('Invalid encrypted data');
    final iv = enc.IV(bytes.sublist(0, 16));
    final cipherText = Uint8List.fromList(bytes.sublist(16));
    return Uint8List.fromList(
      enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm))
          .decryptBytes(enc.Encrypted(cipherText), iv: iv),
    );
  }

  Future<void> saveSession(String value) =>
      _storage.write(key: _sessionKeyName, value: value);

  Future<String?> readSession() => _storage.read(key: _sessionKeyName);

  Future<void> clearSession() => _storage.delete(key: _sessionKeyName);

  String hashPassword(String password, String salt) {
    Uint8List digest = Uint8List.fromList(utf8.encode('$salt:$password'));
    for (var i = 0; i < 120000; i++) {
      digest = Uint8List.fromList(sha256.convert(digest).bytes);
    }
    return base64UrlEncode(digest);
  }

  String generateSalt() {
    final random = Random.secure();
    final bytes = Uint8List(32);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = random.nextInt(256);
    }
    return base64UrlEncode(bytes);
  }

  enc.Key _requireKey() {
    final key = _dataKey;
    if (key == null) {
      throw StateError('Secure data service has not been initialized');
    }
    return key;
  }
}
