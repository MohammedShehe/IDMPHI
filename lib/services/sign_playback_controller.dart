import 'dart:async';

import 'package:flutter/foundation.dart';

import 'sign_library.dart';

/// Plays a queue of [SignStep]s one after another.
///
/// New steps can be added at any time (for example while somebody is still
/// talking). Playback starts automatically when idle, can be paused, skipped,
/// replayed and slowed down.
class SignPlaybackController extends ChangeNotifier {
  static const speeds = <double>[0.5, 0.75, 1.0, 1.5, 2.0];

  final List<SignStep> _steps = [];
  Timer? _timer;
  int _index = -1;
  bool _playing = false;
  bool _finished = false;
  bool _disposed = false;
  double _speed = 1.0;

  List<SignStep> get steps => List.unmodifiable(_steps);
  int get length => _steps.length;
  int get currentIndex => _index;
  bool get isEmpty => _steps.isEmpty;
  bool get isPlaying => _playing;
  bool get isFinished => _finished;
  double get speed => _speed;

  SignStep? get current =>
      _index >= 0 && _index < _steps.length ? _steps[_index] : null;

  bool get hasPrevious => _index > 0;
  bool get hasNext => _index + 1 < _steps.length;

  /// Duration the current picture stays visible at the chosen speed.
  Duration get currentDuration {
    final step = current;
    if (step == null) return Duration.zero;
    return Duration(
      milliseconds: (step.duration.inMilliseconds / _speed).round(),
    );
  }

  /// Adds steps to the end of the queue and starts playing if nothing is
  /// currently being shown.
  void enqueue(Iterable<SignStep> steps) {
    final added = steps.toList(growable: false);
    if (added.isEmpty || _disposed) return;
    final wasIdle = _index < 0 || _finished;
    final firstNew = _steps.length;
    _steps.addAll(added);
    if (wasIdle && !_userPaused) {
      _index = firstNew;
      _finished = false;
      _startPlaying();
    }
    notifyListeners();
  }

  bool _userPaused = false;

  void play() {
    if (_steps.isEmpty || _disposed) return;
    _userPaused = false;
    if (_finished) {
      _index = 0;
      _finished = false;
    } else if (_index < 0) {
      _index = 0;
    }
    _startPlaying();
    notifyListeners();
  }

  void pause() {
    _userPaused = true;
    _timer?.cancel();
    _playing = false;
    notifyListeners();
  }

  void togglePlay() => _playing ? pause() : play();

  void next() {
    if (_steps.isEmpty) return;
    if (_index + 1 < _steps.length) {
      _index++;
      _finished = false;
      _resumeOrHold();
    } else {
      _finishPlayback();
    }
    notifyListeners();
  }

  void previous() {
    if (_steps.isEmpty || _index <= 0) return;
    _index--;
    _finished = false;
    _resumeOrHold();
    notifyListeners();
  }

  void jumpTo(int index) {
    if (index < 0 || index >= _steps.length) return;
    _index = index;
    _finished = false;
    _resumeOrHold();
    notifyListeners();
  }

  void replay() {
    if (_steps.isEmpty) return;
    _userPaused = false;
    _index = 0;
    _finished = false;
    _startPlaying();
    notifyListeners();
  }

  void clear() {
    _timer?.cancel();
    _steps.clear();
    _index = -1;
    _playing = false;
    _finished = false;
    _userPaused = false;
    notifyListeners();
  }

  void setSpeed(double value) {
    if (value <= 0 || value == _speed) return;
    _speed = value;
    if (_playing) _startPlaying();
    notifyListeners();
  }

  void _resumeOrHold() {
    if (_playing) {
      _startPlaying();
    } else {
      _timer?.cancel();
    }
  }

  void _startPlaying() {
    _timer?.cancel();
    _playing = true;
    _timer = Timer(currentDuration, _advance);
  }

  void _advance() {
    if (_disposed) return;
    if (_index + 1 < _steps.length) {
      _index++;
      _timer = Timer(currentDuration, _advance);
      notifyListeners();
    } else {
      _finishPlayback();
      notifyListeners();
    }
  }

  void _finishPlayback() {
    _timer?.cancel();
    _playing = false;
    _finished = true;
    _userPaused = false;
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
