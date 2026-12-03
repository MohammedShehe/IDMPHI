import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/language_provider.dart';
import '../providers/meeting_provider.dart';
import '../services/sign_library.dart';
import '../services/sign_playback_controller.dart';
import 'sign_player.dart';

/// Shows the live meeting captions as illustrated TSL signs.
///
/// New final captions from [MeetingProvider.liveCaptions] are translated and
/// queued; older captions that existed before the panel opened are skipped.
class MeetingSignPanel extends StatefulWidget {
  const MeetingSignPanel({super.key});

  @override
  State<MeetingSignPanel> createState() => _MeetingSignPanelState();
}

class _MeetingSignPanelState extends State<MeetingSignPanel> {
  final SignPlaybackController _playback = SignPlaybackController();
  final Set<String> _seenCaptionIds = <String>{};
  SignLibrary? _library;
  bool _primed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadLibrary());
  }

  Future<void> _loadLibrary() async {
    try {
      final library = await SignLibrary.load();
      if (!mounted) return;
      setState(() => _library = library);
    } catch (error) {
      debugPrint('Meeting sign panel could not load signs: $error');
    }
  }

  void _syncCaptions(MeetingProvider meeting) {
    final library = _library;
    if (!mounted || library == null) return;
    for (final caption in meeting.liveCaptions) {
      final isNew = _seenCaptionIds.add(caption.id);
      if (!isNew || !_primed || caption.isNonVerbal) continue;
      _playback.enqueue(library.translate(caption.text).steps);
    }
    _primed = true;
  }

  @override
  void dispose() {
    _playback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final meeting = context.watch<MeetingProvider?>();
    final swahili = context.watch<LanguageProvider?>()?.isSwahili ?? true;
    final captioning = meeting?.isCaptioning ?? false;
    if (meeting != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _syncCaptions(meeting),
      );
    }
    return SignPlayer(
      controller: _playback,
      compact: true,
      swahili: swahili,
      idleTitle: captioning
          ? (swahili ? 'Inasikiliza…' : 'Listening…')
          : (swahili ? 'Maikrofoni imezimwa' : 'Microphone is off'),
      idleHint: captioning
          ? (swahili
                ? 'Alama zitaonekana mtu anapoongea.'
                : 'Signs appear as people speak.')
          : (swahili
                ? 'Washa ili kutafsiri hotuba kuwa alama.'
                : 'Turn on to translate speech into signs.'),
      idleAction: captioning || meeting == null
          ? null
          : FilledButton.icon(
              key: const ValueKey('meeting-sign-start-listening'),
              onPressed: () => unawaited(
                meeting.startLocalCaptions(
                  localeId: swahili ? 'sw_TZ' : 'en_US',
                  languageCode: swahili ? 'sw' : 'en',
                ),
              ),
              icon: const Icon(Icons.mic, size: 16),
              label: Text(swahili ? 'Anza kusikiliza' : 'Start listening'),
            ),
    );
  }
}
