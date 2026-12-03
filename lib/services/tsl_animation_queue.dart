import 'dart:async';
import 'dart:collection';

import 'tsl_dictionary_service.dart';

class TslAnimationQueue {
  final void Function(TslEntry? entry) onEntry;
  final Duration signDuration;
  final Queue<TslEntry> _entries = Queue<TslEntry>();
  bool _isDraining = false;
  bool _isDisposed = false;

  TslAnimationQueue({
    required this.onEntry,
    this.signDuration = const Duration(milliseconds: 1100),
  });

  int get length => _entries.length;

  void enqueue(TslEntry entry) {
    if (_isDisposed) return;
    _entries.add(entry);
    if (!_isDraining) unawaited(_drain());
  }

  Future<void> _drain() async {
    _isDraining = true;
    while (_entries.isNotEmpty && !_isDisposed) {
      final entry = _entries.removeFirst();
      onEntry(entry);
      await Future<void>.delayed(signDuration);
    }
    if (!_isDisposed) onEntry(null);
    _isDraining = false;
  }

  void dispose() {
    _isDisposed = true;
    _entries.clear();
  }
}
