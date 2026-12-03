import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:camera/camera.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:uuid/uuid.dart';

import '../models/meeting_model.dart';
import '../models/sign_language_type.dart';
import '../models/caption_message.dart';
import '../models/chat_message.dart';
import '../services/local_chat_database.dart';
import '../services/caption_translation_service.dart';

/// Id of the local user inside [MeetingProvider.participants].
const String selfParticipantId = 'p3';

class MeetingProvider with ChangeNotifier {
  static const defaultJitsiServerHost = defaultJitsiHost;
  static const _jitsiServerSettingKey = 'jitsi_server_host';
  static const _knownJitsiHosts = {
    'meet.ffmuc.net',
    'meet.jit.si',
    'meet.jitsi.si',
  };

  final LocalChatDatabase? _chatDatabase;
  final CaptionTranslationService _translationService;

  MeetingProvider({
    LocalChatDatabase? chatDatabase,
    CaptionTranslationService? translationService,
  }) : _chatDatabase = chatDatabase,
       _translationService =
           translationService ?? PlatformCaptionTranslationService();

  static const _uuid = Uuid();
  final List<Meeting> _recentMeetings = [];
  String _currentUserName = 'Mgeni';
  String _jitsiServerHost = defaultJitsiServerHost;

  Meeting? _activeMeeting;
  bool _isMicOn = false;
  bool _isVideoOn = true;
  bool _isHandRaised = false;
  bool _isCaptionEnabled = true;
  bool _isScreenSharing = false;
  String? _activeSharedContentType;
  String? _activeSharedContentTitle;
  Uint8List? _sharedFileBytes;
  String? _sharedFileName;
  SignLanguageType _selectedSignLanguage = SignLanguageType.tsl;
  String _targetTranslationLanguage = 'English (International)';
  String _targetTranslationCode = 'en';
  bool _isLiveTranslationEnabled = false;
  bool _allowInternetTranslation = false;
  String? _translationError;
  String? _captionStorageError;
  String _speechLocaleId = 'sw_TZ';
  String _recognitionLocaleId = 'sw_TZ';
  String _speechLanguageCode = 'sw';
  bool _isCaptioning = false;
  bool _isSpeechListening = false;
  bool _isDisposed = false;
  String? _speechError;

  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  final SpeechToText _speechToText = SpeechToText();
  Timer? _speechRestartTimer;
  bool _isStartingSpeechRecognition = false;

  CameraController? get cameraController => _cameraController;
  bool get isCameraInitialized => _isCameraInitialized;

