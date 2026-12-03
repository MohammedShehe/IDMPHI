import 'dart:typed_data';

Future<bool> voiceFileExists(String path) async => false;
Future<String> voiceNotePath(String fileName) async {
  throw UnsupportedError('Hifadhi ya sauti ya kifaa hiki haipatikani.');
}

Future<Uint8List> readRecordedAudio(String path) async {
  throw UnsupportedError(
    'Kusoma faili za sauti hakupatikani kwenye kifaa hiki.',
  );
}

Future<String> saveVoiceFile(String fileName, Uint8List bytes) async {
  throw UnsupportedError('Hifadhi ya sauti ya kifaa hiki haipatikani.');
}

Future<void> deleteVoiceFile(String path) async {}

String createVoiceObjectUrl(Uint8List bytes) =>
    throw UnsupportedError('Blob URL hazipatikani kwenye kifaa hiki.');

void revokeVoiceObjectUrl(String url) {}
