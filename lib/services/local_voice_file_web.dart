import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<bool> voiceFileExists(String path) async => false;

Future<String> voiceNotePath(String fileName) async {
  throw UnsupportedError(
    'Hifadhi ya sauti ya simu haipatikani kwenye browser.',
  );
}

Future<String> saveVoiceFile(String fileName, Uint8List bytes) async {
  throw UnsupportedError(
    'Hifadhi ya sauti ya simu haipatikani kwenye browser.',
  );
}

Future<void> deleteVoiceFile(String path) async {}

String createVoiceObjectUrl(Uint8List bytes) {
  final blob = web.Blob(
    <JSUint8Array>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'audio/webm'),
  );
  return web.URL.createObjectURL(blob);
}

void revokeVoiceObjectUrl(String url) {
  web.URL.revokeObjectURL(url);
}

Future<Uint8List> readRecordedAudio(String path) async {
  final response = await web.window.fetch(path.toJS).toDart;
  if (!response.ok) {
    throw StateError('Browser haikuweza kusoma sauti iliyorekodiwa.');
  }
  final buffer = await response.arrayBuffer().toDart;
  return buffer.toDart.asUint8List();
}
