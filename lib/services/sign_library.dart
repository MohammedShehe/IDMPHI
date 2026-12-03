import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// What kind of picture a [SignAsset] is.
enum SignAssetKind { word, letter, number }

/// One illustrated Tanzanian Sign Language (TSL) sign taken from the
/// reference books bundled in `assets/signs`.
class SignAsset {
  final String id;
  final String swahili;
  final List<String> english;
  final SignAssetKind kind;
  final String assetPath;
  final String source;
  final String? value;

  const SignAsset({
    required this.id,
    required this.swahili,
    required this.english,
    required this.kind,
    required this.assetPath,
    required this.source,
    this.value,
  });

  factory SignAsset.fromJson(Map<String, dynamic> json) {
    final kindName = json['kind'] as String? ?? 'word';
    return SignAsset(
      id: json['id'] as String,
      swahili: json['sw'] as String,
      english: ((json['en'] as List<dynamic>?) ?? const <dynamic>[])
          .map((value) => value.toString())
          .toList(growable: false),
      kind: SignAssetKind.values.firstWhere(
        (value) => value.name == kindName,
        orElse: () => SignAssetKind.word,
      ),
      assetPath: json['file'] as String,
      source: json['source'] as String? ?? '',
      value: json['value'] as String?,
    );
  }

  String get englishLabel => english.join(' / ');
}

/// How a [SignStep] should be presented.
enum SignStepType { sign, letter, number }

/// One picture in a translated sequence.
class SignStep {
  final SignStepType type;
  final SignAsset asset;

  /// Text shown as the caption (for example `Habari` or `A`).
  final String caption;

  /// The word or phrase the speaker actually said.
  final String sourceText;

  /// For fingerspelling: the position of this letter inside [spelling].
  final int letterIndex;

  /// For fingerspelling: the whole word being spelled.
  final String? spelling;

  const SignStep({
    required this.type,
    required this.asset,
    required this.caption,
    required this.sourceText,
    this.letterIndex = 0,
    this.spelling,
  });

  bool get isFingerspelling => type == SignStepType.letter;

  /// How long this picture stays on screen at normal speed.
  Duration get duration => switch (type) {
    SignStepType.sign => const Duration(milliseconds: 1900),
    SignStepType.number => const Duration(milliseconds: 1300),
    SignStepType.letter => const Duration(milliseconds: 850),
  };
}

/// How one spoken word was handled.
enum WordOutcome { signed, fingerspelled, skipped }

class WordResult {
  final String text;
  final WordOutcome outcome;

  const WordResult(this.text, this.outcome);
}

/// The result of translating a sentence.
class SignTranslation {
  final List<SignStep> steps;
  final List<WordResult> words;

  const SignTranslation({required this.steps, required this.words});

  static const empty = SignTranslation(steps: [], words: []);

  bool get isEmpty => steps.isEmpty;

  int get signedCount =>
      words.where((word) => word.outcome == WordOutcome.signed).length;

  int get spelledCount =>
      words.where((word) => word.outcome == WordOutcome.fingerspelled).length;
}

/// Looks up Swahili and English words in the bundled illustrated TSL library
/// and turns sentences into ordered [SignStep]s.
class SignLibrary {
  static const manifestPath = 'assets/signs/signs.json';
  static const _maxPhraseWords = 4;

  final List<SignAsset> assets;
  final String credit;
  final Map<String, SignAsset> _phraseIndex = {};
  final Map<String, SignAsset> _letters = {};
  final Map<String, SignAsset> _numbers = {};

  SignLibrary(this.assets, {this.credit = ''}) {
    _buildIndexes();
  }

  static Future<SignLibrary>? _shared;

  /// Loads the library once and shares it between screens.
  static Future<SignLibrary> load() {
    final existing = _shared;
    if (existing != null) return existing;
    final pending = _loadFromBundle();
    _shared = pending;
    // Do not cache a failed load forever; callers still receive the error.
    pending.then<void>(
      (_) {},
      onError: (Object _) {
        if (identical(_shared, pending)) _shared = null;
      },
    );
    return pending;
  }

