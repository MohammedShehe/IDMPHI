import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:jitsi_meet_flutter_sdk/jitsi_meet_flutter_sdk.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/meeting_model.dart';
import '../providers/language_provider.dart';
import '../providers/meeting_provider.dart';

String getMeetingInviteLink(
  Meeting meeting, {
  String serverHost = defaultJitsiHost,
}) {
  return meeting.joinUrlForHost(serverHost);
}

Future<void> openLiveMeeting(
  BuildContext context,
  Meeting meeting, {
  String? displayName,
}) async {
  final meetingProvider = context.read<MeetingProvider>();
  final serverHost = meetingProvider.jitsiServerHost;
  final uri = Uri.parse(getMeetingInviteLink(meeting, serverHost: serverHost));
  final language = Provider.of<LanguageProvider>(context, listen: false);
  try {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      await JitsiMeet().join(
        JitsiMeetConferenceOptions(
          serverURL: 'https://$serverHost',
          room: meeting.id,
          configOverrides: {
            'subject': meeting.title,
            'defaultLanguage': 'en',
            'startWithAudioMuted': false,
            'startWithVideoMuted': false,
          },
          featureFlags: {
            'close-captions.enabled': true,
            'reactions.enabled': true,
            'android.screensharing.enabled': true,
          },
          userInfo: JitsiMeetUserInfo(
            displayName: displayName ?? language.t('Mgeni', 'Guest'),
          ),
        ),
        // Keeps the in-app participant list in step with the real call.
        JitsiMeetEventListener(
          participantJoined: (email, name, role, participantId) {
            if (participantId == null) return;
            meetingProvider.remoteParticipantJoined(
              participantId,
              name ?? email ?? '',
            );
          },
          participantLeft: (participantId) {
            if (participantId == null) return;
            meetingProvider.remoteParticipantLeft(participantId);
          },
          conferenceTerminated: (url, error) {
            meetingProvider.clearRemoteParticipants();
          },
        ),
      );
      return;
    }

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            language.t(
              'Imeshindikana kufungua mkutano kwenye kivinjari.',
              'Could not open the meeting in your browser.',
            ),
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  } catch (error) {
    debugPrint('Failed to open meeting: $error');
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          language.t(
            'Imeshindikana kufungua mkutano. Tafadhali jaribu tena.',
            'Could not open the meeting. Please try again.',
          ),
        ),
        backgroundColor: Colors.redAccent,
      ),
    );
  }
}

Future<void> copyMeetingInvite(BuildContext context, Meeting meeting) async {
  final serverHost = context.read<MeetingProvider>().jitsiServerHost;
  final link = getMeetingInviteLink(meeting, serverHost: serverHost);
  final language = Provider.of<LanguageProvider>(context, listen: false);
  final text =
      '''
📅 ${language.t('Mkutano jumuishi wa IDMPHI', 'IDMPHI inclusive meeting')}
📌 ${language.t('Kichwa', 'Title')}: ${meeting.title}
🆔 ${language.t('Kitambulisho cha mkutano', 'Meeting ID')}: ${meeting.id}
🕒 ${language.t('Muda', 'Time')}: ${meeting.startTime}
🌐 ${language.t('Jiunge kupitia kiungo', 'Join using this link')}: $link
''';

  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        language.t(
          'Kiungo na kitambulisho cha mkutano vimenakiliwa! (${meeting.id})',
          'Meeting link and ID copied! (${meeting.id})',
        ),
      ),
      backgroundColor: const Color(0xFF2E7D32),
    ),
  );
}