  Future<void> initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isNotEmpty) {
        final camera = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => cameras.first,
        );
        _cameraController = CameraController(
          camera,
          ResolutionPreset.medium,
          enableAudio: false,
        );
        await _cameraController!.initialize();
        _isCameraInitialized = true;
      } else {
        _isCameraInitialized = false;
      }
    } catch (_) {
      _isCameraInitialized = false;
    }
    notifyListeners();
  }

  /// The roster starts with only the local user. Remote people are added
  /// from the live Jitsi conference events (Android and iOS).
  final List<Participant> _participants = [
    Participant(
      id: selfParticipantId,
      name: 'Wewe',
      role: UserRole.participant,
      isMuted: true,
      avatarColorValue: 0xFF388E3C,
    ),
  ];

  final List<CaptionMessage> _liveCaptions = [];
  String _liveCaptionDraft = '';

  final List<ChatMessage> _chatMessages = [];
  final List<MeetingReaction> _activeReactions = [];
  final List<String> _raisedHandQueue = [];
  String? _chatError;

  List<Meeting> get recentMeetings => _recentMeetings;
  String get jitsiServerHost => _jitsiServerHost;
  Meeting? get activeMeeting => _activeMeeting;

  Future<void> initialize() async {
    final savedHost = await _chatDatabase?.appSetting(_jitsiServerSettingKey);
    if (savedHost != null) {
      _jitsiServerHost = _validateJitsiServerHost(savedHost);
    }
  }

  Future<void> setJitsiServerHost(String host) async {
    final validatedHost = _validateJitsiServerHost(host);
    await _chatDatabase?.saveAppSetting(_jitsiServerSettingKey, validatedHost);
    _jitsiServerHost = validatedHost;
    notifyListeners();
  }

  String _validateJitsiServerHost(String host) {
    final value = host.trim().toLowerCase();
    final uri = Uri.tryParse('https://$value');
    if (value.isEmpty ||
        !RegExp(r'^[a-z0-9.-]+(?::\d{1,5})?$').hasMatch(value) ||
        uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.path.isNotEmpty ||
        uri.query.isNotEmpty ||
        uri.fragment.isNotEmpty) {
      throw const FormatException(
        'Weka jina sahihi la seva ya Jitsi bila https:// au njia.',
      );
    }
    return value;
  }

  bool get isMicOn => _isMicOn;
  bool get isVideoOn => _isVideoOn;
  bool get isHandRaised => _isHandRaised;
  bool get isCaptionEnabled => _isCaptionEnabled;
  bool get isScreenSharing => _isScreenSharing;
  String? get activeSharedContentType => _activeSharedContentType;
  String? get activeSharedContentTitle => _activeSharedContentTitle;
  Uint8List? get sharedFileBytes => _sharedFileBytes;
  String? get sharedFileName => _sharedFileName;
  SignLanguageType get selectedSignLanguage => _selectedSignLanguage;
  String get targetTranslationLanguage => _targetTranslationLanguage;
  String get targetTranslationCode => _targetTranslationCode;
  bool get isLiveTranslationEnabled => _isLiveTranslationEnabled;
  bool get requiresInternetTranslation => captionTranslationRequiresInternet;
  String? get translationError => _translationError;
  String? get captionStorageError => _captionStorageError;
  String get speechLocaleId => _speechLocaleId;
  String get speechLanguageCode => _speechLanguageCode;
  bool get isCaptioning => _isCaptioning;
  bool get isSpeechListening => _isSpeechListening;
  String? get speechError => _speechError;
  List<Participant> get participants => _participants;
  List<CaptionMessage> get liveCaptions => _liveCaptions;
  String get liveCaptionDraft => _liveCaptionDraft;
  List<ChatMessage> get chatMessages => _chatMessages;
  String? get chatError => _chatError;
  List<MeetingReaction> get activeReactions => _activeReactions;
  List<Participant> get raisedHandQueue => _raisedHandQueue
      .map((id) => _participants.where((participant) => participant.id == id))
      .where((matches) => matches.isNotEmpty)
      .map((matches) => matches.first)
      .toList(growable: false);

  Participant? get pinnedInterpreter => _participants.firstWhere(
    (p) => p.isPinnedInterpreter,
    orElse: () => _participants.first,
  );

  Meeting startInstantMeeting(
    String title,
    String hostName, {
    String? hostUserId,
  }) {
    final meeting = Meeting(
      id: _generateMeetingId(),
      title: title,
      hostName: hostName,
      hostUserId: hostUserId,
      startTime: 'Hivi Sasa (Live)',
    );
    _recentMeetings.insert(0, meeting);
    _activeMeeting = meeting;
    notifyListeners();
    return meeting;
  }

  Meeting joinMeeting(String meetingIdOrLink) {
    final meetingId = _normalizeMeetingId(meetingIdOrLink);
    final found = _recentMeetings.firstWhere(
      (meeting) => meeting.id.toLowerCase() == meetingId.toLowerCase(),
      orElse: () => Meeting(
        id: meetingId,
        title: 'Mkutano $meetingId',
        hostName: 'Mgeni',
        startTime: 'Hivi sasa',
      ),
    );
    _activeMeeting = found;
    notifyListeners();
    return found;
  }

  Meeting scheduleMeeting({
    required String title,
    required String hostName,
    required String startTime,
  }) {
    final meeting = Meeting(
      id: _generateMeetingId(),
      title: title,
      hostName: hostName,
      startTime: startTime,
      isLive: false,
    );
    _recentMeetings.insert(0, meeting);
    notifyListeners();
    return meeting;
  }

  void updateCurrentUserName(String name) {
    _currentUserName = name.trim();
    final index = _participants.indexWhere((p) => p.id == selfParticipantId);
    if (index != -1) {
      _participants[index] = _participants[index].copyWith(
        name: '$_currentUserName (Wewe)',
      );
      notifyListeners();
    }
  }

  /// Adds a person reported by the live conference (ignored if known).
  void remoteParticipantJoined(String id, String name) {
    if (_participants.any((participant) => participant.id == id)) return;
    const colors = [0xFF1976D2, 0xFF7B1FA2, 0xFFE65100, 0xFF00838F, 0xFFD81B60];
    _participants.add(
      Participant(
        id: id,
        name: name.trim().isEmpty ? 'Mgeni' : name.trim(),
        role: UserRole.participant,
        avatarColorValue: colors[_participants.length % colors.length],
        isMuted: false,
      ),
    );
    notifyListeners();
  }

  void clearRemoteParticipants() {
    _participants.removeWhere(
      (participant) => participant.id != selfParticipantId,
    );
    _raisedHandQueue.removeWhere((id) => id != selfParticipantId);
    notifyListeners();
  }

  void remoteParticipantLeft(String id) {
    if (id == selfParticipantId) return;
    _participants.removeWhere((participant) => participant.id == id);
    _raisedHandQueue.remove(id);
    notifyListeners();
  }

  void addParticipant(String name, {UserRole role = UserRole.participant}) {
    final newId = 'p_${DateTime.now().millisecondsSinceEpoch}';
    final colors = [
      0xFF1976D2,
      0xFF388E3C,
      0xFF7B1FA2,
      0xFFE65100,
      0xFF00838F,
      0xFFD81B60,
    ];
    final color = colors[_participants.length % colors.length];

    _participants.add(
      Participant(
        id: newId,
        name: name,
        role: role,
        avatarColorValue: color,
        isMuted: false,
      ),
    );
    notifyListeners();
  }

  Future<void> openMeetingChat({
    required Meeting meeting,
    required String displayName,
  }) async {
    _currentUserName = displayName;
    _chatError = null;
    try {
      final messages =
          await _chatDatabase?.messagesForMeeting(meeting.id) ??
          const <ChatMessage>[];
      final captions =
          await _chatDatabase?.captionsForMeeting(meeting.id) ??
          const <CaptionMessage>[];
      _chatMessages
        ..clear()
        ..addAll(messages);
      _liveCaptions
        ..clear()
        ..addAll(captions);
      _liveCaptionDraft = '';
      _captionStorageError = null;
    } catch (error) {
      _chatError =
          'Imeshindikana kusoma historia ya chat ya kifaa hiki: $error';
      notifyListeners();
      rethrow;
    }
    notifyListeners();
  }

  Future<void> sendChatMessage(
    String message, {
    String senderId = 'user_self',
    String meetingId = 'active_room',
    String senderName = 'Mgeni',
    String? messageId,
    bool isNote = false,
    String recipientType = 'everyone',
    List<String> selectedRecipients = const [],
    bool isAudioMessage = false,
    String? audioPath,
    Uint8List? voiceBytes,
    int durationSeconds = 0,
    Uint8List? attachmentBytes,
    String? attachmentName,
    String? attachmentType,
  }) async {
    if (message.trim().isEmpty) return;
    if (recipientType != 'everyone' && recipientType != 'private') {
      throw ArgumentError.value(recipientType, 'recipientType');
    }
    if (recipientType == 'private' && selectedRecipients.isEmpty) {
      throw ArgumentError.value(
        selectedRecipients,
        'selectedRecipients',
        'Private messages require at least one recipient.',
      );
    }
    final now = DateTime.now();
    final chatMessage = ChatMessage(
      id: messageId ?? _uuid.v4(),
      senderId: senderId,
      senderName: senderName,
      isMe: true,
      message: message.trim(),
      timestamp: now.toIso8601String(),
      isNote: isNote,
      recipientType: recipientType,
      selectedRecipients: selectedRecipients,
      isAudioMessage: isAudioMessage,
      audioPath: audioPath,
      voiceBytes: voiceBytes,
      attachmentBytes: attachmentBytes,
      attachmentName: attachmentName,
      attachmentType: attachmentType,
      durationSeconds: durationSeconds,
    );
    await _chatDatabase?.saveMessage(meetingId, chatMessage);
    _chatMessages.add(chatMessage);
    notifyListeners();
  }

  Future<void> deleteChatMessage(String messageId) async {
    await _chatDatabase?.deleteMessage(messageId);
    _chatMessages.removeWhere((message) => message.id == messageId);
    notifyListeners();
  }

  Future<void> closeMeetingChat() async {}

  void sendReaction(String emoji) {
    final reaction = MeetingReaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      emoji: emoji,
      senderName: _currentUserName,
    );
    _activeReactions.add(reaction);
    notifyListeners();

    Future.delayed(const Duration(seconds: 3), () {
      _activeReactions.remove(reaction);
      notifyListeners();
    });
  }

  void startSharing(
    String type,
    String title, {
    Uint8List? bytes,
    String? fileName,
  }) {
    _isScreenSharing = true;
    _activeSharedContentType = type;
    _activeSharedContentTitle = title;
    _sharedFileBytes = bytes;
    _sharedFileName = fileName;
    notifyListeners();
  }

  void stopSharing() {
    _isScreenSharing = false;
    _activeSharedContentType = null;
    _activeSharedContentTitle = null;
    _sharedFileBytes = null;
    _sharedFileName = null;
    notifyListeners();
  }

  String _generateMeetingId() {
    const characters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    String segment() => List.generate(
      6,
      (_) => characters[random.nextInt(characters.length)],
    ).join();
    String id;
    do {
      id = 'IDM-${segment()}-${segment()}';
    } while (_recentMeetings.any((meeting) => meeting.id == id));
    return id;
  }

  String _normalizeMeetingId(String input) {
    final value = input.trim();

    if (_isValidMeetingId(value)) {
      return value.toUpperCase();
    }

    final linkMatch = RegExp(
      r'https?://\S+',
      caseSensitive: false,
    ).firstMatch(value);
    if (linkMatch != null) {
      final uri = Uri.tryParse(linkMatch.group(0)!);
      final isConfiguredHost =
          uri != null && uri.authority.toLowerCase() == _jitsiServerHost;
      final isKnownJitsiHost =
          uri != null && _knownJitsiHosts.contains(uri.host) && uri.port == 443;
      if (uri == null ||
          uri.scheme.toLowerCase() != 'https' ||
          uri.userInfo.isNotEmpty ||
          (!isConfiguredHost &&
              !isKnownJitsiHost &&
              uri.host != 'idmphi.app')) {
        throw const FormatException('Kiungo cha mkutano si salama.');
      }

      final segments = uri.pathSegments;
      final meetingId =
          (isConfiguredHost || isKnownJitsiHost) && segments.length == 1
          ? segments.single
          : uri.host == 'idmphi.app' &&
                segments.length == 2 &&
                segments.first.toLowerCase() == 'join'
          ? segments.last
          : null;
      if (meetingId != null && _isValidMeetingId(meetingId)) {
        return meetingId.toUpperCase();
      }
      throw const FormatException('Kiungo hakina Meeting ID sahihi.');
    }

    final labelMatch = RegExp(
      r'^Meeting ID:\s*(IDM-[A-HJ-NP-Z2-9]{6}-[A-HJ-NP-Z2-9]{6})$',
      caseSensitive: false,
    ).firstMatch(value);
    if (labelMatch != null) return labelMatch.group(1)!.toUpperCase();

    throw const FormatException(
      'Weka Meeting ID au kiungo sahihi cha mkutano.',
    );
  }

  bool _isValidMeetingId(String value) => RegExp(
    r'^IDM-[A-HJ-NP-Z2-9]{6}-[A-HJ-NP-Z2-9]{6}$',
    caseSensitive: false,
  ).hasMatch(value);

  void leaveMeeting() {
    _activeMeeting = null;
    _participants.removeWhere(
      (participant) => participant.id != selfParticipantId,
    );
    _raisedHandQueue.removeWhere((id) => id != selfParticipantId);
    for (final participant in _participants) {
      participant.isPinnedInterpreter = false;
    }
    stopSharing();
    notifyListeners();
  }

  void toggleMic() {
    _isMicOn = !_isMicOn;
    _updateSelfState();
    notifyListeners();
  }

  Future<void> toggleVideo() async {
    _isVideoOn = !_isVideoOn;
    if (_isVideoOn) {
      if (_cameraController == null || !_isCameraInitialized) {
        await initCamera();
      }
    } else {
      await _cameraController?.dispose();
      _cameraController = null;
      _isCameraInitialized = false;
    }
    _updateSelfState();
    notifyListeners();
  }

  void toggleHandRaise() {
    _isHandRaised = !_isHandRaised;
    final self = _participants.firstWhere(
      (participant) => participant.id == selfParticipantId,
      orElse: () => _participants.first,
    );
    if (_isHandRaised) {
      if (!_raisedHandQueue.contains(self.id)) _raisedHandQueue.add(self.id);
    } else {
      _raisedHandQueue.remove(self.id);
    }
    _updateSelfState();
    notifyListeners();
  }

  void toggleCaptions() {
    _isCaptionEnabled = !_isCaptionEnabled;
    notifyListeners();
  }

  Future<void> startLocalCaptions({
    required String localeId,
    required String languageCode,
  }) async {
    if (_isCaptioning) return;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.linux) {
      _speechError =
          'Utambuzi wa sauti hauungwi mkono kwenye Linux na huduma hii.';
      notifyListeners();
      return;
    }

    _speechError = null;
    try {
      final available = await _speechToText.initialize(
        onStatus: _onSpeechStatus,
        onError: (error) {
          _speechError = 'Utambuzi wa sauti umeshindwa: ${error.errorMsg}';
          _isCaptioning = false;
          _isSpeechListening = false;
          _speechRestartTimer?.cancel();
          notifyListeners();
        },
      );
      if (!available) {
        _speechError = 'Utambuzi wa sauti haupatikani. Hakiki ruhusa na huduma ya lugha ya kifaa.';
        notifyListeners();
        return;
      }

      final installedLocales = await _speechToText.locales();
      var matchingLocale = installedLocales.cast<LocaleName?>().firstWhere(
        (locale) =>
            locale?.localeId
                .toLowerCase()
                .replaceAll('_', '-')
                .split('-')
                .first ==
            languageCode,
        orElse: () => null,
      );
      var recognitionLanguageCode = languageCode;
      if (matchingLocale == null && languageCode == 'sw') {
        matchingLocale = installedLocales.cast<LocaleName?>().firstWhere(
          (locale) =>
              locale?.localeId
                  .toLowerCase()
                  .replaceAll('_', '-')
                  .split('-')
                  .first ==
              'en',
          orElse: () => null,
        );
        if (matchingLocale != null) {
          recognitionLanguageCode = 'en';
          _speechError =
              'Swahili speech recognition is unavailable; using English.';
        }
      }
      if (installedLocales.isNotEmpty && matchingLocale == null) {
        _speechError = 'Lugha hii haipatikani kwenye huduma ya utambuzi ya kifaa. Sakinisha lugha husika au chagua nyingine.';
        notifyListeners();
        return;
      }

      _speechLocaleId = localeId;
      _recognitionLocaleId = matchingLocale?.localeId ?? localeId;
      _speechLanguageCode = recognitionLanguageCode;
      _isCaptioning = true;
      notifyListeners();
      await _listenForCaptions();
    } catch (error) {
      debugPrint('Could not start local speech captions: $error');
      _isCaptioning = false;
      _speechError = 'Imeshindikana kuwasha manukuu ya maikrofoni.';
      notifyListeners();
    }
  }

  Future<void> stopLocalCaptions() async {
    _isCaptioning = false;
    _isSpeechListening = false;
    _speechRestartTimer?.cancel();
    _liveCaptionDraft = '';
    try {
      await _speechToText.stop();
    } catch (error) {
      debugPrint('Could not stop local speech captions: $error');
      _speechError = 'Imeshindikana kusimamisha usikilizaji wa maikrofoni.';
    }
    notifyListeners();
  }

  void setSpeechLanguage({
    required String localeId,
    required String languageCode,
  }) {
    if (_isCaptioning) return;
    _speechLocaleId = localeId;
    _speechLanguageCode = languageCode;
    notifyListeners();
  }

  void _onSpeechStatus(String status) {
    _isSpeechListening = status == SpeechToText.listeningStatus;
    if (_isCaptioning &&
        (status == SpeechToText.doneStatus ||
            status == SpeechToText.notListeningStatus)) {
      _speechRestartTimer?.cancel();
      _speechRestartTimer = Timer(const Duration(milliseconds: 400), () {
        if (_isCaptioning && !_isDisposed) {
          unawaited(_listenForCaptions());
        }
      });
    }
    if (!_isDisposed) notifyListeners();
  }

  Future<void> _listenForCaptions() async {
    if (!_isCaptioning ||
        _isDisposed ||
        _isStartingSpeechRecognition ||
        _speechToText.isListening) {
      return;
    }

    _isStartingSpeechRecognition = true;
    try {
      await _speechToText.listen(
        listenOptions: SpeechListenOptions(
          localeId: _recognitionLocaleId,
          listenFor: const Duration(minutes: 1),
          pauseFor: const Duration(seconds: 4),
          cancelOnError: true,
          partialResults: true,
          listenMode: ListenMode.dictation,
        ),
        onResult: (result) => updateLocalCaption(
          result.recognizedWords,
          isFinal: result.finalResult,
          languageCode: _speechLanguageCode,
        ),
      );
    } catch (error) {
      debugPrint('Speech recognition session failed: $error');
      _isCaptioning = false;
      _isSpeechListening = false;
      _speechError = 'Utambuzi wa sauti umeshindwa kuendelea.';
      if (!_isDisposed) notifyListeners();
    } finally {
      _isStartingSpeechRecognition = false;
    }
  }

  Future<void> updateLocalCaption(
    String text, {
    required bool isFinal,
    required String languageCode,
  }) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty) return;
    if (!isFinal) {
      _liveCaptionDraft = trimmedText;
      notifyListeners();
      return;
    }

    _liveCaptionDraft = '';
    final now = DateTime.now();
    final caption = CaptionMessage(
      id: _uuid.v4(),
      senderName: 'Maikrofoni ya kifaa',
      text: trimmedText,
      timestamp: now.toIso8601String(),
      languageCode: languageCode,
    );
    _liveCaptions.add(caption);
    if (_liveCaptions.length > 500) _liveCaptions.removeAt(0);
    _captionStorageError = null;
    notifyListeners();

    final meetingId = _activeMeeting?.id ?? 'local-only';
    if (_chatDatabase != null) await _saveCaption(meetingId, caption);
    if (_isLiveTranslationEnabled) {
      await _translateCaption(caption);
    }
  }

  Future<void> _saveCaption(String meetingId, CaptionMessage caption) async {
    final database = _chatDatabase;
    if (database == null) return;
    try {
      await database.saveCaption(meetingId, caption);
    } catch (error) {
      debugPrint('Could not save meeting caption locally: $error');
      _captionStorageError =
          'Manukuu yanaonekana, lakini hayakuweza kuhifadhiwa kwenye kifaa.';
      if (!_isDisposed) notifyListeners();
    }
  }

  void configureLiveTranslation({
    required bool enabled,
    bool allowInternetTranslation = false,
  }) {
    if (enabled && requiresInternetTranslation && !allowInternetTranslation) {
      throw StateError('Internet translation requires explicit user consent.');
    }
    _isLiveTranslationEnabled = enabled;
    _allowInternetTranslation = enabled && allowInternetTranslation;
    _translationError = null;
    notifyListeners();
  }

  Future<void> _translateCaption(CaptionMessage caption) async {
    final targetLanguageCode = _targetTranslationCode;
    final allowInternetTranslation = _allowInternetTranslation;
    if (caption.languageCode == targetLanguageCode) return;
    try {
      final translatedText = await _translationService.translate(
        text: caption.text,
        sourceLanguageCode: caption.languageCode,
        targetLanguageCode: targetLanguageCode,
        allowInternetTranslation: allowInternetTranslation,
      );
      final index = _liveCaptions.indexWhere((item) => item.id == caption.id);
      if (index == -1) return;

      final translatedCaption = _liveCaptions[index].copyWith(
        translatedText: translatedText,
        translatedLanguageCode: targetLanguageCode,
      );
      _liveCaptions[index] = translatedCaption;
      _translationError = null;
      if (_chatDatabase != null) {
        await _chatDatabase.updateCaptionTranslation(
          caption.id,
          translatedText,
          targetLanguageCode,
        );
      }
      if (!_isDisposed) notifyListeners();
    } catch (error) {
      debugPrint('Caption translation failed: $error');
      _translationError =
          'Tafsiri haikupatikana. Manukuu ya lugha ya awali yamehifadhiwa.';
      if (!_isDisposed) notifyListeners();
    }
  }

  void selectSignLanguage(SignLanguageType signType) {
    _selectedSignLanguage = signType;
    notifyListeners();
  }

  void setTargetTranslationLanguage(String lang, {String code = 'sw'}) {
    _targetTranslationLanguage = lang;
    _targetTranslationCode = code;
    notifyListeners();
  }

  void pinInterpreter(Participant participant) {
    for (var p in _participants) {
      p.isPinnedInterpreter = (p.id == participant.id);
    }
    notifyListeners();
  }

  void sendQuickSign(String tslGloss) {
    _liveCaptions.add(
      CaptionMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        senderName: '$_currentUserName (TSL Sign)',
        text: '🤟 [Lugha ya Alama TSL]: $tslGloss',
        timestamp: 'Sasa',
      ),
    );
    if (_liveCaptions.length > 5) _liveCaptions.removeAt(0);
    notifyListeners();
  }

  void _updateSelfState() {
    final self = _participants.firstWhere(
      (p) => p.id == selfParticipantId,
      orElse: () => _participants[0],
    );
    final index = _participants.indexOf(self);
    if (index != -1) {
      _participants[index] = _participants[index].copyWith(
        isMuted: !_isMicOn,
        isVideoOn: _isVideoOn,
        isHandRaised: _isHandRaised,
      );
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _isCaptioning = false;
    _speechRestartTimer?.cancel();
    if (_speechToText.isListening) {
      unawaited(_speechToText.cancel());
    }
    _cameraController?.dispose();
    super.dispose();
  }
}