  static Future<SignLibrary> _loadFromBundle() async {
    final source = await rootBundle.loadString(manifestPath);
    final decoded = jsonDecode(source) as Map<String, dynamic>;
    final assets = (decoded['signs'] as List<dynamic>)
        .map((item) => SignAsset.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
    return SignLibrary(assets, credit: decoded['credit'] as String? ?? '');
  }

  int get signCount =>
      assets.where((asset) => asset.kind != SignAssetKind.letter).length;

  /// Common alternative spellings and everyday English greetings that map to
  /// the vocabulary used in the books.
  static const Map<String, String> _aliases = {
    'i': 'mimi',
    'me': 'mimi',
    'you': 'wewe',
    'my': 'langu',
    'asante': 'ahsante',
    'asante sana': 'ahsante',
    'shukrani': 'shukuru',
    'thanks': 'ahsante',
    'hello': 'hujambo',
    'hi': 'hujambo',
    'jambo': 'hujambo',
    'habari yako': 'habari',
    'habari za asubuhi': 'habari ya asubuhi',
    'good morning': 'habari ya asubuhi',
    'karibuni': 'karibu',
    'nisamehe': 'samahani',
    'sorry': 'pole',
    'naomba': 'omba',
    'kitabu chako': 'kitabu',
    'mama yangu': 'mama',
    'baba yangu': 'baba',
  };

  /// Grammar and filler words that Tanzanian Sign Language does not sign
  /// separately.
  static const Set<String> _unsignedWords = {
    'ni',
    'nina',
    'una',
    'ana',
    'tuna',
    'wana',
    'kuna',
    'na',
    'ya',
    'wa',
    'la',
    'za',
    'kwa',
    'cha',
    'vya',
    'pa',
    'kwamba',
    'ili',
    'au',
    'lakini',
    'basi',
    'hii',
    'huu',
    'huo',
    'hiyo',
    'hizi',
    'a',
    'an',
    'the',
    'is',
    'are',
    'am',
    'was',
    'were',
    'be',
    'to',
    'of',
    'and',
    'in',
    'on',
    'at',
    'it',
    'that',
    'this',
    'um',
    'uh',
    'er',
  };

  static const List<String> _verbPrefixes = [
    'ninaku',
    'tunaku',
    'wanaku',
    'nitaku',
    'ninaki',
    'nina',
    'una',
    'ana',
    'tuna',
    'mna',
    'wana',
    'nili',
    'uli',
    'ali',
    'tuli',
    'mli',
    'wali',
    'nita',
    'uta',
    'ata',
    'tuta',
    'mta',
    'wata',
    'nime',
    'ume',
    'ame',
    'tume',
    'mme',
    'wame',
    'nai',
    'hu',
    'ha',
    'si',
    'ku',
    'ni',
    'a',
  ];

  static const Map<String, String> _irregular = {
    'nisaidie': 'saidia',
    'nisaidieni': 'saidia',
    'saidieni': 'saidia',
    'saidia': 'saidia',
    'nipe': 'nipe',
    'nipatie': 'nipe',
    'enda': 'kwenda',
    'nenda': 'kwenda',
    'twende': 'kwenda',
    'kwenda': 'kwenda',
    'njoni': 'njoo',
    'njoo': 'njoo',
  };

  void _buildIndexes() {
    void put(String key, SignAsset asset) {
      final normalized = normalize(key);
      if (normalized.isEmpty) return;
      _phraseIndex.putIfAbsent(normalized, () => asset);
    }

    for (final asset in assets) {
      switch (asset.kind) {
        case SignAssetKind.letter:
          _letters[normalize(asset.swahili)] = asset;
        case SignAssetKind.number:
          final value = asset.value;
          if (value != null) _numbers[value] = asset;
          put(asset.swahili, asset);
        case SignAssetKind.word:
          put(asset.swahili, asset);
      }
    }
    // English meanings are added last so Swahili spellings always win.
    for (final asset in assets) {
      if (asset.kind != SignAssetKind.word) continue;
      for (final meaning in asset.english) {
        put(meaning, asset);
        final lower = meaning.trim().toLowerCase();
        if (lower.startsWith('to ')) put(lower.substring(3), asset);
      }
    }
    // Aliases only apply when the target exists in this library.
    _aliases.forEach((alias, target) {
      final asset = _phraseIndex[normalize(target)];
      if (asset != null)
        _phraseIndex.putIfAbsent(normalize(alias), () => asset);
    });
  }

  /// Lower-cases and removes punctuation, accents and apostrophes.
  static String normalize(String input) {
    const accents = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ä': 'a',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'ë': 'e',
      'í': 'i',
      'ì': 'i',
      'î': 'i',
      'ï': 'i',
      'ó': 'o',
      'ò': 'o',
      'ô': 'o',
      'ö': 'o',
      'ú': 'u',
      'ù': 'u',
      'û': 'u',
      'ü': 'u',
      'ñ': 'n',
    };
    final buffer = StringBuffer();
    for (final rune in input.toLowerCase().runes) {
      final char = String.fromCharCode(rune);
      if (char == '\'' || char == '’' || char == '‘' || char == '`') continue;
      buffer.write(accents[char] ?? char);
    }
    return buffer.toString().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  }

  /// Splits text into words, keeping letters, digits and apostrophes.
  static List<String> tokenize(String text) => RegExp(
    r"[\p{L}\p{N}'’]+",
    unicode: true,
  ).allMatches(text).map((match) => match.group(0)!).toList(growable: false);

  /// Finds the sign for a single word, trying common Swahili verb forms.
  SignAsset? lookupWord(String word) {
    final normalized = normalize(word);
    if (normalized.isEmpty) return null;
    final direct = _phraseIndex[normalized];
    if (direct != null) return direct;

    final irregular = _irregular[normalized];
    if (irregular != null) {
      final match = _phraseIndex[irregular];
      if (match != null) return match;
    }

    for (final prefix in _verbPrefixes) {
      if (!normalized.startsWith(prefix) ||
          normalized.length < prefix.length + 3) {
        continue;
      }
      final stem = normalized.substring(prefix.length);
      for (final candidate in _stemVariants(stem)) {
        final match = _phraseIndex[candidate];
        if (match != null) return match;
      }
    }
    for (final candidate in _stemVariants(normalized)) {
      final match = _phraseIndex[candidate];
      if (match != null) return match;
    }
    return null;
  }

