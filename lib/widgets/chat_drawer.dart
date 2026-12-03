import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

import '../models/chat_message.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../providers/meeting_provider.dart';
import '../theme/app_theme.dart';
import '../services/local_voice_file_stub.dart'
    if (dart.library.io) '../services/local_voice_file_io.dart'
    if (dart.library.js_interop) '../services/local_voice_file_web.dart'
    as local_file;

class ChatDrawer extends StatefulWidget {
  const ChatDrawer({super.key});

  @override
  State<ChatDrawer> createState() => _ChatDrawerState();
}

class _ChatDrawerState extends State<ChatDrawer> {
  final _messageController = TextEditingController();
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();
  bool _isNote = false;
  bool _isRecording = false;
  bool _isPlaying = false;
  int _recordingSeconds = 0;
  Timer? _recordingTimer;
  String? _recordingMessageId;
  String? _playingMessageId;
  String? _activeBlobUrl;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _speed = 1;
  StreamSubscription<PlayerState>? _playerStateSubscription;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration?>? _durationSubscription;

  String _t(String sw, String en) => context.read<LanguageProvider>().t(sw, en);

  void _showFailure(String sw, String en, Object error) {
    debugPrint('Chat operation failed: $error');
    if (!mounted) return;
    _showError(_t(sw, en));
  }

  // ── Recipient selector state ──────────────────────────────────────────────
  String _recipientType = 'everyone'; // 'everyone' | 'private'
  List<String> _selectedRecipientIds = [];
  List<String> _selectedRecipientNames = [];

