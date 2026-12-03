import 'dart:convert';
import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';

import '../models/caption_message.dart';

class TranscriptExportService {
  static String formatTranscript(
    List<CaptionMessage> captions, {
    required String title,
  }) {
    final buffer = StringBuffer('$title\n\n');
    for (final caption in captions.where((item) => item.isFinal)) {
      buffer.writeln(
        '[${caption.displayTimestamp}] ${caption.senderName}: ${caption.text}',
      );
      final translated = caption.translatedText;
      if (translated != null && translated.isNotEmpty) {
        buffer.writeln('  Translation: $translated');
      }
    }
    return buffer.toString();
  }

  static Future<String> saveText({
    required String fileName,
    required String contents,
  }) {
    return FileSaver.instance.saveFile(
      name: fileName,
      bytes: Uint8List.fromList(utf8.encode(contents)),
      fileExtension: 'txt',
      mimeType: MimeType.text,
    );
  }
}