  Iterable<String> _stemVariants(String stem) sync* {
    yield stem;
    if (stem.endsWith('ni') && stem.length > 4) {
      yield stem.substring(0, stem.length - 2);
    }
    if (stem.endsWith('e') && stem.length > 3) {
      yield '${stem.substring(0, stem.length - 1)}a';
    }
    if (stem.endsWith('ie') && stem.length > 4) {
      yield '${stem.substring(0, stem.length - 2)}ia';
    }
  }

  /// Translates a sentence into a list of illustrated steps.
  ///
  /// Known words and phrases become signs, numbers use number signs, and
  /// unknown words (such as names) are fingerspelled letter by letter.
  SignTranslation translate(String text) {
    final tokens = tokenize(text);
    final normalizedTokens = tokens.map(normalize).toList(growable: false);
    final steps = <SignStep>[];
    final words = <WordResult>[];

    var index = 0;
    while (index < tokens.length) {
      if (normalizedTokens[index].isEmpty) {
        index++;
        continue;
      }

      // 1. Longest known phrase (e.g. "habari ya asubuhi", "thank you").
      var matchedLength = 0;
      SignAsset? phrase;
      final longest = (tokens.length - index) < _maxPhraseWords
          ? tokens.length - index
          : _maxPhraseWords;
      for (var length = longest; length >= 2; length--) {
        final key = normalizedTokens.sublist(index, index + length).join(' ');
        final asset = _phraseIndex[key];
        if (asset != null) {
          phrase = asset;
          matchedLength = length;
          break;
        }
      }
      if (phrase != null) {
        final spoken = tokens.sublist(index, index + matchedLength).join(' ');
        steps.add(
          SignStep(
            type: SignStepType.sign,
            asset: phrase,
            caption: phrase.swahili,
            sourceText: spoken,
          ),
        );
        words.add(WordResult(spoken, WordOutcome.signed));
        index += matchedLength;
        continue;
      }

      final token = tokens[index];
      final normalized = normalizedTokens[index];
      index++;

      // 2. Numbers.
      if (RegExp(r'^\d+$').hasMatch(normalized)) {
        final numberSteps = _numberSteps(normalized, token);
        if (numberSteps.isNotEmpty) {
          steps.addAll(numberSteps);
          words.add(WordResult(token, WordOutcome.signed));
          continue;
        }
      }

      // 3. A single word, including Swahili verb forms.
      final asset = lookupWord(normalized);
      if (asset != null) {
        steps.add(
          SignStep(
            type: asset.kind == SignAssetKind.number
                ? SignStepType.number
                : SignStepType.sign,
            asset: asset,
            caption: asset.swahili,
            sourceText: token,
          ),
        );
        words.add(WordResult(token, WordOutcome.signed));
        continue;
      }

      // 4. Words that are not signed on their own.
      if (_unsignedWords.contains(normalized)) {
        words.add(WordResult(token, WordOutcome.skipped));
        continue;
      }

      // 5. Anything else is fingerspelled.
      final spelled = _fingerspell(normalized, token);
      if (spelled.isNotEmpty) {
        steps.addAll(spelled);
        words.add(WordResult(token, WordOutcome.fingerspelled));
      } else {
        words.add(WordResult(token, WordOutcome.skipped));
      }
    }
    return SignTranslation(steps: steps, words: words);
  }

  List<SignStep> _numberSteps(String digits, String source) {
    final whole = _numbers[digits];
    if (whole != null && digits.length <= 2) {
      return [
        SignStep(
          type: SignStepType.number,
          asset: whole,
          caption: whole.swahili,
          sourceText: source,
        ),
      ];
    }
    final steps = <SignStep>[];
    for (final digit in digits.split('')) {
      final asset = _numbers[digit];
      if (asset == null) continue;
      steps.add(
        SignStep(
          type: SignStepType.number,
          asset: asset,
          caption: digit,
          sourceText: source,
        ),
      );
    }
    return steps;
  }

  List<SignStep> _fingerspell(String normalized, String source) {
    final letters = normalized.replaceAll(' ', '').split('');
    final available = letters.where(_letters.containsKey).toList();
    if (available.isEmpty || available.length > 24) return const [];
    final spelling = available.join().toUpperCase();
    return [
      for (var i = 0; i < available.length; i++)
        SignStep(
          type: SignStepType.letter,
          asset: _letters[available[i]]!,
          caption: available[i].toUpperCase(),
          sourceText: source,
          letterIndex: i,
          spelling: spelling,
        ),
    ];
  }

  /// A short list of useful words to offer as one-tap examples.
  List<SignAsset> suggestions(List<String> words) {
    final result = <SignAsset>[];
    for (final word in words) {
      final asset = _phraseIndex[normalize(word)];
      if (asset != null && !result.contains(asset)) result.add(asset);
    }
    return result;
  }
}
