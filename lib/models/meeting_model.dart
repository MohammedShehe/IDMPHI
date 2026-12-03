import 'sign_language_type.dart';

const defaultJitsiHost = 'meet.ffmuc.net';

class Participant {
  final String id;
  final String name;
  final UserRole role;
  bool isSpeaking;
  bool isMuted;
  bool isVideoOn;
  bool isHandRaised;
  SignLanguageType signLanguageType;
  bool isPinnedInterpreter;
  final int avatarColorValue;

  Participant({
    required this.id,
    required this.name,
    this.role = UserRole.participant,
    this.isSpeaking = false,
    this.isMuted = false,
    this.isVideoOn = true,
    this.isHandRaised = false,
    this.signLanguageType = SignLanguageType.none,
    this.isPinnedInterpreter = false,
    this.avatarColorValue = 0xFF1976D2,
  });

  Participant copyWith({
    String? name,
    bool? isSpeaking,
    bool? isMuted,
    bool? isVideoOn,
    bool? isHandRaised,
    SignLanguageType? signLanguageType,
    bool? isPinnedInterpreter,
  }) {
    return Participant(
      id: id,
      name: name ?? this.name,
      role: role,
      isSpeaking: isSpeaking ?? this.isSpeaking,
      isMuted: isMuted ?? this.isMuted,
      isVideoOn: isVideoOn ?? this.isVideoOn,
      isHandRaised: isHandRaised ?? this.isHandRaised,
      signLanguageType: signLanguageType ?? this.signLanguageType,
      isPinnedInterpreter: isPinnedInterpreter ?? this.isPinnedInterpreter,
      avatarColorValue: avatarColorValue,
    );
  }
}

class Meeting {
  final String id;
  final String title;
  final String hostName;
  final String? hostUserId;
  final bool isLive;
  final String startTime;
  final int durationMinutes;
  final int participantsCount;
  final bool hasSignInterpreter;
  final SignLanguageType signLanguageType;

  Meeting({
    required this.id,
    required this.title,
    required this.hostName,
    this.hostUserId,
    this.isLive = true,
    required this.startTime,
    this.durationMinutes = 60,
    this.participantsCount = 5,
    this.hasSignInterpreter = true,
    this.signLanguageType = SignLanguageType.tsl,
  });

  String get joinUrl => joinUrlForHost(defaultJitsiHost);

  String joinUrlForHost(String host) =>
      'https://$host/$id?lang=en#config.defaultLanguage="en"';
}