  @override
  void initState() {
    super.initState();
    _playerStateSubscription = _player.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() {
        _isPlaying = state.playing;
        if (state.processingState == ProcessingState.completed) {
          _position = _duration;
        }
      });
    });
    _positionSubscription = _player.positionStream.listen((position) {
      if (mounted) setState(() => _position = position);
    });
    _durationSubscription = _player.durationStream.listen((duration) {
      if (duration != null && mounted) {
        setState(() => _duration = duration);
      }
    });
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _messageController.dispose();
    _playerStateSubscription?.cancel();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _recorder.dispose();
    if (_activeBlobUrl != null) {
      local_file.revokeVoiceObjectUrl(_activeBlobUrl!);
    }
    _player.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    try {
      if (!await _recorder.hasPermission()) {
        _showError(
          _t(
            'Ruhusa ya kutumia maikrofoni haijatolewa.',
            'Microphone permission was not granted.',
          ),
        );
        return;
      }

      AudioEncoder encoder = kIsWeb ? AudioEncoder.opus : AudioEncoder.aacLc;
      String extension = kIsWeb ? 'webm' : 'm4a';
      if (!kIsWeb) {
        final isAacSupported = await _recorder.isEncoderSupported(
          AudioEncoder.aacLc,
        );
        if (!isAacSupported) {
          final isOpusSupported = await _recorder.isEncoderSupported(
            AudioEncoder.opus,
          );
          if (isOpusSupported) {
            encoder = AudioEncoder.opus;
            extension = 'opus';
          } else {
            encoder = AudioEncoder.wav;
            extension = 'wav';
          }
        }
      }

      final messageId = const Uuid().v4();
      final path = kIsWeb
          ? '$messageId.$extension'
          : await local_file.voiceNotePath('$messageId.$extension');
      await _recorder.start(
        RecordConfig(
          encoder: encoder,
          bitRate: 32000,
          sampleRate: 24000,
          numChannels: 1,
        ),
        path: path,
      );
      if (!mounted) return;
      setState(() {
        _isRecording = true;
        _recordingSeconds = 0;
        _recordingMessageId = messageId;
      });
      _recordingTimer?.cancel();
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordingSeconds++);
      });
    } catch (error) {
      _showFailure(
        'Imeshindikana kuanza kurekodi sauti. Jaribu tena.',
        'Could not start audio recording. Please try again.',
        error,
      );
    }
  }

  Future<void> _stopAndSendRecording(MeetingProvider meetingProvider) async {
    _recordingTimer?.cancel();
    if (!_hasRecipients()) return;
    final user = context.read<AuthProvider>().currentUser;
    final meetingId = meetingProvider.activeMeeting?.id;
    try {
      var path = await _recorder.stop();
      if (path == null || path.isEmpty) {
        throw StateError('Sauti haikuhifadhiwa.');
      }
      Uint8List? voiceBytes;
      if (kIsWeb) {
        voiceBytes = await local_file.readRecordedAudio(path);
        local_file.revokeVoiceObjectUrl(path);
        path = null;
      } else {
        try {
          voiceBytes = await local_file.readRecordedAudio(path);
        } catch (_) {}
      }
      final messageId = _recordingMessageId;
      if (meetingId == null || messageId == null) {
        throw StateError('Mkutano au ujumbe wa sauti haupatikani.');
      }
      final duration = _recordingSeconds;
      await meetingProvider.sendChatMessage(
        '🎤 Ujumbe wa sauti • ${_formatSeconds(duration)}',
        senderId: user.id,
        meetingId: meetingId,
        senderName: user.name,
        messageId: messageId,
        isNote: _isNote,
        isAudioMessage: true,
        audioPath: path,
        voiceBytes: voiceBytes,
        durationSeconds: duration,
        recipientType: _recipientType,
        selectedRecipients: List.from(_selectedRecipientIds),
      );
    } catch (error) {
      _showFailure(
        'Imeshindikana kutuma ujumbe wa sauti.',
        'Could not send the voice message.',
        error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isRecording = false;
          _recordingMessageId = null;
        });
        _resetRecipient();
      }
    }
  }

  Future<void> _sendText(MeetingProvider meetingProvider) async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    if (!_hasRecipients()) return;
    final user = context.read<AuthProvider>().currentUser;
    final meetingId = meetingProvider.activeMeeting?.id;
    if (meetingId == null) {
      _showError(_t('Mkutano haupatikani.', 'Meeting is unavailable.'));
      return;
    }
    try {
      await meetingProvider.sendChatMessage(
        text,
        senderId: user.id,
        meetingId: meetingId,
        senderName: user.name,
        isNote: _isNote,
        recipientType: _recipientType,
        selectedRecipients: List.from(_selectedRecipientIds),
      );
      _messageController.clear();
      _resetRecipient();
    } catch (error) {
      _showFailure(
        'Ujumbe haukutumwa. Jaribu tena.',
        'Message was not sent. Please try again.',
        error,
      );
    }
  }

  Future<void> _pickAndSendFile(
    MeetingProvider meetingProvider,
    FileType type,
  ) async {
    if (!_hasRecipients()) return;
    final user = context.read<AuthProvider>().currentUser;
    final meetingId = meetingProvider.activeMeeting?.id;
    try {
      final result = await FilePicker.pickFiles(type: type);
      if (result.isEmpty) return;
      if (!mounted) return;
      final file = result.first;
      final bytes = await file.xFile.readAsBytes();
      if (bytes.length > 50 * 1024 * 1024) {
        throw StateError('Faili limezidi ukubwa wa juu wa 50 MB.');
      }
      if (meetingId == null) {
        throw StateError('Mkutano haupatikani.');
      }
      final extension = (file.extension ?? '').toLowerCase();
      final category = switch (extension) {
        'jpg' || 'jpeg' || 'png' || 'gif' || 'webp' => 'image',
        'mp4' || 'mkv' || 'mov' || 'webm' => 'video',
        'mp3' || 'wav' || 'm4a' || 'aac' || 'ogg' => 'audio',
        _ => 'file',
      };
      await meetingProvider.sendChatMessage(
        '📎 ${file.name}',
        senderId: user.id,
        meetingId: meetingId,
        senderName: user.name,
        attachmentBytes: bytes,
        attachmentName: file.name,
        attachmentType: category,
        recipientType: _recipientType,
        selectedRecipients: List.from(_selectedRecipientIds),
      );
      _resetRecipient();
    } catch (error) {
      _showFailure(
        'Imeshindikana kutuma faili.',
        'Could not send the file.',
        error,
      );
    }
  }

  Future<void> _playVoice(ChatMessage message) async {
    if (_playingMessageId == message.id && _isPlaying) {
      await _player.pause();
      return;
    }
    try {
      if (_playingMessageId == message.id &&
          _player.processingState != ProcessingState.completed &&
          _position > Duration.zero) {
        await _player.play();
        return;
      }
      final path = message.audioPath;
      final voiceBytes = message.voiceBytes;

      if ((voiceBytes == null || voiceBytes.isEmpty) &&
          (path == null || path.isEmpty)) {
        throw StateError('Faili la sauti halipo kwenye kifaa hiki.');
      }
      await _player.stop();
      if (_activeBlobUrl != null) {
        local_file.revokeVoiceObjectUrl(_activeBlobUrl!);
        _activeBlobUrl = null;
      }
      if (mounted) {
        setState(() {
          _playingMessageId = message.id;
          _position = Duration.zero;
          _duration = Duration.zero;
        });
      }
      if (kIsWeb) {
        if (voiceBytes != null && voiceBytes.isNotEmpty) {
          _activeBlobUrl = local_file.createVoiceObjectUrl(voiceBytes);
          await _player.setUrl(_activeBlobUrl!);
        } else if (path != null && path.isNotEmpty) {
          await _player.setUrl(path);
        }
      } else {
        if (path != null &&
            path.isNotEmpty &&
            await local_file.voiceFileExists(path)) {
          await _player.setFilePath(path);
        } else if (voiceBytes != null && voiceBytes.isNotEmpty) {
          final restoredPath = await local_file.saveVoiceFile(
            '${message.id}.m4a',
            voiceBytes,
          );
          await _player.setFilePath(restoredPath);
        } else {
          throw StateError('Faili la sauti halikupatikana kwenye kifaa hiki.');
        }
      }
      await _player.setSpeed(_speed);
      unawaited(_play());
    } catch (error) {
      _showFailure(
        'Imeshindikana kucheza sauti.',
        'Could not play audio.',
        error,
      );
    }
  }

  Future<void> _play() async {
    try {
      await _player.play();
    } catch (error) {
      _showFailure(
        'Imeshindikana kucheza sauti.',
        'Could not play audio.',
        error,
      );
    }
  }

  Future<void> _deleteMessage(
    MeetingProvider provider,
    ChatMessage message,
  ) async {
    try {
      if (_playingMessageId == message.id) {
        await _player.stop();
        if (_activeBlobUrl != null) {
          local_file.revokeVoiceObjectUrl(_activeBlobUrl!);
          _activeBlobUrl = null;
        }
      }
      await provider.deleteChatMessage(message.id);
    } catch (error) {
      _showFailure(
        'Imeshindikana kufuta ujumbe.',
        'Could not delete the message.',
        error,
      );
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  bool _hasRecipients() {
    if (_recipientType != 'private' || _selectedRecipientIds.isNotEmpty) {
      return true;
    }
    _showError(
      _t(
        'Chagua angalau mshiriki mmoja kwa ujumbe wa faragha.',
        'Choose at least one participant for a private message.',
      ),
    );
    return false;
  }

  /// Resets recipient selection back to "everyone" after a message is sent.
  void _resetRecipient() {
    setState(() {
      _recipientType = 'everyone';
      _selectedRecipientIds = [];
      _selectedRecipientNames = [];
    });
  }

  /// Opens a bottom sheet so the user can choose who receives the message.
  Future<void> _openRecipientSheet(MeetingProvider meetingProvider) async {
    final authUser = context.read<AuthProvider>().currentUser;
    final language = context.read<LanguageProvider>();
    final participants = meetingProvider.participants
        .where((p) => p.id != authUser.id)
        .toList();

    // Work on local copies so we can cancel.
    String tempType = _recipientType;
    final tempIds = List<String>.from(_selectedRecipientIds);
    final tempNames = List<String>.from(_selectedRecipientNames);

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.people, color: AppColors.teal),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          language.t('Tuma kwa nani?', 'Send to whom?'),
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          // Apply selection
                          setState(() {
                            _recipientType = tempType;
                            _selectedRecipientIds = List.from(tempIds);
                            _selectedRecipientNames = List.from(tempNames);
                          });
                          Navigator.pop(ctx);
                        },
                        child: Text(
                          language.t('Thibitisha', 'Apply'),
                          style: const TextStyle(color: AppColors.navy),
                        ),
                      ),
                    ],
                  ),
                  const Divider(),
                  RadioGroup<String>(
                    groupValue: tempType,
                    onChanged: (value) {
                      if (value == null) return;
                      setModal(() {
                        tempType = value;
                        if (value == 'everyone') {
                          tempIds.clear();
                          tempNames.clear();
                        }
                      });
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Radio<String>(
                            value: 'everyone',
                            activeColor: AppColors.teal,
                          ),
                          title: Row(
                            children: [
                              const Icon(
                                Icons.public,
                                color: AppColors.muted,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                language.t('🌐 Kwa wote', '🌐 Everyone'),
                                style: const TextStyle(color: AppColors.ink),
                              ),
                            ],
                          ),
                          onTap: () => setModal(() {
                            tempType = 'everyone';
                            tempIds.clear();
                            tempNames.clear();
                          }),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Radio<String>(
                            value: 'private',
                            activeColor: AppColors.teal,
                          ),
                          title: Row(
                            children: [
                              const Icon(
                                Icons.lock,
                                color: AppColors.muted,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                language.t(
                                  '🔒 Faragha – Chagua washiriki',
                                  '🔒 Private – choose participants',
                                ),
                                style: const TextStyle(color: AppColors.ink),
                              ),
                            ],
                          ),
                          onTap: () => setModal(() => tempType = 'private'),
                        ),
                      ],
                    ),
                  ),
                  if (tempType == 'private') ...[
                    Padding(
                      padding: const EdgeInsets.only(left: 16, bottom: 4),
                      child: Text(
                        language.t(
                          'Washiriki wa mkutano:',
                          'Meeting participants:',
                        ),
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    if (participants.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: Text(
                          language.t(
                            'Hakuna washiriki wengine bado.',
                            'No other participants yet.',
                          ),
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      )
                    else
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 240),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: participants.length,
                          itemBuilder: (_, i) {
                            final p = participants[i];
                            final selected = tempIds.contains(p.id);
                            return CheckboxListTile(
                              value: selected,
                              activeColor: AppColors.teal,
                              checkColor: Colors.white,
                              title: Text(
                                p.name,
                                style: const TextStyle(color: AppColors.ink),
                              ),
                              subtitle: Text(
                                p.role.name,
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 11,
                                ),
                              ),
                              onChanged: (checked) {
                                setModal(() {
                                  if (checked == true) {
                                    if (!tempIds.contains(p.id)) {
                                      tempIds.add(p.id);
                                      tempNames.add(p.name);
                                    }
                                  } else {
                                    tempIds.remove(p.id);
                                    tempNames.remove(p.name);
                                  }
                                });
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatSeconds(int seconds) =>
      '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

  String _formatDuration(Duration duration) =>
      _formatSeconds(duration.inSeconds);

  String _displayTimestamp(String timestamp) {
    try {
      final dt = DateTime.parse(timestamp);
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return timestamp;
    }
  }

  /// Builds the "Kwa:" bar that shows the current recipient selection.
  Widget _buildRecipientBar(MeetingProvider meetingProvider) {
    final language = context.read<LanguageProvider>();
    final isEveryone = _recipientType == 'everyone';
    final label = isEveryone
        ? language.t('🌐 Kwa wote', '🌐 Everyone')
        : _selectedRecipientNames.isEmpty
        ? language.t('🔒 Chagua mpokeaji...', '🔒 Choose recipients...')
        : '🔒 ${_selectedRecipientNames.join(', ')}';

    return GestureDetector(
      onTap: () => _openRecipientSheet(meetingProvider),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isEveryone
                ? Colors.transparent
                : AppColors.teal.withValues(alpha: 0.6),
          ),
        ),
        child: Row(
          children: [
            Icon(
              isEveryone ? Icons.public : Icons.lock,
              size: 15,
              color: isEveryone ? AppColors.muted : AppColors.teal,
            ),
            const SizedBox(width: 6),
            Text(
              '${language.t('Kwa:', 'To:')} ',
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isEveryone ? AppColors.ink : AppColors.teal,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Icon(Icons.arrow_drop_down, color: AppColors.muted, size: 18),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meetingProvider = context.watch<MeetingProvider>();
    final language = context.watch<LanguageProvider>();
    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.chat, color: AppColors.teal),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  language.t('Chat ya kifaa hiki', 'Local device chat'),
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                tooltip: language.t('Funga chat', 'Close chat'),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: AppColors.ink),
              ),
            ],
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              language.t(
                'Chat hii huhifadhi ujumbe kwenye kifaa hiki pekee; haiwasilishi kwa washiriki wengine.',
                'This chat stores messages on this device only; it does not deliver them to other participants.',
              ),
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                height: 1.35,
              ),
            ),
          ),
          if (meetingProvider.chatError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                language.t(
                  'Chat haipatikani kwa sasa. Jaribu tena.',
                  'Chat is currently unavailable. Please try again.',
                ),
                style: const TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ),
          Expanded(
            child: meetingProvider.chatMessages.isEmpty
                ? Center(
                    child: Text(
                      language.t(
                        'Ujumbe wa mkutano utaonekana hapa.',
                        'Meeting messages will appear here.',
                      ),
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  )
                : ListView.builder(
                    itemCount: meetingProvider.chatMessages.length,
                    itemBuilder: (context, index) {
                      final message = meetingProvider.chatMessages[index];
                      return _messageBubble(meetingProvider, message);
                    },
                  ),
          ),
          const SizedBox(height: 8),
          // ── Recipient selector row ──────────────────────────────────────
          _buildRecipientBar(meetingProvider),
          const SizedBox(height: 4),
          // ── Input / action row ──────────────────────────────────────────
          Row(
            children: [
              PopupMenuButton<FileType>(
                tooltip: language.t('Tuma faili', 'Send a file'),
                icon: const Icon(Icons.attach_file, color: AppColors.teal),
                onSelected: (type) => _pickAndSendFile(meetingProvider, type),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: FileType.any,
                    child: Text(
                      language.t('Nyaraka au faili', 'Documents or files'),
                    ),
                  ),
                  PopupMenuItem(
                    value: FileType.image,
                    child: Text(language.t('Picha', 'Images')),
                  ),
                  PopupMenuItem(
                    value: FileType.video,
                    child: Text(language.t('Video', 'Video')),
                  ),
                  PopupMenuItem(
                    value: FileType.audio,
                    child: Text(language.t('Sauti', 'Audio')),
                  ),
                ],
              ),
              IconButton(
                tooltip: _isNote
                    ? language.t('Badili kuwa ujumbe', 'Change to message')
                    : language.t('Tuma kama dokezo', 'Send as a note'),
                onPressed: () => setState(() => _isNote = !_isNote),
                icon: Icon(
                  Icons.note_alt,
                  color: _isNote ? AppColors.teal : AppColors.muted,
                ),
              ),
              Expanded(
                child: _isRecording
                    ? Text(
                        language.t(
                          'Inarekodi ${_formatSeconds(_recordingSeconds)}',
                          'Recording ${_formatSeconds(_recordingSeconds)}',
                        ),
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : TextField(
                        controller: _messageController,
                        style: const TextStyle(color: AppColors.ink),
                        decoration: InputDecoration(
                          hintText: language.t(
                            'Andika ujumbe...',
                            'Type a message...',
                          ),
                          hintStyle: const TextStyle(color: AppColors.muted),
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        onSubmitted: (_) => _sendText(meetingProvider),
                      ),
              ),
              IconButton(
                tooltip: _isRecording
                    ? language.t('Simamisha na tuma', 'Stop and send')
                    : language.t('Rekodi sauti', 'Record audio'),
                onPressed: () => _isRecording
                    ? _stopAndSendRecording(meetingProvider)
                    : _startRecording(),
                icon: Icon(
                  _isRecording ? Icons.stop_circle : Icons.mic,
                  color: _isRecording ? AppColors.danger : AppColors.navy,
                ),
              ),
              IconButton(
                tooltip: language.t('Tuma ujumbe', 'Send message'),
                onPressed: () => _sendText(meetingProvider),
                icon: const Icon(Icons.send, color: AppColors.teal),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _messageBubble(MeetingProvider provider, ChatMessage message) {
    final language = context.read<LanguageProvider>();
    final isCurrentAudio = _playingMessageId == message.id;
    final duration = isCurrentAudio
        ? _duration
        : Duration(seconds: message.durationSeconds);
    final position = isCurrentAudio ? _position : Duration.zero;
    final progress = duration.inMilliseconds == 0
        ? 0.0
        : (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
    return Card(
      color: message.isNote ? const Color(0xFFEAF4EF) : AppColors.background,
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${message.senderName}  •  ${_displayTimestamp(message.timestamp)}',
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                // ── Private badge ─────────────────────────────────────────
                if (message.recipientType == 'private')
                  Container(
                    margin: const EdgeInsets.only(right: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.teal.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.teal.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.lock, size: 10, color: AppColors.teal),
                        const SizedBox(width: 3),
                        Text(
                          language.t('Faragha', 'Private'),
                          style: const TextStyle(
                            color: AppColors.teal,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: AppColors.muted),
                  onSelected: (_) => _deleteMessage(provider, message),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'local',
                      child: Text(
                        language.t(
                          'Futa kwenye kifaa hiki',
                          'Delete from this device',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (message.isAudioMessage)
              Row(
                children: [
                  IconButton(
                    onPressed: () => _playVoice(message),
                    icon: Icon(
                      isCurrentAudio && _isPlaying
                          ? Icons.pause_circle
                          : Icons.play_circle,
                      color: AppColors.teal,
                      size: 34,
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      value: progress,
                      onChanged: duration.inMilliseconds == 0
                          ? null
                          : (value) => _player.seek(
                              Duration(
                                milliseconds: (duration.inMilliseconds * value)
                                    .round(),
                              ),
                            ),
                      activeColor: AppColors.teal,
                    ),
                  ),
                  PopupMenuButton<double>(
                    tooltip: language.t('Kasi ya kucheza', 'Playback speed'),
                    onSelected: (speed) async {
                      setState(() => _speed = speed);
                      await _player.setSpeed(speed);
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 1, child: Text('1x')),
                      PopupMenuItem(value: 1.5, child: Text('1.5x')),
                      PopupMenuItem(value: 2, child: Text('2x')),
                    ],
                    child: Text(
                      '${_speed}x',
                      style: const TextStyle(color: AppColors.ink),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_formatDuration(position)} / ${_formatDuration(duration)}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                    ),
                  ),
                ],
              )
            else if (message.attachmentName != null)
              _attachment(message)
            else
              Text(
                message.message,
                style: const TextStyle(color: AppColors.ink, fontSize: 13),
              ),
          ],
        ),
      ),
    );
  }

  Widget _attachment(ChatMessage message) {
    final language = context.read<LanguageProvider>();
    final bytes = message.attachmentBytes;
    if (bytes == null) {
      return ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: Icon(
          message.attachmentType == 'video'
              ? Icons.videocam
              : message.attachmentType == 'image'
              ? Icons.image
              : Icons.insert_drive_file,
          color: AppColors.teal,
        ),
        title: Text(
          message.attachmentName ?? language.t('Faili', 'File'),
          style: const TextStyle(color: AppColors.ink),
        ),
        subtitle: Text(
          language.t(
            'Faili haipatikani kwenye hifadhi ya kifaa hiki.',
            'File is unavailable in this device storage.',
          ),
          style: const TextStyle(color: AppColors.muted, fontSize: 11),
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.teal.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (message.attachmentType == 'image')
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.memory(
                bytes,
                height: 170,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.attach_file, color: AppColors.teal),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message.attachmentName ?? language.t('Faili', 'File'),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.ink),
                ),
              ),
              Text(
                '${(bytes.length / 1024).toStringAsFixed(1)} KB',
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
