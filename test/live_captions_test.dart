import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:idmphi_app/models/caption_message.dart';
import 'package:idmphi_app/models/chat_message.dart';
import 'package:idmphi_app/providers/meeting_provider.dart';
import 'package:idmphi_app/services/caption_translation_service.dart';
import 'package:idmphi_app/services/local_chat_database.dart';
import 'package:idmphi_app/services/transcript_export_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test(
    'partial speech is temporary and final captions persist with translation',
    () async {
      final sqlite = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
      );
      addTearDown(sqlite.close);
      final database = await LocalChatDatabase.fromDatabase(sqlite);
      final provider = MeetingProvider(
        chatDatabase: database,
        translationService: _FakeCaptionTranslationService(),
      );
      addTearDown(provider.dispose);

      final meeting = provider.startInstantMeeting('Kikao', 'Amina');
      provider.configureLiveTranslation(
        enabled: true,
        allowInternetTranslation: true,
      );
      provider.setTargetTranslationLanguage('English', code: 'en');

      await provider.updateLocalCaption(
        'Habari za',
        isFinal: false,
        languageCode: 'sw',
      );
      expect(provider.liveCaptions, isEmpty);
      expect(provider.liveCaptionDraft, 'Habari za');

      await provider.updateLocalCaption(
        'Habari za asubuhi.',
        isFinal: true,
        languageCode: 'sw',
      );
      expect(provider.liveCaptionDraft, isEmpty);
      expect(
        provider.liveCaptions.single.translatedText,
        'Habari za asubuhi. → en',
      );
      final saved = await database.captionsForMeeting(meeting.id);
      expect(saved.single.text, 'Habari za asubuhi.');
      expect(saved.single.translatedText, 'Habari za asubuhi. → en');
      final rawRow = await sqlite.query(
        'meeting_captions',
        columns: ['text', 'translatedText'],
      );
      expect(rawRow.single['text'], isNot('Habari za asubuhi.'));
      expect(rawRow.single['translatedText'], isNot('Habari za asubuhi. → en'));
    },
  );

  test('chat message and voice bytes are encrypted at rest', () async {
    final sqlite = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(sqlite.close);
    final database = await LocalChatDatabase.fromDatabase(sqlite);
    await database.saveMessage(
      'meeting-private',
      ChatMessage(
        id: 'voice-1',
        senderName: 'Amina',
        message: 'Siri ya faragha',
        timestamp: DateTime(2026).toIso8601String(),
        isAudioMessage: true,
        voiceBytes: Uint8List.fromList([1, 2, 3, 4, 5]),
      ),
    );

    final raw = await sqlite.query(
      'chat_messages',
      columns: ['message', 'audioBytes'],
    );
    expect(raw.single['message'], isNot('Siri ya faragha'));
    expect(
      (raw.single['audioBytes'] as Uint8List),
      isNot(orderedEquals([1, 2, 3, 4, 5])),
    );
  });

  test('transcript export includes original and translated lines', () {
    final text = TranscriptExportService.formatTranscript([
      CaptionMessage(
        id: 'caption-1',
        senderName: 'Maikrofoni ya kifaa',
        text: 'Habari.',
        timestamp: '10:00:00',
        translatedText: 'Hello.',
        translatedLanguageCode: 'en',
      ),
    ], title: 'Meeting captions');

    expect(text, contains('Meeting captions'));
    expect(text, contains('[10:00:00] Maikrofoni ya kifaa: Habari.'));
    expect(text, contains('Translation: Hello.'));
  });
}

class _FakeCaptionTranslationService implements CaptionTranslationService {
  @override
  Future<String> translate({
    required String text,
    required String sourceLanguageCode,
    required String targetLanguageCode,
    required bool allowInternetTranslation,
  }) async {
    return '$text → $targetLanguageCode';
  }
}
