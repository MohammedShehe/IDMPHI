import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'secure_data_service.dart';

Future<bool> voiceFileExists(String path) => File(path).exists();

Future<Uint8List> readRecordedAudio(String path) async {
  final encrypted = await File(path).readAsBytes();
  final secureData = SecureDataService();
  try {
    await secureData.initialize();
    return secureData.decryptBytes(encrypted);
  } on FormatException {
    return encrypted;
  }
}

Future<String> voiceNotePath(String fileName) async {
  final documents = await getApplicationDocumentsDirectory();
  final directory = Directory(p.join(documents.path, 'voice_notes'));
  await directory.create(recursive: true);
  return p.join(directory.path, fileName);
}

Future<String> saveVoiceFile(String fileName, Uint8List bytes) async {
  final path = await voiceNotePath(fileName);
  final file = File(path);
  final secureData = SecureDataService();
  await secureData.initialize();
  await file.writeAsBytes(secureData.encryptBytes(bytes), flush: true);
  return file.path;
}

Future<void> deleteVoiceFile(String path) async {
  final file = File(path);
  if (await file.exists()) await file.delete();
}

String createVoiceObjectUrl(Uint8List bytes) =>
    throw UnsupportedError('Blob URL zinapatikana kwenye browser pekee.');

void revokeVoiceObjectUrl(String url) {}
