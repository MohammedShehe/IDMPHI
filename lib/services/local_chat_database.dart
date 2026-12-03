import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../models/chat_message.dart';
import '../models/caption_message.dart';
import 'database_init_stub.dart'
    if (dart.library.io) 'database_init_io.dart'
    if (dart.library.js_interop) 'database_init_web.dart'
    as db_init;
import 'local_voice_file_stub.dart'
    if (dart.library.io) 'local_voice_file_io.dart'
    if (dart.library.js_interop) 'local_voice_file_web.dart'
    as local_file;
import 'secure_data_service.dart';

class LocalChatDatabase {
  final Database _database;
  final SecureDataService _secureData;

  LocalChatDatabase._(this._database, this._secureData);

  static Future<LocalChatDatabase> open() async {
    final secureData = SecureDataService();
    try {
      await secureData.initialize();
    } catch (error) {
      // Some platforms (for example a browser served over plain HTTP, or a
      // desktop without a credential store) cannot keep the key. Keep the app
      // usable with a key that lasts for this session instead of failing.
      debugPrint('Secure key storage unavailable, using a session key: $error');
      secureData.initializeEphemeral();
    }
    final databasePath = await db_init.initAndGetDatabasePath('chat_local.db');
    Database database;
    try {
      database = await _open(databasePath);
    } catch (error) {
      if (kIsWeb) {
        db_init.switchToNoWebWorker();
        database = await _open(databasePath);
      } else {
        rethrow;
      }
    }
    return LocalChatDatabase._(database, secureData);
  }

