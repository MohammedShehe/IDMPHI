import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:idmphi_app/services/sign_library.dart';
import 'package:idmphi_app/services/sign_playback_controller.dart';

SignLibrary loadLibrary() {
  final json = jsonDecode(
    File('assets/signs/signs.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  return SignLibrary(
    (json['signs'] as List<dynamic>)
        .map((e) => SignAsset.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

void main() {
  final library = loadLibrary();

  test('every manifest entry has an image file', () {
    for (final asset in library.assets) {
      expect(File(asset.assetPath).existsSync(), isTrue, reason: asset.id);
    }
  });

  test('known Swahili and English words map to signs', () {
    final result = library.translate('Habari, asante. Thank you');
    expect(result.signedCount, greaterThanOrEqualTo(2));
    expect(result.steps.first.asset.swahili.toLowerCase(), 'habari');
  });

  test('unknown names are fingerspelled and link words skipped', () {
    final result = library.translate('jina ni Zxqv');
    expect(result.spelledCount, 1);
    final letters = result.steps.where((s) => s.isFingerspelling).toList();
    expect(letters.map((s) => s.caption).join(), 'ZXQV');
  });

  test('digits use number signs', () {
    final result = library.translate('5');
    expect(result.steps, isNotEmpty);
    expect(result.steps.first.type, SignStepType.number);
  });

  test('playback controller queues, pauses and clears', () {
    final controller = SignPlaybackController();
    addTearDown(controller.dispose);
    controller.enqueue(library.translate('habari').steps);
    expect(controller.isPlaying, isTrue);
    controller.pause();
    expect(controller.isPlaying, isFalse);
    controller.clear();
    expect(controller.isEmpty, isTrue);
  });
}
