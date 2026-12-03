class CaptionMessage {
  final String id;
  final String senderName;
  final String text;
  final String timestamp;
  final bool isNonVerbal;
  final String languageCode;
  final String? translatedText;
  final String? translatedLanguageCode;
  final bool isFinal;

  CaptionMessage({
    required this.id,
    required this.senderName,
    required this.text,
    required this.timestamp,
    this.isNonVerbal = false,
    this.languageCode = 'sw',
    this.translatedText,
    this.translatedLanguageCode,
    this.isFinal = true,
  });

  CaptionMessage copyWith({
    String? translatedText,
    String? translatedLanguageCode,
  }) {
    return CaptionMessage(
      id: id,
      senderName: senderName,
      text: text,
      timestamp: timestamp,
      isNonVerbal: isNonVerbal,
      languageCode: languageCode,
      translatedText: translatedText ?? this.translatedText,
      translatedLanguageCode:
          translatedLanguageCode ?? this.translatedLanguageCode,
      isFinal: isFinal,
    );
  }

  String get displayTimestamp {
    final date = DateTime.tryParse(timestamp)?.toLocal();
    if (date == null) return timestamp;
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    final second = date.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }
}
