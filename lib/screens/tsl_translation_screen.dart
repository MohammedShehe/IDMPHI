import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../providers/language_provider.dart';
import '../services/sign_library.dart';
import '../services/sign_playback_controller.dart';
import '../services/tsl_dictionary_service.dart';
import '../services/tsl_sign_recognition_service.dart';
import '../theme/app_theme.dart';
import '../widgets/sign_player.dart';
import '../services/hand_landmarker_adapter_stub.dart'
    if (dart.library.io) '../services/hand_landmarker_adapter_io.dart'
    if (dart.library.js_interop) '../services/hand_landmarker_adapter_stub.dart'
    as hand_tracking;

/// Live Swahili/English speech to Tanzanian Sign Language translator.
///
/// Speech (or typed text) is turned into a sequence of illustrated TSL signs.
/// Names and unknown words are fingerspelled. An optional beta mode on Android
/// recognises static hand shapes with the camera and speaks them aloud.
class TslTranslationScreen extends StatefulWidget {
  final Future<SignLibrary> Function() libraryLoader;

  /// When false the microphone is never started automatically (used by tests).
  final bool autoListen;

  const TslTranslationScreen({
    super.key,
    this.libraryLoader = SignLibrary.load,
    this.autoListen = true,
  });

  @override
  State<TslTranslationScreen> createState() => _TslTranslationScreenState();
}

class _TslTranslationScreenState extends State<TslTranslationScreen> {
  static const _suggestedWords = [
    'Habari',
    'Ahsante',
    'Tafadhali',
    'Pole',
    'Samahani',
    'Karibu',
    'Saidia',
    'Mama',
    'Maji',
    'Shule',
  ];

  final SignPlaybackController _playback = SignPlaybackController();
  final TextEditingController _textController = TextEditingController();
  final SpeechToText _speech = SpeechToText();
  final List<WordResult> _history = [];

  SignLibrary? _library;
  String? _libraryError;
  String? _resultMessage;

  // Speech to sign.
  Timer? _commitTimer;
  Timer? _restartTimer;
  bool _speechReady = false;
  bool _isListening = false;
  bool _wantsToListen = false;
  bool _suppressRestart = false;
  String _speechLanguage = 'sw';
  String? _speechLocaleId;
  String? _speechNotice;
  String? _speechError;
  String _liveText = '';
  List<String> _utteranceTokens = const [];
  int _committedTokens = 0;

  // Sign to voice (beta, Android only).
  bool _signToVoice = false;
  bool _signToVoiceStarting = false;
  CameraController? _cameraController;
  hand_tracking.HandLandmarkerAdapter? _handLandmarker;
  StreamSubscription<List<List<Offset>>>? _landmarkSubscription;
  TslSignRecognitionService? _signRecognition;
  TslDictionaryService? _recognitionDictionary;
  DateTime _lastFrameSubmittedAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _isDetecting = false;
  bool _isSpeaking = false;
  int _detectedHandCount = 0;
  String _recognizedSentence = '';
  String? _signToVoiceError;

  bool get _isSwahili => context.read<LanguageProvider?>()?.isSwahili ?? true;

  String _t(String sw, String en) => _isSwahili ? sw : en;

