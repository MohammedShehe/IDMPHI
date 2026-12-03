// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../providers/meeting_provider.dart';
import '../models/sign_language_type.dart';
import '../theme/app_theme.dart';
import '../utils/meeting_invite.dart';
import '../widgets/interpreter_window.dart';
import '../widgets/live_caption_overlay.dart';
import '../widgets/video_tile.dart';
import '../widgets/meeting_control_bar.dart';
import '../widgets/quick_sign_sheet.dart';
import '../widgets/chat_drawer.dart';
import '../widgets/participants_dialog.dart';
import '../widgets/reactions_bar.dart';
import '../widgets/meeting_info_dialog.dart';
import '../widgets/meeting_transcript_dialog.dart';
import '../widgets/screen_share_view.dart';

class MeetingRoomScreen extends StatefulWidget {
  const MeetingRoomScreen({super.key});

  @override
  State<MeetingRoomScreen> createState() => _MeetingRoomScreenState();
}

class _MeetingRoomScreenState extends State<MeetingRoomScreen> {
  bool _hasJoined = false;
  bool _isGridView = false;

  String _t(BuildContext context, String sw, String en) =>
      context.read<LanguageProvider>().t(sw, en);

  Future<void> _leaveMeeting() async {
    final provider = Provider.of<MeetingProvider>(context, listen: false);
    final navigator = Navigator.of(context);
    try {
      await provider.closeMeetingChat();
    } catch (error) {
      debugPrint('Could not close the meeting chat: $error');
    }
    provider.leaveMeeting();
    if (!mounted) return;
    // Return to wherever the user came from (home or interpreter portal);
    // fall back to home if this screen was opened directly.
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed('/home');
    }
  }

  /// Handles the system/gesture back button and the app bar arrow.
  Future<void> _handleBack() async {
    if (!_hasJoined) {
      await _leaveMeeting();
      return;
    }
    final language = context.read<LanguageProvider>();
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(language.t('Ondoka kwenye mkutano?', 'Leave the meeting?')),
        content: Text(
          language.t(
            'Utarudi kwenye skrini ya awali. Chat na manukuu yaliyohifadhiwa yatabaki kwenye kifaa hiki.',
            'You will return to the previous screen. Saved chat and captions stay on this device.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(language.t('Baki', 'Stay')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(language.t('Ondoka', 'Leave')),
          ),
        ],
      ),
    );
    if (leave == true && mounted) await _leaveMeeting();
  }

  Future<void> _joinChat() async {
    final provider = context.read<MeetingProvider>();
    final meeting = provider.activeMeeting;
    if (meeting == null) return;
    final user = context.read<AuthProvider>().currentUser;
    try {
      await provider.openMeetingChat(meeting: meeting, displayName: user.name);
      if (mounted) setState(() => _hasJoined = true);
    } catch (error) {
      debugPrint('Failed to open meeting chat: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t(
                context,
                'Imeshindikana kufungua chat ya mkutano. Jaribu tena.',
                'Could not open meeting chat. Please try again.',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: _buildScreen(context),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final meetingProv = Provider.of<MeetingProvider>(context);
    final meeting = meetingProv.activeMeeting;
    final language = context.watch<LanguageProvider>();

    // 1. Lobby / Pre-join Screen
    if (!_hasJoined) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(
            language.t('Chumba cha mkutano', 'Meeting room'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.bold,
            ),
          ),
          leading: IconButton(
            tooltip: language.t('Rudi', 'Back'),
            icon: const Icon(Icons.arrow_back),
            onPressed: _handleBack,
          ),
          actions: [
            if (meeting != null)
              IconButton(
                tooltip: language.t(
                  'Taarifa za mkutano na usalama',
                  'Meeting and security information',
                ),
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.transparent,
                    builder: (context) => const MeetingInfoDialog(),
                  );
                },
                icon: const Icon(Icons.shield_outlined),
              ),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Icon(
                            Icons.video_call_outlined,
                            color: AppColors.teal,
                            size: 64,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            meeting?.title ??
                                language.t(
                                  'Mkutano jumuishi',
                                  'Inclusive meeting',
                                ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 28),
                          if (meeting != null)
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: const BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.all(
                                  Radius.circular(16),
                                ),
                                border: Border.fromBorderSide(
                                  BorderSide(
                                    color: AppColors.border,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    language.t(
                                      'Kitambulisho cha mkutano',
                                      'Meeting ID',
                                    ),
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  SelectableText(
                                    meeting.id,
                                    style: const TextStyle(
                                      color: AppColors.navy,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const Divider(height: 24),
                                  Text(
                                    language.t(
                                      'Kiungo cha kujiunga',
                                      'Meeting link',
                                    ),
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  SelectableText(
                                    getMeetingInviteLink(
                                      meeting,
                                      serverHost: meetingProv.jitsiServerHost,
                                    ),
                                    style: const TextStyle(
                                      color: AppColors.teal,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  OutlinedButton(
                                    onPressed: () =>
                                        copyMeetingInvite(context, meeting),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.navy,
                                      side: const BorderSide(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.copy, size: 16),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            language.t(
                                              'Nakili mwaliko kamili',
                                              'Copy full invitation',
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 20),
                          Text(
                            language.t(
                              'Mkutano wa sauti na video utafunguka kupitia Jitsi. '
                                  'Kwenye kompyuta na Web utatumia kivinjari; kwenye simu utatumia app. '
                                  'Manukuu ya maikrofoni ya kifaa yanapatikana kwenye paneli ya transcript, '
                                  'lakini hayasikii sauti ya washiriki wa Jitsi.',
                              'On desktop and Web, the meeting opens in a browser; on mobile, it opens in the app. '
                                  'This-device microphone captions are available in the transcript panel, '
                                  'but they do not capture Jitsi participant audio.',
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: meeting == null
                                ? null
                                : () => openLiveMeeting(
                                    context,
                                    meeting,
                                    displayName: context
                                        .read<AuthProvider>()
                                        .currentUser
                                        .name,
                                  ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.navy,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.video_call, size: 24),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    language.t(
                                      'Jiunge kwenye mkutano wa sauti/video',
                                      'Join audio/video meeting',
                                    ),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (meeting != null) ...[
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: _joinChat,
                              icon: const Icon(Icons.chat, size: 16),
                              label: Text(
                                language.t(
                                  'Fungua chat ya ndani (bila mkutano hai)',
                                  'Open local chat (without a live call)',
                                ),
                                style: const TextStyle(color: AppColors.navy),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _leaveMeeting,
                            child: Text(
                              language.t('Ondoka', 'Leave'),
                              style: const TextStyle(color: AppColors.danger),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // 2. Local tools panel; live media runs in Jitsi.
    final screenSize = MediaQuery.sizeOf(context);
    final screenWidth = screenSize.width;
    final crossAxisCount = screenWidth > 900 ? 4 : (screenWidth > 600 ? 3 : 2);
    final useCompactLayout = screenSize.height < 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // Top Header Bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back,
                          color: AppColors.ink,
                        ),
                        tooltip: language.t('Rudi', 'Back'),
                        onPressed: _handleBack,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              meeting?.title ??
                                  language.t(
                                    'Mkutano jumuishi wa IDMPHI',
                                    'IDMPHI inclusive meeting',
                                  ),
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              maxLines: 1,
                            ),
                            Text(
                              language.t(
                                'Paneli ya mkutano • ID: ${meeting?.id ?? "—"}',
                                'Meeting panel • ID: ${meeting?.id ?? "—"}',
                              ),
                              style: const TextStyle(
                                color: AppColors.teal,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.closed_caption,
                          color: AppColors.teal,
                          size: 22,
                        ),
                        tooltip: language.t(
                          'Manukuu ya mkutano',
                          'Meeting transcript',
                        ),
                        onPressed: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) =>
                                const MeetingTranscriptDialog(),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.shield,
                          color: AppColors.teal,
                          size: 22,
                        ),
                        tooltip: language.t(
                          'Taarifa za mkutano na usalama',
                          'Meeting and security information',
                        ),
                        onPressed: () {
                          showModalBottomSheet(
                            context: context,
                            backgroundColor: Colors.transparent,
                            builder: (context) => const MeetingInfoDialog(),
                          );
                        },
                      ),
                      IconButton(
                        icon: Icon(
                          _isGridView ? Icons.view_agenda : Icons.grid_view,
                          color: AppColors.navy,
                        ),
                        onPressed: () =>
                            setState(() => _isGridView = !_isGridView),
                        tooltip: language.t(
                          'Badilisha mwonekano wa video',
                          'Change video layout',
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 2,
                  ),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF4F3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    language.t(
                      'Sauti na video ziko kwenye Jitsi; paneli hii ina chat, manukuu, '
                          'alama za TSL na orodha ya washiriki.',
                      'Audio and video run in Jitsi; this panel has chat, captions, '
                          'TSL signs and the participant list.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 11,
                      height: 1.25,
                    ),
                  ),
                ),
                // Jitsi media is separate; these tiles are a local preview only.
                Expanded(
                  child: meetingProv.isScreenSharing
                      ? ScreenShareView(
                          contentType:
                              meetingProv.activeSharedContentType ??
                              language.t('Skrini', 'Screen'),
                          contentTitle:
                              meetingProv.activeSharedContentTitle ??
                              language.t('Uwasilishaji', 'Presentation'),
                          fileBytes: meetingProv.sharedFileBytes,
                          fileName: meetingProv.sharedFileName,
                          onStopShare: () => meetingProv.stopSharing(),
                        )
                      : (_isGridView || useCompactLayout)
                      ? GridView.builder(
                          padding: const EdgeInsets.all(4),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                childAspectRatio: 1.2,
                              ),
                          itemCount: meetingProv.participants.length,
                          itemBuilder: (context, index) {
                            final p = meetingProv.participants[index];
                            return VideoTile(
                              participant: p,
                              onTap: () => meetingProv.pinInterpreter(p),
                            );
                          },
                        )
                      : Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  language.t(
                                    'Wazungumzaji wengine',
                                    'Other speakers',
                                  ),
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GridView.builder(
                                padding: const EdgeInsets.all(4),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: crossAxisCount,
                                      childAspectRatio: 1.3,
                                    ),
                                itemCount: meetingProv.participants
                                    .where((p) => !p.isPinnedInterpreter)
                                    .length,
                                itemBuilder: (context, index) {
                                  final p = meetingProv.participants
                                      .where((p) => !p.isPinnedInterpreter)
                                      .toList()[index];
                                  return VideoTile(
                                    participant: p,
                                    onTap: () => meetingProv.pinInterpreter(p),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                ),
                // Live Speech-to-Text Subtitles Overlay Banner (Real-time for any speaker)
                if (meetingProv.isCaptionEnabled)
                  LiveCaptionOverlay(
                    captions: meetingProv.liveCaptions,
                    draft: meetingProv.liveCaptionDraft,
                  ),
                const SizedBox(height: 80),
              ],
            ),
            Positioned.fill(
              child: InterpreterWindow(
                interpreter: meetingProv.pinnedInterpreter,
                selectedSignLanguage: meetingProv.selectedSignLanguage,
              ),
            ),
            // Floating Active Reactions Overlay
            Positioned(
              top: 70,
              right: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: meetingProv.activeReactions.map((reaction) {
                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.navy,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.teal),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          reaction.emoji,
                          style: const TextStyle(fontSize: 22),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          reaction.senderName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            // Bottom Accessible Zoom-Like Control Bar
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: MeetingControlBar(
                isMicOn: meetingProv.isMicOn,
                isVideoOn: meetingProv.isVideoOn,
                isHandRaised: meetingProv.isHandRaised,
                isCaptionEnabled: meetingProv.isCaptionEnabled,
                selectedSignLanguage: meetingProv.selectedSignLanguage,
                onMicToggle: meetingProv.toggleMic,
                onVideoToggle: meetingProv.toggleVideo,
                onHandRaiseToggle: meetingProv.toggleHandRaise,
                onCaptionToggle: meetingProv.toggleCaptions,
                onSignLanguageClick: () {
                  final next =
                      meetingProv.selectedSignLanguage == SignLanguageType.tsl
                      ? SignLanguageType.isl
                      : SignLanguageType.tsl;
                  meetingProv.selectSignLanguage(next);
                },
                onQuickSignClick: () {
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.transparent,
                    builder: (context) => QuickSignSheet(
                      onSignSelected: (quickSign) {
                        meetingProv.sendQuickSign(quickSign.tslGloss);
                      },
                    ),
                  );
                },
                onChatClick: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => const ChatDrawer(),
                  );
                },
                onParticipantsClick: () {
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.transparent,
                    builder: (context) => const ParticipantsDialog(),
                  );
                },
                onReactionsClick: () {
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.transparent,
                    builder: (context) => const ReactionsBar(),
                  );
                },
                onScreenShareClick: () {
                  if (meeting == null) return;
                  openLiveMeeting(
                    context,
                    meeting,
                    displayName: context.read<AuthProvider>().currentUser.name,
                  );
                },
                onLeaveClick: _leaveMeeting,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
