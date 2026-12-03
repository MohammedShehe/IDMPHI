import 'package:flutter_test/flutter_test.dart';
import 'package:idmphi_app/services/tsl_dictionary_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads alphabet, number, and starter vocabulary entries', () async {
    final dictionary = await TslDictionaryService.load();

    expect(dictionary.entries, hasLength(181));
    for (final letter in 'abcdefghijklmnopqrstuvwxyz'.split('')) {
      expect(dictionary.lookup(letter), isNotNull);
    }
    for (final number in [
      '0',
      '1',
      '2',
      '3',
      '4',
      '5',
      '6',
      '7',
      '8',
      '9',
      '10',
      '100',
      '1000',
      '1000000',
    ]) {
      expect(dictionary.lookup(number), isNotNull);
    }
  });

  test('resolves common Swahili inflections and synonyms', () async {
    final dictionary = await TslDictionaryService.load();

    expect(dictionary.resolve('ninakula')?.word, 'kula');
    expect(dictionary.resolve('nisaidie')?.word, 'saidia');
    expect(dictionary.resolve('hello')?.word, 'habari');
    expect(dictionary.resolve('unlistedname'), isNull);
  });

  test(
    'normalizes punctuation and casing before resolving TSL words',
    () async {
      final dictionary = await TslDictionaryService.load();

      expect(TslNlpNormalizer.normalize('  HABARI! '), 'habari');
      expect(TslNlpNormalizer.tokenize('Habari dunia'), ['Habari', 'dunia']);
      expect(dictionary.resolve('HABARI!')?.word, 'habari');
    },
  );

  test(
    'does not guess between entries with identical finger extensions',
    () async {
      final dictionary = await TslDictionaryService.load();

      expect(dictionary.matchFingerExtensions([1, 1, 1, 1, 1]), isNull);
      expect(dictionary.matchFingerExtensions([1, 1, 0, 0, 0]), isNull);
    },
  );
}