  bool get _supportsHandTracking =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    try {
      final library = await widget.libraryLoader();
      if (!mounted) return;
      setState(() => _library = library);
    } catch (error) {
      debugPrint('Could not load the sign library: $error');
      if (!mounted) return;
      setState(() => _libraryError = error.toString());
      return;
    }
    if (widget.autoListen) await _initializeSpeech();
  }

  // ------------------------------------------------------- speech to sign

  Future<void> _initializeSpeech() async {
    try {
      final available = await _speech.initialize(
        onStatus: _onSpeechStatus,
        onError: _onSpeechError,
      );
      if (!mounted) return;
      if (!available) {
        setState(() {
          _speechReady = false;
          _speechError = _t(
            'Utambuzi wa sauti haupatikani kwenye kifaa hiki. Andika sentensi kwenye kisanduku.',
            'Speech recognition is not available on this device. Type a sentence in the box instead.',
          );
        });
        return;
      }
      await _chooseSpeechLocale(_speechLanguage);
      if (!mounted) return;
      setState(() => _speechReady = true);
      await _startListening();
    } catch (error) {
      debugPrint('Speech initialisation failed: $error');
      if (!mounted) return;
      setState(() {
        _speechReady = false;
        _speechError = _t(
          'Maikrofoni haikuweza kuanza. Hakiki ruhusa ya maikrofoni au andika sentensi.',
          'The microphone could not start. Check the microphone permission or type a sentence.',
        );
      });
    }
  }

  Future<void> _chooseSpeechLocale(String language) async {
    String? chosen;
    String? notice;
    try {
      final locales = await _speech.locales();
      if (!mounted) return;
      String? find(String code) {
        for (final locale in locales) {
          final id = locale.localeId.replaceAll('-', '_').toLowerCase();
          if (id == code || id.startsWith('${code}_')) return locale.localeId;
        }
        return null;
      }

      if (language == 'sw') {
        chosen = find('sw_tz') ?? find('sw');
        if (chosen == null) {
          chosen = find('en_us') ?? find('en');
          notice = _t(
            'Kiswahili hakipatikani kwenye utambuzi wa sauti wa kifaa hiki; inatumia Kiingereza.',
            'Swahili is not installed for speech recognition on this device; using English.',
          );
        }
      } else {
        chosen = find('en_us') ?? find('en');
      }
    } catch (error) {
      debugPrint('Could not list speech locales: $error');
    }
    _speechLocaleId = chosen;
    if (mounted) setState(() => _speechNotice = notice);
  }

  Future<void> _startListening() async {
    if (!_speechReady ||
        _isListening ||
        _suppressRestart ||
        !mounted ||
        _speech.isListening) {
      return;
    }
    _wantsToListen = true;
    _restartTimer?.cancel();
    try {
      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId:
              _speechLocaleId ?? (_speechLanguage == 'sw' ? 'sw_TZ' : 'en_US'),
          listenFor: const Duration(minutes: 2),
          pauseFor: const Duration(seconds: 3),
          cancelOnError: true,
          partialResults: true,
          listenMode: ListenMode.dictation,
        ),
        onResult: _onSpeechResult,
      );
      if (mounted) {
        setState(() {
          _isListening = true;
          _speechError = null;
        });
      }
    } catch (error) {
      debugPrint('Could not start listening: $error');
      if (!mounted) return;
      setState(() {
        _isListening = false;
        _speechError = _t(
          'Haikuweza kuanza kusikiliza. Jaribu tena.',
          'Could not start listening. Please try again.',
        );
      });
    }
  }

  Future<void> _stopListening() async {
    _wantsToListen = false;
    _restartTimer?.cancel();
    _commitTimer?.cancel();
    _commitRemainingWords();
    try {
      await _speech.stop();
    } catch (error) {
      debugPrint('Could not stop listening: $error');
    }
    if (mounted) setState(() => _isListening = false);
  }

  void _onSpeechStatus(String status) {
    if (!mounted) return;
    final listening = status == SpeechToText.listeningStatus;
    setState(() => _isListening = listening);
    if (!listening) {
      _commitRemainingWords();
      if (_wantsToListen && !_suppressRestart) {
        _restartTimer?.cancel();
        _restartTimer = Timer(
          const Duration(milliseconds: 500),
          () => unawaited(_startListening()),
        );
      }
    }
  }

  void _onSpeechError(SpeechRecognitionError error) {
    if (!mounted) return;
    // "no match" and "timeout" are normal when nobody is talking.
    final quiet =
        error.errorMsg == 'error_no_match' ||
        error.errorMsg == 'error_speech_timeout' ||
        error.errorMsg == 'no_match';
    setState(() {
      _isListening = false;
      if (!quiet) {
        _speechError = _t(
          'Hitilafu ya utambuzi wa sauti: ${error.errorMsg}',
          'Speech recognition error: ${error.errorMsg}',
        );
      }
    });
    if (_wantsToListen && !_suppressRestart) {
      _restartTimer?.cancel();
      _restartTimer = Timer(
        Duration(milliseconds: quiet ? 500 : 2000),
        () => unawaited(_startListening()),
      );
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (!mounted) return;
    final text = result.recognizedWords.trim();
    setState(() => _liveText = text);
    _utteranceTokens = SignLibrary.tokenize(text);
    _commitTimer?.cancel();
    if (result.finalResult) {
      _commitRemainingWords();
      _utteranceTokens = const [];
      _committedTokens = 0;
      return;
    }
    // While somebody is still talking, translate everything except the last
    // two words so that phrases such as "habari ya asubuhi" stay together.
    final stable = _utteranceTokens.length - 2;
    if (stable > _committedTokens) _commitUpTo(stable);
    _commitTimer = Timer(
      const Duration(milliseconds: 1400),
      _commitRemainingWords,
    );
  }

  void _commitRemainingWords() => _commitUpTo(_utteranceTokens.length);

  void _commitUpTo(int end) {
    final library = _library;
    if (library == null || end <= _committedTokens) return;
    final chunk = _utteranceTokens.sublist(_committedTokens, end).join(' ');
    _committedTokens = end;
    _addTranslation(library.translate(chunk));
  }

  Future<void> _setSpeechLanguage(String language) async {
    if (language == _speechLanguage) return;
    final wasListening = _wantsToListen;
    if (_isListening) await _stopListening();
    setState(() => _speechLanguage = language);
    await _chooseSpeechLocale(language);
    if (wasListening && mounted) await _startListening();
  }

  // ------------------------------------------------------------- typing

  void _submitText([String? override]) {
    final library = _library;
    final text = (override ?? _textController.text).trim();
    if (library == null || text.isEmpty) return;
    final translation = library.translate(text);
    _addTranslation(translation);
    final parts = <String>[];
    if (translation.signedCount > 0) {
      parts.add(
        _t(
          'Alama: ${translation.signedCount}',
          'Signs: ${translation.signedCount}',
        ),
      );
    }
    if (translation.spelledCount > 0) {
      parts.add(
        _t(
          'Zilizotamkwa kwa herufi: ${translation.spelledCount}',
          'Fingerspelled: ${translation.spelledCount}',
        ),
      );
    }
    final skipped =
        translation.words.length -
        translation.signedCount -
        translation.spelledCount;
    if (skipped > 0) {
      parts.add(_t('Hazionyeshwi: $skipped', 'Not signed: $skipped'));
    }
    setState(() {
      _resultMessage = translation.isEmpty
          ? _t(
              'Hakuna alama zilizopatikana kwa maneno haya.',
              'No signs were found for these words.',
            )
          : parts.join('  ·  ');
    });
    _textController.clear();
  }

  void _addTranslation(SignTranslation translation) {
    if (translation.isEmpty && translation.words.isEmpty) return;
    _playback.enqueue(translation.steps);
    if (!mounted) return;
    setState(() {
      _history.addAll(translation.words);
      if (_history.length > 80) {
        _history.removeRange(0, _history.length - 80);
      }
    });
  }

  void _clearAll() {
    _playback.clear();
    setState(() {
      _history.clear();
      _resultMessage = null;
      _liveText = '';
      _utteranceTokens = const [];
      _committedTokens = 0;
    });
  }

  // ------------------------------------------------------ sign to voice

  Future<void> _setSignToVoice(bool enabled) async {
    if (enabled) {
      await _startSignToVoice();
    } else {
      await _stopSignToVoice();
    }
  }

  Future<void> _startSignToVoice() async {
    if (_signToVoiceStarting || _signToVoice || !_supportsHandTracking) return;
    setState(() {
      _signToVoiceStarting = true;
      _signToVoiceError = null;
    });
    CameraController? controller;
    try {
      final dictionary =
          _recognitionDictionary ?? await TslDictionaryService.load();
      _recognitionDictionary = dictionary;

      final recognition = TslSignRecognitionService(
        dictionary: dictionary,
        onRecognized: _onSignRecognized,
        onSpeakingChanged: _onSpeakingChanged,
      );
      _signRecognition = recognition;
      await recognition.initialize().timeout(
        const Duration(seconds: 5),
        onTimeout: () => false,
      );

      final cameras = await availableCameras();
      if (cameras.isEmpty) throw StateError('No camera is available.');
      final camera = cameras.firstWhere(
        (value) => value.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      await controller.initialize();
      _cameraController = controller;

      final landmarker = hand_tracking.HandLandmarkerAdapter.create();
      _handLandmarker = landmarker;
      _landmarkSubscription = landmarker.landmarkStream.listen(
        _onHandsDetected,
        onError: (Object error) {
          if (!mounted) return;
          setState(() => _signToVoiceError = error.toString());
        },
      );
      await controller.startImageStream(_processCameraImage);
      if (!mounted) {
        await _stopSignToVoice();
        return;
      }
      setState(() {
        _signToVoice = true;
        _signToVoiceStarting = false;
      });
    } catch (error) {
      debugPrint('Could not start sign to voice: $error');
      await controller?.dispose();
      _cameraController = null;
      await _landmarkSubscription?.cancel();
      _landmarkSubscription = null;
      _handLandmarker?.dispose();
      _handLandmarker = null;
      if (!mounted) return;
      setState(() {
        _signToVoice = false;
        _signToVoiceStarting = false;
        _signToVoiceError = _t(
          'Kamera au utambuzi wa mikono haukuweza kuanza. Hakiki ruhusa ya kamera.',
          'The camera or hand tracking could not start. Check the camera permission.',
        );
      });
    }
  }

  Future<void> _stopSignToVoice() async {
    await _landmarkSubscription?.cancel();
    _landmarkSubscription = null;
    final controller = _cameraController;
    _cameraController = null;
    if (controller != null) {
      try {
        if (controller.value.isStreamingImages) {
          await controller.stopImageStream();
        }
      } catch (error) {
        debugPrint('Could not stop the camera stream: $error');
      }
      await controller.dispose();
    }
    _handLandmarker?.dispose();
    _handLandmarker = null;
    await _signRecognition?.dispose();
    _signRecognition = null;
    if (mounted) {
      setState(() {
        _signToVoice = false;
        _signToVoiceStarting = false;
        _detectedHandCount = 0;
        _isSpeaking = false;
      });
    }
  }

  Future<void> _onSignRecognized(TslEntry entry) async {
    if (_wantsToListen) {
      _suppressRestart = true;
      _restartTimer?.cancel();
      try {
        await _speech.stop();
      } catch (_) {
        // The microphone is restarted when speaking finishes.
      }
    }
    if (!mounted) return;
    setState(() {
      _recognizedSentence = _recognizedSentence.isEmpty
          ? entry.word
          : '$_recognizedSentence ${entry.word}';
    });
  }

  void _onSpeakingChanged(bool isSpeaking) {
    if (!mounted) return;
    setState(() => _isSpeaking = isSpeaking);
    if (!isSpeaking) {
      _suppressRestart = false;
      if (_wantsToListen && _speechReady) {
        _restartTimer?.cancel();
        _restartTimer = Timer(
          const Duration(milliseconds: 400),
          () => unawaited(_startListening()),
        );
      }
    }
  }

  void _processCameraImage(CameraImage image) {
    final controller = _cameraController;
    final landmarker = _handLandmarker;
    final now = DateTime.now();
    if (_isDetecting ||
        !mounted ||
        controller == null ||
        landmarker == null ||
        image.planes.length < 3 ||
        now.difference(_lastFrameSubmittedAt) <
            const Duration(milliseconds: 80)) {
      return;
    }
    _isDetecting = true;
    _lastFrameSubmittedAt = now;
    try {
      landmarker.processFrame(image, controller.description.sensorOrientation);
    } catch (error) {
      debugPrint('Hand landmark detection failed: $error');
    } finally {
      _isDetecting = false;
    }
  }

  void _onHandsDetected(List<List<Offset>> hands) {
    if (!mounted) return;
    unawaited(
      (_signRecognition?.addHandLandmarks(
                hands.isEmpty ? const <Offset>[] : hands.first,
              ) ??
              Future<void>.value())
          .catchError((Object error) {
            debugPrint('Could not process a recognised sign: $error');
          }),
    );
    if (_detectedHandCount != hands.length) {
      setState(() => _detectedHandCount = hands.length);
    }
  }

  @override
  void dispose() {
    _commitTimer?.cancel();
    _restartTimer?.cancel();
    _textController.dispose();
    _playback.dispose();
    unawaited(_speech.cancel());
    unawaited(_stopSignToVoiceQuietly());
    super.dispose();
  }

  Future<void> _stopSignToVoiceQuietly() async {
    await _landmarkSubscription?.cancel();
    final controller = _cameraController;
    if (controller != null) {
      try {
        if (controller.value.isStreamingImages) {
          await controller.stopImageStream();
        }
      } catch (_) {
        // Already stopped.
      }
      await controller.dispose();
    }
    _handLandmarker?.dispose();
    await _signRecognition?.dispose();
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final swahili = context.watch<LanguageProvider?>()?.isSwahili ?? true;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(swahili ? 'Mtafsiri wa TSL' : 'TSL translator'),
        actions: [
          IconButton(
            key: const ValueKey('tsl-about'),
            tooltip: swahili ? 'Kuhusu mtafsiri' : 'About this translator',
            icon: const Icon(Icons.info_outline),
            onPressed: _showAbout,
          ),
        ],
      ),
      body: SafeArea(
        child: _libraryError != null
            ? _buildLoadError()
            : _library == null
            ? const Center(child: CircularProgressIndicator())
            : LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 920;
                  final player = _buildPlayer(swahili);
                  final controls = _buildControls(swahili);
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: wide
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(flex: 5, child: player),
                                  const SizedBox(width: 16),
                                  Expanded(flex: 4, child: controls),
                                ],
                              )
                            : Column(
                                children: [
                                  player,
                                  const SizedBox(height: 14),
                                  controls,
                                ],
                              ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Widget _buildLoadError() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: AppColors.danger),
          const SizedBox(height: 12),
          Text(
            _t(
              'Maktaba ya alama haikupakiwa.',
              'The sign library could not be loaded.',
            ),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              setState(() => _libraryError = null);
              unawaited(_initialize());
            },
            child: Text(_t('Jaribu tena', 'Try again')),
          ),
        ],
      ),
    ),
  );

  Widget _buildPlayer(bool swahili) {
    final library = _library!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SignPlayer(controller: _playback, swahili: swahili),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            swahili
                ? 'Michoro: vitabu vya Lugha ya Alama ya Tanzania 1 na 2 (Deaf Child Worldwide). '
                      'Alama ${library.signCount} pamoja na alfabeti ya mkono. '
                      'Maneno yasiyo na alama (kama majina) hutamkwa kwa herufi. '
                      'Kwa mawasiliano muhimu, tumia mkalimani aliyehitimu wa TSL.'
                : 'Illustrations: Tanzanian Sign Language books 1 and 2 (Deaf Child Worldwide). '
                      '${library.signCount} signs plus the manual alphabet. '
                      'Words without a sign (such as names) are fingerspelled. '
                      'For important communication, use a qualified TSL interpreter.',
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildControls(bool swahili) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildListenCard(swahili),
        const SizedBox(height: 14),
        _buildTypeCard(swahili),
        const SizedBox(height: 14),
        _buildHistoryCard(swahili),
        const SizedBox(height: 14),
        _buildSignToVoiceCard(swahili),
      ],
    );
  }

  Widget _card({required Widget child}) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
    ),
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );

  Widget _sectionLabel(String text) => Text(
    text,
    style: const TextStyle(
      color: AppColors.muted,
      fontWeight: FontWeight.w800,
      fontSize: 11.5,
      letterSpacing: 1.1,
    ),
  );

  Widget _buildListenCard(bool swahili) {
    final active = _isListening;
    final canToggle = _speechReady && !_isSpeaking;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active
                      ? AppColors.teal
                      : AppColors.muted.withValues(alpha: 0.15),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: AppColors.teal.withValues(alpha: 0.35),
                            blurRadius: 14,
                            spreadRadius: 3,
                          ),
                        ]
                      : const [],
                ),
                child: Icon(
                  active ? Icons.mic : Icons.mic_off,
                  color: active ? Colors.white : AppColors.muted,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      active
                          ? _t('Inasikiliza…', 'Listening…')
                          : _speechReady
                          ? _t('Maikrofoni imesimamishwa', 'Microphone paused')
                          : _t(
                              'Maikrofoni haipatikani',
                              'Microphone unavailable',
                            ),
                      key: const ValueKey('tsl-listening-status'),
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _t(
                        'Sema kwa Kiswahili au Kiingereza; alama zinaonekana mara moja.',
                        'Speak Swahili or English; signs appear as you talk.',
                      ),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                key: const ValueKey('tsl-mic-toggle'),
                tooltip: active
                    ? _t('Simamisha maikrofoni', 'Pause microphone')
                    : _t('Washa maikrofoni', 'Start microphone'),
                onPressed: canToggle
                    ? () => unawaited(
                        active ? _stopListening() : _startListening(),
                      )
                    : null,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: Colors.white,
                ),
                icon: Icon(active ? Icons.pause : Icons.play_arrow),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            key: const ValueKey('tsl-speech-language'),
            showSelectedIcon: false,
            segments: const [
              ButtonSegment<String>(value: 'sw', label: Text('Kiswahili')),
              ButtonSegment<String>(value: 'en', label: Text('English')),
            ],
            selected: {_speechLanguage},
            onSelectionChanged: (selection) =>
                unawaited(_setSpeechLanguage(selection.first)),
          ),
          if (_liveText.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _liveText,
                key: const ValueKey('tsl-live-text'),
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
            ),
          ],
          if (_speechNotice != null) ...[
            const SizedBox(height: 8),
            _notice(_speechNotice!, AppColors.gold, Icons.info_outline),
          ],
          if (_speechError != null) ...[
            const SizedBox(height: 8),
            _notice(_speechError!, AppColors.danger, Icons.error_outline),
          ],
        ],
      ),
    );
  }

  Widget _notice(String text, Color color, IconData icon) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 16, color: color),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          text,
          style: TextStyle(color: color, fontSize: 12.5, height: 1.35),
        ),
      ),
    ],
  );

  Widget _buildTypeCard(bool swahili) {
    final library = _library;
    final suggestions =
        library?.suggestions(_suggestedWords) ?? const <SignAsset>[];
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionLabel(swahili ? 'ANDIKA ILI KUTAFSIRI' : 'TYPE TO TRANSLATE'),
          const SizedBox(height: 10),
          TextField(
            key: const ValueKey('tsl-manual-phrase'),
            controller: _textController,
            minLines: 1,
            maxLines: 3,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submitText(),
            decoration: InputDecoration(
              labelText: swahili
                  ? 'Andika sentensi ya Kiswahili au Kiingereza'
                  : 'Type a Swahili or English sentence',
              hintText: swahili
                  ? 'Mfano: Habari, jina langu ni Amina'
                  : 'Example: Good morning, my name is Amina',
              border: const OutlineInputBorder(),
            ),
          ),
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final asset in suggestions)
                  ActionChip(
                    key: ValueKey('tsl-quick-${asset.id}'),
                    avatar: const Icon(Icons.sign_language, size: 16),
                    label: Text(asset.swahili),
                    onPressed: () => _submitText(asset.swahili),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  _resultMessage ?? '',
                  key: const ValueKey('tsl-manual-result'),
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                key: const ValueKey('tsl-manual-submit'),
                onPressed: _library == null ? null : () => _submitText(),
                icon: const Icon(Icons.sign_language),
                label: Text(swahili ? 'Tafsiri' : 'Translate'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(bool swahili) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _sectionLabel(
                swahili ? 'MANENO YALIYOTAFSIRIWA' : 'TRANSLATED WORDS',
              ),
              const Spacer(),
              TextButton.icon(
                key: const ValueKey('tsl-clear-all'),
                onPressed: _history.isEmpty && _playback.isEmpty
                    ? null
                    : _clearAll,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: Text(swahili ? 'Futa' : 'Clear'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (_history.isEmpty)
            Text(
              swahili
                  ? 'Maneno yatatokea hapa unapoongea au kuandika.'
                  : 'Words will appear here as you speak or type.',
              style: const TextStyle(color: AppColors.muted, fontSize: 13),
            )
          else
            Wrap(
              key: const ValueKey('tsl-history'),
              spacing: 6,
              runSpacing: 6,
              children: [for (final word in _history) _wordChip(word)],
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              _legend(AppColors.teal, swahili ? 'Alama' : 'Signed'),
              _legend(
                AppColors.gold,
                swahili ? 'Herufi za mkono' : 'Fingerspelled',
              ),
              _legend(AppColors.muted, swahili ? 'Haionyeshwi' : 'Not signed'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _wordChip(WordResult word) {
    final Color color = switch (word.outcome) {
      WordOutcome.signed => AppColors.teal,
      WordOutcome.fingerspelled => AppColors.gold,
      WordOutcome.skipped => AppColors.muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(
          alpha: word.outcome == WordOutcome.skipped ? 0.08 : 0.14,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        word.text,
        style: TextStyle(
          color: word.outcome == WordOutcome.skipped
              ? AppColors.muted
              : AppColors.ink,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _legend(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.circle, size: 9, color: color),
      const SizedBox(width: 5),
      Text(
        label,
        style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
      ),
    ],
  );

  Widget _buildSignToVoiceCard(bool swahili) {
    final supported = _supportsHandTracking;
    final controller = _cameraController;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _sectionLabel(
                          swahili ? 'ALAMA KWENDA SAUTI' : 'SIGN TO VOICE',
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'BETA',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      supported
                          ? _t(
                              'Kamera inatambua maumbo ya mkono (herufi na namba) na kuyasoma kwa sauti.',
                              'The camera recognises hand shapes (letters and numbers) and speaks them aloud.',
                            )
                          : _t(
                              'Inapatikana kwenye simu za Android pekee. Tumia kisanduku cha kuandika kwenye vifaa vingine.',
                              'Available on Android phones only. Use the typing box on other devices.',
                            ),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                key: const ValueKey('tsl-sign-to-voice-switch'),
                value: _signToVoice,
                onChanged: supported && !_signToVoiceStarting
                    ? (value) => unawaited(_setSignToVoice(value))
                    : null,
              ),
            ],
          ),
          if (_signToVoiceStarting)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(),
            ),
          if (_signToVoice && controller != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 220,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CameraPreview(controller),
                    Positioned(
                      left: 10,
                      bottom: 10,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Text(
                            _isSpeaking
                                ? _t('Inasoma kwa sauti…', 'Speaking…')
                                : _t(
                                    'Mikono iliyogunduliwa: $_detectedHandCount',
                                    'Hands detected: $_detectedHandCount',
                                  ),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _recognizedSentence.isEmpty
                        ? _t(
                            'Shikilia umbo la mkono mbele ya kamera kwa sekunde moja.',
                            'Hold a hand shape in front of the camera for one second.',
                          )
                        : _recognizedSentence,
                    key: const ValueKey('tsl-recognized-sentence'),
                    style: const TextStyle(color: AppColors.ink, fontSize: 15),
                  ),
                ),
                if (_recognizedSentence.isNotEmpty)
                  IconButton(
                    tooltip: _t('Futa', 'Clear'),
                    onPressed: () => setState(() => _recognizedSentence = ''),
                    icon: const Icon(Icons.backspace_outlined),
                  ),
              ],
            ),
          ],
          if (_signToVoiceError != null) ...[
            const SizedBox(height: 8),
            _notice(_signToVoiceError!, AppColors.danger, Icons.error_outline),
          ],
        ],
      ),
    );
  }

  void _showAbout() {
    final swahili = _isSwahili;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          swahili ? 'Kuhusu mtafsiri wa TSL' : 'About the TSL translator',
        ),
        content: SingleChildScrollView(
          child: Text(
            swahili
                ? 'Mtafsiri huonyesha michoro halisi ya alama kutoka vitabu vya Lugha ya Alama ya Tanzania '
                      '(Deaf Child Worldwide) kulingana na maneno yanayosemwa au kuandikwa.\n\n'
                      '• Maneno yenye alama huonyeshwa kwa alama yake.\n'
                      '• Majina na maneno yasiyo na alama hutamkwa kwa alfabeti ya mkono.\n'
                      '• Maneno ya kiunganishi (ni, na, ya…) hayaonyeshwi, kama ilivyo kwenye TSL.\n\n'
                      'Huu ni msaada wa kujifunza na mawasiliano ya msingi; si mbadala wa mkalimani aliyehitimu.'
                : 'The translator shows real sign illustrations from the Tanzanian Sign Language books '
                      '(Deaf Child Worldwide) for the words that are spoken or typed.\n\n'
                      '• Words with a sign are shown with their sign.\n'
                      '• Names and words without a sign are fingerspelled with the manual alphabet.\n'
                      '• Linking words (ni, na, ya, the, is…) are not signed, as in TSL.\n\n'
                      'This is an aid for learning and basic communication, not a replacement for a qualified interpreter.',
            style: const TextStyle(height: 1.45),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(swahili ? 'Sawa' : 'OK'),
          ),
        ],
      ),
    );
  }
}