  static Future<Database> _open(String path) {
    return openDatabase(
      path,
      version: 5,
      onCreate: (db, version) => _createSchema(db),
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE chat_messages ADD COLUMN audioBytes BLOB',
          );
        }
        await _createSchema(db);
      },
    );
  }

  @visibleForTesting
  static Future<LocalChatDatabase> fromDatabase(Database database) async {
    await _createSchema(database);
    final secureData = SecureDataService();
    try {
      await secureData.initialize();
    } catch (_) {
      secureData.initializeEphemeral();
    }
    return LocalChatDatabase._(database, secureData);
  }

  static Future<void> _createSchema(DatabaseExecutor database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS chat_messages (
        id TEXT PRIMARY KEY,
        meetingId TEXT NOT NULL,
        senderId TEXT NOT NULL,
        senderName TEXT NOT NULL,
        isMe INTEGER NOT NULL DEFAULT 0,
        message TEXT NOT NULL,
        isNote INTEGER NOT NULL DEFAULT 0,
        recipientType TEXT NOT NULL DEFAULT 'everyone',
        selectedRecipients TEXT NOT NULL DEFAULT '[]',
        isAudioMessage INTEGER NOT NULL DEFAULT 0,
        localAudioPath TEXT,
        audioBytes BLOB,
        duration INTEGER NOT NULL DEFAULT 0,
        timestamp TEXT NOT NULL,
        isDeleted INTEGER NOT NULL DEFAULT 0,
        attachmentBytes BLOB,
        attachmentName TEXT,
        attachmentType TEXT
      )
    ''');
    await database.execute('''
      CREATE TABLE IF NOT EXISTS local_profile (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        name TEXT NOT NULL,
        role TEXT NOT NULL,
        preferredSignLanguage TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        settingKey TEXT PRIMARY KEY,
        settingValue TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE IF NOT EXISTS meeting_captions (
        id TEXT PRIMARY KEY,
        meetingId TEXT NOT NULL,
        senderName TEXT NOT NULL,
        text TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        languageCode TEXT NOT NULL DEFAULT 'sw',
        isNonVerbal INTEGER NOT NULL DEFAULT 0,
        translatedText TEXT,
        translatedLanguageCode TEXT
      )
    ''');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS chat_messages_meeting_timestamp '
      'ON chat_messages (meetingId, timestamp)',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS meeting_captions_meeting_timestamp '
      'ON meeting_captions (meetingId, timestamp)',
    );
  }

  Future<List<CaptionMessage>> captionsForMeeting(String meetingId) async {
    final rows = await _database.query(
      'meeting_captions',
      where: 'meetingId = ?',
      whereArgs: [meetingId],
      orderBy: 'timestamp ASC, rowid ASC',
    );
    return rows.map(_captionFromRow).toList(growable: false);
  }

  Future<void> saveCaption(String meetingId, CaptionMessage caption) async {
    await _database.insert(
      'meeting_captions',
      _rowFromCaption(meetingId, caption),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateCaptionTranslation(
    String captionId,
    String translatedText,
    String translatedLanguageCode,
  ) async {
    await _database.update(
      'meeting_captions',
      {
        'translatedText': _secureData.encryptText(translatedText),
        'translatedLanguageCode': translatedLanguageCode,
      },
      where: 'id = ?',
      whereArgs: [captionId],
    );
  }

  Future<List<ChatMessage>> messagesForMeeting(String meetingId) async {
    final rows = await _database.query(
      'chat_messages',
      where: 'meetingId = ? AND isDeleted = 0',
      whereArgs: [meetingId],
      orderBy: 'timestamp ASC, rowid ASC',
    );
    return rows.map(_messageFromRow).toList(growable: false);
  }

  Future<void> saveMessage(String meetingId, ChatMessage message) async {
    await _database.insert(
      'chat_messages',
      _rowFromMessage(meetingId, message),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> localProfile() async {
    final rows = await _database.query('local_profile', limit: 1);
    if (rows.isEmpty) return null;
    final row = Map<String, Object?>.from(rows.first);
    final name = row['name'] as String?;
    if (name != null) row['name'] = _decryptText(name);
    return row;
  }

  Future<void> saveLocalProfile({
    required String name,
    required String role,
    required String preferredSignLanguage,
  }) async {
    await _database.insert('local_profile', {
      'id': 1,
      'name': _secureData.encryptText(name),
      'role': role,
      'preferredSignLanguage': preferredSignLanguage,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> clearLocalProfile() async {
    await _database.delete('local_profile', where: 'id = 1');
  }

  Future<String?> appSetting(String key) async {
    final rows = await _database.query(
      'app_settings',
      columns: ['settingValue'],
      where: 'settingKey = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final value = rows.first['settingValue'] as String;
    return _decryptText(value);
  }

  Future<void> saveAppSetting(String key, String value) async {
    await _database.insert('app_settings', {
      'settingKey': key,
      'settingValue': _secureData.encryptText(value),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteMessage(String messageId) async {
    final rows = await _database.query(
      'chat_messages',
      columns: ['localAudioPath'],
      where: 'id = ? AND isDeleted = 0',
      whereArgs: [messageId],
      limit: 1,
    );
    if (rows.isEmpty) return;

    final storedAudioPath = rows.first['localAudioPath'] as String?;
    final audioPath = storedAudioPath == null
        ? null
        : _decryptText(storedAudioPath);
    if (!kIsWeb && audioPath != null && audioPath.isNotEmpty) {
      try {
        await local_file.deleteVoiceFile(audioPath);
      } catch (_) {}
    }

    await _database.update(
      'chat_messages',
      {'isDeleted': 1, 'localAudioPath': null, 'audioBytes': null},
      where: 'id = ?',
      whereArgs: [messageId],
    );
  }

  Map<String, Object?> _rowFromMessage(String meetingId, ChatMessage message) =>
      {
        'id': message.id,
        'meetingId': meetingId,
        'senderId': message.senderId,
        'senderName': _secureData.encryptText(message.senderName),
        'isMe': message.isMe ? 1 : 0,
        'message': _secureData.encryptText(message.message),
        'isNote': message.isNote ? 1 : 0,
        'recipientType': message.recipientType,
        'selectedRecipients': jsonEncode(message.selectedRecipients),
        'isAudioMessage': message.isAudioMessage ? 1 : 0,
        'localAudioPath': message.audioPath == null
            ? null
            : _secureData.encryptText(message.audioPath!),
        'audioBytes': message.voiceBytes == null
            ? null
            : _secureData.encryptBytes(message.voiceBytes!),
        'duration': message.durationSeconds,
        'timestamp': message.timestamp,
        'isDeleted': message.isDeleted ? 1 : 0,
        'attachmentBytes': message.attachmentBytes == null
            ? null
            : _secureData.encryptBytes(message.attachmentBytes!),
        'attachmentName': message.attachmentName == null
            ? null
            : _secureData.encryptText(message.attachmentName!),
        'attachmentType': message.attachmentType,
      };

  Map<String, Object?> _rowFromCaption(
    String meetingId,
    CaptionMessage caption,
  ) => {
    'id': caption.id,
    'meetingId': meetingId,
    'senderName': _secureData.encryptText(caption.senderName),
    'text': _secureData.encryptText(caption.text),
    'timestamp': caption.timestamp,
    'languageCode': caption.languageCode,
    'isNonVerbal': caption.isNonVerbal ? 1 : 0,
    'translatedText': caption.translatedText == null
        ? null
        : _secureData.encryptText(caption.translatedText!),
    'translatedLanguageCode': caption.translatedLanguageCode,
  };

  CaptionMessage _captionFromRow(Map<String, Object?> row) => CaptionMessage(
    id: row['id'] as String,
    senderName: _decryptText(row['senderName'] as String),
    text: _decryptText(row['text'] as String),
    timestamp: row['timestamp'] as String,
    languageCode: row['languageCode'] as String? ?? 'sw',
    isNonVerbal: (row['isNonVerbal'] as int? ?? 0) == 1,
    translatedText: row['translatedText'] == null
        ? null
        : _decryptText(row['translatedText'] as String),
    translatedLanguageCode: row['translatedLanguageCode'] as String?,
  );

  ChatMessage _messageFromRow(Map<String, Object?> row) {
    final encodedRecipients = row['selectedRecipients'] as String? ?? '[]';
    final decodedRecipients = jsonDecode(encodedRecipients);
    return ChatMessage(
      id: row['id'] as String,
      senderId: row['senderId'] as String? ?? '',
      senderName: _decryptText(row['senderName'] as String),
      isMe: (row['isMe'] as int? ?? 0) == 1,
      message: _decryptText(row['message'] as String),
      timestamp: row['timestamp'] as String,
      isDeleted: (row['isDeleted'] as int? ?? 0) == 1,
      isNote: (row['isNote'] as int? ?? 0) == 1,
      recipientType: row['recipientType'] as String? ?? 'everyone',
      selectedRecipients: decodedRecipients is List
          ? decodedRecipients.cast<String>()
          : const [],
      isAudioMessage: (row['isAudioMessage'] as int? ?? 0) == 1,
      audioPath: row['localAudioPath'] == null
          ? null
          : _decryptText(row['localAudioPath'] as String),
      voiceBytes: row['audioBytes'] == null
          ? null
          : _decryptBytes(row['audioBytes'] as Uint8List),
      durationSeconds: row['duration'] as int? ?? 0,
      attachmentBytes: row['attachmentBytes'] == null
          ? null
          : _decryptBytes(row['attachmentBytes'] as Uint8List),
      attachmentName: row['attachmentName'] == null
          ? null
          : _decryptText(row['attachmentName'] as String),
      attachmentType: row['attachmentType'] as String?,
    );
  }

  String _decryptText(String value) {
    try {
      return _secureData.decryptText(value);
    } on FormatException {
      return value;
    }
  }

  Uint8List _decryptBytes(Uint8List value) {
    try {
      return _secureData.decryptBytes(value);
    } on FormatException {
      return value;
    }
  }

  Future<void> close() => _database.close();
}
