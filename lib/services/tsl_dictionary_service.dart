import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:flutter/services.dart' show rootBundle;

enum TslMovement {
  staticPose,
  wave,
  circular,
  tap,
  forward,
  upDown,
  sideToSide,
  arc,
}

enum TslExpression { neutral, smile, question, sad, angry, pain }

class TslHandConfig {
  final String dominantHand;
  final bool twoHanded;
  final String handshape;
  final List<double> fingerStates;

  const TslHandConfig({
    required this.dominantHand,
    required this.twoHanded,
    required this.handshape,
    required this.fingerStates,
  });
}

class TslMotion {
  final Offset start;
  final Offset end;
  final double depth;
  final TslMovement movement;
  final int repetitions;
  final TslExpression expression;

  const TslMotion({
    required this.start,
    required this.end,
    required this.depth,
    required this.movement,
    required this.repetitions,
    required this.expression,
  });
}

class TslEntry {
  final String word;
  final List<String> synonyms;
  final String category;
  final TslHandConfig hand;
  final TslMotion motion;

  const TslEntry({
    required this.word,
    required this.synonyms,
    required this.category,
    required this.hand,
    required this.motion,
  });

  factory TslEntry.fromJson(Map<String, dynamic> json) {
    final hand = json['hand_config'] as Map<String, dynamic>;
    final motion = json['motion'] as Map<String, dynamic>;
    final start = (motion['start_pos'] as List<dynamic>)
        .map((value) => (value as num).toDouble())
        .toList();
    final end = (motion['end_pos'] as List<dynamic>)
        .map((value) => (value as num).toDouble())
        .toList();

    return TslEntry(
      word: json['word'] as String,
      synonyms: (json['synonyms'] as List<dynamic>).cast<String>(),
      category: json['category'] as String,
      hand: TslHandConfig(
        dominantHand: hand['dominant_hand'] as String,
        twoHanded: hand['two_handed'] as bool,
        handshape: hand['handshape'] as String,
        fingerStates: (hand['finger_states'] as List<dynamic>)
            .map((value) => (value as num).toDouble())
            .toList(growable: false),
      ),
      motion: TslMotion(
        start: Offset(start[0], start[1]),
        end: Offset(end[0], end[1]),
        depth: (end[2] - start[2]).abs(),
        movement: TslMovement.values.firstWhere(
          (value) =>
              value.name == _movementName(motion['movement_type'] as String),
          orElse: () => TslMovement.staticPose,
        ),
        repetitions: motion['repetitions'] as int,
        expression: TslExpression.values.firstWhere(
          (value) => value.name == motion['facial_expression'],
          orElse: () => TslExpression.neutral,
        ),
      ),
    );
  }

  static String _movementName(String value) => switch (value) {
    'static' => 'staticPose',
    'up_down' => 'upDown',
    'side_to_side' => 'sideToSide',
    'wave' => 'wave',
    'circular' => 'circular',
    'tap' => 'tap',
    'forward' => 'forward',
    'arc' => 'arc',
    _ => 'staticPose',
  };
}

class TslDictionaryService {
  final List<TslEntry> entries;
  late final Map<String, TslEntry> _index = _createIndex();

  TslDictionaryService(this.entries);

  static Future<TslDictionaryService> load() async {
    final source = await rootBundle.loadString('assets/tsl_dictionary.json');
    final decoded = jsonDecode(source) as Map<String, dynamic>;
    final entries = (decoded['entries'] as List<dynamic>)
        .map((item) => TslEntry.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
    return TslDictionaryService(entries);
  }

  TslEntry? lookup(String word) => _index[word.trim().toLowerCase()];

  TslEntry? resolve(String token) {
    final normalized = TslNlpNormalizer.normalize(token);
    final directMatch = lookup(normalized);
    if (directMatch != null) return directMatch;

    for (final prefix in TslNlpNormalizer.prefixes) {
      if (!normalized.startsWith(prefix) ||
          normalized.length <= prefix.length + 2) {
        continue;
      }
      final stem = normalized.substring(prefix.length);
      final match = lookup(stem);
      if (match != null) return match;
    }
    return null;
  }

  TslEntry? matchFingerExtensions(List<double> observed) {
    if (observed.length != 5) return null;
    final candidates = <({TslEntry entry, double distance})>[];
    for (final entry in entries) {
      final distance = List.generate(
        5,
        (index) => (observed[index] - entry.hand.fingerStates[index]).abs(),
      ).reduce((left, right) => left + right);
      candidates.add((entry: entry, distance: distance));
    }
    candidates.sort((left, right) => left.distance.compareTo(right.distance));
    if (candidates.isEmpty || candidates.first.distance / 5 > 0.18) {
      return null;
    }

    // Finger extension alone cannot distinguish entries with the same pose.
    if (candidates.length > 1 &&
        candidates[1].distance - candidates.first.distance < 0.2) {
      return null;
    }
    return candidates.first.entry;
  }

  Map<String, TslEntry> _createIndex() {
    final index = <String, TslEntry>{};
    for (final entry in entries) {
      index.putIfAbsent(entry.word.toLowerCase(), () => entry);
      for (final synonym in entry.synonyms) {
        index.putIfAbsent(synonym.toLowerCase(), () => entry);
      }
    }
    return index;
  }
}

class TslNlpNormalizer {
  static const prefixes = [
    'ninaku',
    'tunaku',
    'wanaku',
    'mnaniku',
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
    'wali',
    'ni',
    'u',
    'a',
  ];

  static const _irregular = {
    'nisaidie': 'saidia',
    'nisaidieni': 'saidia',
    'saidianeni': 'saidia',
    'ninakula': 'kula',
    'anakula': 'kula',
    'unakula': 'kula',
    'nililala': 'lala',
  };

  static String normalize(String token) {
    final cleaned = token.toLowerCase().replaceAll(
      RegExp(r'^[^a-z0-9]+|[^a-z0-9]+$'),
      '',
    );
    return _irregular[cleaned] ?? cleaned;
  }

  static List<String> tokenize(String text) =>
      text.split(RegExp(r'\s+')).where((token) => token.isNotEmpty).toList();
}

class TslLandmarkMatcher {
  const TslLandmarkMatcher();

  TslEntry? match({
    required TslDictionaryService dictionary,
    required List<double> fingerExtensions,
    required Offset wrist,
  }) {
    if (fingerExtensions.length != 5 ||
        fingerExtensions.any(
          (value) => !value.isFinite || value < 0 || value > 1,
        ) ||
        !wrist.dx.isFinite ||
        !wrist.dy.isFinite) {
      return null;
    }
    return dictionary.matchFingerExtensions(fingerExtensions);
  }

  double wristDistance(Offset previous, Offset current) => math.sqrt(
    math.pow(current.dx - previous.dx, 2) +
        math.pow(current.dy - previous.dy, 2),
  );
}
