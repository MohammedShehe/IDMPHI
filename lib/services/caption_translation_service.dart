import 'package:flutter/foundation.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:translator/translator.dart';

bool get captionTranslationRequiresInternet =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.windows ||
    defaultTargetPlatform == TargetPlatform.macOS ||
    defaultTargetPlatform == TargetPlatform.linux;

abstract interface class CaptionTranslationService {
  Future<String> translate({
    required String text,
    required String sourceLanguageCode,
    required String targetLanguageCode,
    required bool allowInternetTranslation,
  });
}

class PlatformCaptionTranslationService implements CaptionTranslationService {
  final GoogleTranslator _onlineTranslator;

  PlatformCaptionTranslationService({GoogleTranslator? onlineTranslator})
    : _onlineTranslator = onlineTranslator ?? GoogleTranslator();

  @override
  Future<String> translate({
    required String text,
    required String sourceLanguageCode,
    required String targetLanguageCode,
    required bool allowInternetTranslation,
  }) async {
    if (text.trim().isEmpty || sourceLanguageCode == targetLanguageCode) {
      return text;
    }

    if (captionTranslationRequiresInternet) {
      if (!allowInternetTranslation) {
        throw StateError('Internet translation requires user consent.');
      }
      final result = await _onlineTranslator.translate(
        text,
        from: _onlineCode(sourceLanguageCode),
        to: _onlineCode(targetLanguageCode),
      );
      return result.text;
    }

    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      throw UnsupportedError('Translation is not supported on this platform.');
    }

    final source = _languageFromCode(sourceLanguageCode);
    final target = _languageFromCode(targetLanguageCode);
    if (source == null || target == null) {
      throw ArgumentError('Unsupported translation language.');
    }

    final translator = OnDeviceTranslator(
      sourceLanguage: source,
      targetLanguage: target,
    );
    try {
      return await translator.translateText(text);
    } finally {
      await translator.close();
    }
  }

  String _onlineCode(String code) => code == 'zh' ? 'zh-cn' : code;

  TranslateLanguage? _languageFromCode(String code) {
    for (final language in TranslateLanguage.values) {
      if (language.bcpCode == code) return language;
    }
    return null;
  }
}
