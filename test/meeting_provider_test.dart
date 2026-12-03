import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:idmphi_app/providers/meeting_provider.dart';

void main() {
  group('MeetingProvider', () {
    test('creates unique meeting IDs with shareable Jitsi links', () {
      final provider = MeetingProvider();

      final first = provider.startInstantMeeting('Kikao cha kwanza', 'Amina');
      final second = provider.startInstantMeeting('Kikao cha pili', 'Juma');

      expect(
        first.id,
        matches(RegExp(r'^IDM-[A-HJ-NP-Z2-9]{6}-[A-HJ-NP-Z2-9]{6}$')),
      );
      expect(second.id, isNot(first.id));
      expect(
        first.joinUrl,
        'https://meet.ffmuc.net/${first.id}?lang=en#config.defaultLanguage="en"',
      );
      expect(provider.activeMeeting?.id, second.id);
    });

    test('builds English links for a configured Jitsi server', () async {
      final provider = MeetingProvider();
      final meeting = provider.startInstantMeeting('Kikao', 'Amina');

      await provider.setJitsiServerHost('meet.jitsi.si');

      expect(
        meeting.joinUrlForHost(provider.jitsiServerHost),
        'https://meet.jitsi.si/${meeting.id}?lang=en#config.defaultLanguage="en"',
      );
      expect(
        provider
            .joinMeeting(meeting.joinUrlForHost(provider.jitsiServerHost))
            .id,
        meeting.id,
      );
    });

    test('rejects unsafe Jitsi server host values', () async {
      final provider = MeetingProvider();

      await expectLater(
        provider.setJitsiServerHost('https://example.com/room'),
        throwsFormatException,
      );
    });

    test('joins a meeting from its shared URL', () {
      final provider = MeetingProvider();

      final meeting = provider.joinMeeting(
        'https://meet.jit.si/IDM-ABC234-DEF567?lang=en#config.defaultLanguage="en"',
      );

      expect(meeting.id, 'IDM-ABC234-DEF567');
      expect(provider.activeMeeting?.id, meeting.id);
    });

    test('joins from the shared invite URL and copied invite text', () {
      final provider = MeetingProvider();
      const meetingId = 'IDM-ABC234-DEF567';

      expect(
        provider.joinMeeting('https://idmphi.app/join/$meetingId').id,
        meetingId,
      );
      expect(
        provider
            .joinMeeting(
              'Meeting ID: $meetingId\nhttps://meet.jit.si/$meetingId',
            )
            .id,
        meetingId,
      );
    });

    test('uses the registered name for the local participant', () {
      final provider = MeetingProvider();

      provider.updateCurrentUserName('Amina Ally');

      expect(
        provider.participants
            .firstWhere((participant) => participant.id == selfParticipantId)
            .name,
        'Amina Ally (Wewe)',
      );
    });

    test('keeps the selected attachment payload in the chat message', () async {
      final provider = MeetingProvider();
      final bytes = Uint8List.fromList([1, 2, 3]);

      await provider.sendChatMessage(
        '📎 agenda.pdf',
        senderId: 'test-user',
        meetingId: 'IDM-ABC234-DEF567',
        senderName: 'Test User',
        attachmentBytes: bytes,
        attachmentName: 'agenda.pdf',
        attachmentType: 'file',
      );

      final message = provider.chatMessages.last;
      expect(message.attachmentBytes, bytes);
      expect(message.attachmentName, 'agenda.pdf');
      expect(message.attachmentType, 'file');
    });

    test(
      'retains the selected recipients on a local private chat message',
      () async {
        final provider = MeetingProvider();

        await provider.sendChatMessage(
          'Agenda draft',
          recipientType: 'private',
          selectedRecipients: const ['participant-1', 'participant-2'],
        );

        expect(provider.chatMessages.single.recipientType, 'private');
        expect(provider.chatMessages.single.selectedRecipients, [
          'participant-1',
          'participant-2',
        ]);
      },
    );

    test('requires recipients for private messages', () async {
      final provider = MeetingProvider();

      await expectLater(
        provider.sendChatMessage('Private note', recipientType: 'private'),
        throwsArgumentError,
      );
    });

    test('tracks hand-raise queue and pins remote participants', () {
      final provider = MeetingProvider();
      expect(provider.participants.single.id, selfParticipantId);
      provider.remoteParticipantJoined('r1', 'Amina');
      final remote = provider.participants.firstWhere((p) => p.id == 'r1');

      provider.toggleHandRaise();
      expect(provider.raisedHandQueue.single.id, selfParticipantId);
      provider.toggleHandRaise();
      expect(provider.raisedHandQueue, isEmpty);

      provider.pinInterpreter(remote);
      expect(provider.pinnedInterpreter?.id, 'r1');

      provider.remoteParticipantLeft('r1');
      expect(provider.participants.length, 1);
    });

    test('rejects links from a different meeting service', () {
      final provider = MeetingProvider();

      expect(
        () => provider.joinMeeting('https://example.com/meeting'),
        throwsFormatException,
      );
    });

    test('rejects meeting IDs embedded in untrusted or insecure URLs', () {
      final provider = MeetingProvider();
      const meetingId = 'IDM-ABC234-DEF567';

      expect(
        () => provider.joinMeeting('https://example.com/$meetingId'),
        throwsFormatException,
      );
      expect(
        () => provider.joinMeeting('http://meet.jit.si/$meetingId'),
        throwsFormatException,
      );
    });
  });
}
