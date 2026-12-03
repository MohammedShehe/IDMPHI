import 'dart:async';
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'tsl_dictionary_service.dart';

class TslSignRecognitionService {
  final TslDictionaryService dictionary;
  final Future<void> Function(TslEntry entry) onRecognized;
  final void Function(bool isSpeaking)? onSpeakingChanged;
  final FlutterTts _tts = FlutterTts();
  final TslLandmarkMatcher _matcher = const TslLandmarkMatcher();
  final Duration holdDuration;

  List<double>? _candidateStates;
  Offset? _previousWrist;
  DateTime? _candidateSince;
  String? _lastSpokenWord;
  bool _isDisposed = false;
  bool _isTextToSpeechAvailable = false;
  String? _textToSpeechError;

  TslSignRecognitionService({
    required this.dictionary,
    required this.onRecognized,
    this.onSpeakingChanged,
    this.holdDuration = const Duration(milliseconds: 800),
  });

  bool get isTextToSpeechAvailable => _isTextToSpeechAvailable;
  String? get textToSpeechError => _textToSpeechError;

  Future<bool> initialize() async {
    try {
      await _tts.setSpeechRate(0.48);
      await _tts.setVolume(1);
      await _tts.awaitSpeakCompletion(true);
      _isTextToSpeechAvailable = true;
      return true;
    } catch (error) {
      _textToSpeechError = error.toString();
      return false;
    }
  }

  Future<void> addHandLandmarks(List<Offset> landmarks) async {
    if (_isDisposed) return;
    if (landmarks.length != 21 ||
        landmarks.any((point) => !point.dx.isFinite || !point.dy.isFinite)) {
      _resetCandidate();
      return;
    }

    final states = _fingerExtensions(landmarks);
    final wrist = landmarks.first;
    final matched = _matcher.match(
      dictionary: dictionary,
      fingerExtensions: states,
      wrist: wrist,
    );
    if (matched == null) {
      _resetCandidate();
      return;
    }

    final priorWrist = _previousWrist;
    _previousWrist = wrist;
    final moved =
        priorWrist != null && _matcher.wristDistance(priorWrist, wrist) > 0.06;
    if (moved ||
        _candidateStates == null ||
        _stateDistance(_candidateStates!, states) > 0.12) {
      _candidateStates = states;
      _candidateSince = DateTime.now();
      return;
    }

    final heldFor = DateTime.now().difference(_candidateSince!);
    if (heldFor < holdDuration || matched.word == _lastSpokenWord) return;

    _lastSpokenWord = matched.word;
    await onRecognized(matched);
    await speak(matched.word);
  }

  Future<void> speak(String text) async {
    if (_isDisposed) return;
    if (!_isTextToSpeechAvailable) {
      throw UnsupportedError(
        _textToSpeechError ?? 'Text-to-speech is unavailable on this device.',
      );
    }
    onSpeakingChanged?.call(true);
    try {
      var language = 'sw-TZ';
      try {
        final swahiliAvailable = await _tts.isLanguageAvailable(language);
        if (swahiliAvailable != true && swahiliAvailable != 1) {
          language = 'en-US';
        }
      } catch (_) {
        language = 'en-US';
      }
      try {
        await _tts.setLanguage(language);
      } catch (error) {
        if (language == 'en-US') rethrow;
        await _tts.setLanguage('en-US');
      }
      await _tts.speak(text);
    } finally {
      onSpeakingChanged?.call(false);
    }
  }

  List<double> _fingerExtensions(List<Offset> landmarks) {
    final wrist = landmarks[0];
    final fingers = <List<int>>[
      [5, 6, 8],
      [9, 10, 12],
      [13, 14, 16],
      [17, 18, 20],
    ];
    final states = <double>[];
    for (final finger in fingers) {
      final pipDistance = _distance(wrist, landmarks[finger[1]]);
      final tipDistance = _distance(wrist, landmarks[finger[2]]);
      states.add(
        ((tipDistance / math.max(pipDistance, 0.0001) - 1.05) / 0.35).clamp(
          0.0,
          1.0,
        ),
      );
    }

    final thumbBase = landmarks[2];
    final thumbTip = landmarks[4];
    final thumbReference = landmarks[5];
    final thumbLength = _distance(thumbBase, thumbTip);
    final referenceLength = _distance(thumbBase, thumbReference);
    states.insert(
      0,
      ((thumbLength / math.max(referenceLength, 0.0001) - 0.7) / 0.8).clamp(
        0.0,
        1.0,
      ),
    );
    return states;
  }

  double _stateDistance(List<double> left, List<double> right) =>
      List.generate(
        5,
        (index) => (left[index] - right[index]).abs(),
      ).reduce((a, b) => a + b) /
      5;

  double _distance(Offset a, Offset b) =>
      math.sqrt(math.pow(a.dx - b.dx, 2) + math.pow(a.dy - b.dy, 2));

  void _resetCandidate() {
    _candidateStates = null;
    _candidateSince = null;
    _previousWrist = null;
    _lastSpokenWord = null;
  }

  Future<void> dispose() async {
    _isDisposed = true;
    try {
      await _tts.stop();
    } catch (error) {
      _textToSpeechError = error.toString();
    }
  }
}
