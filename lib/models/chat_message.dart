import 'dart:typed_data';

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final bool isMe;
  final String message;
  final String timestamp;
  final bool isDeleted;
  final bool isNote;
  final String recipientType; // 'everyone', 'special', or recipient name/id
  final List<String> selectedRecipients;
  final bool isAudioMessage;
  final String? audioPath;
  final Uint8List? voiceBytes;
  final Uint8List? attachmentBytes;
  final String? attachmentName;
  final String? attachmentType;
  final int durationSeconds;

  ChatMessage({
    required this.id,
    this.senderId = '',
    required this.senderName,
    this.isMe = false,
    required this.message,
    required this.timestamp,
    this.isDeleted = false,
    this.isNote = false,
    this.recipientType = 'everyone',
    this.selectedRecipients = const [],
    this.isAudioMessage = false,
    this.audioPath,
    this.voiceBytes,
    this.attachmentBytes,
    this.attachmentName,
    this.attachmentType,
    this.durationSeconds = 0,
  });
}

class MeetingReaction {
  final String id;
  final String emoji;
  final String senderName;

  MeetingReaction({
    required this.id,
    required this.emoji,
    required this.senderName,
  });
}
