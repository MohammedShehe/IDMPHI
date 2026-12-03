// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/sign_language_type.dart';
import '../providers/language_provider.dart';
import '../providers/meeting_provider.dart';
import '../theme/app_theme.dart';
import '../utils/meeting_invite.dart';

class ParticipantsDialog extends StatelessWidget {
  const ParticipantsDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final meeting = context.watch<MeetingProvider>();
    final language = context.watch<LanguageProvider>();
    final participants = meeting.participants;

    return SafeArea(
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: FractionallySizedBox(
          heightFactor: 0.88,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.people_outline, color: AppColors.teal),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${language.t('Washiriki', 'Participants')} '
                        '(${participants.length})',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    IconButton(
                      tooltip: language.t('Funga', 'Close'),
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 8),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.info_outline,
                                color: AppColors.teal,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  language.t(
                                    'Orodha hii ni ya ndani tu na haisawazishwi na washiriki wa Jitsi. '
                                        'Udhibiti wa waiting room, kunyamazisha wote na kufunga mkutano '
                                        'haujaunganishwa kwenye seva.',
                                    'This is a local-only list and is not synced with Jitsi participants. '
                                        'Waiting room, mute-all, and meeting-lock controls are not connected '
                                        'to a meeting server.',
                                  ),
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        language.t('Vitendo vya mwenyeji', 'Host actions'),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _unavailableAction(
                            language.t('Waiting room', 'Waiting room'),
                            Icons.meeting_room_outlined,
                          ),
                          _unavailableAction(
                            language.t('Nyamazisha wote', 'Mute all'),
                            Icons.mic_off_outlined,
                          ),
                          _unavailableAction(
                            language.t('Funga mkutano', 'Lock meeting'),
                            Icons.lock_outline,
                          ),
                          _unavailableAction(
                            language.t('Kura na maswali', 'Polls and Q&A'),
                            Icons.how_to_vote_outlined,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (meeting.activeMeeting != null)
                        OutlinedButton.icon(
                          onPressed: () => copyMeetingInvite(
                            context,
                            meeting.activeMeeting!,
                          ),
                          icon: const Icon(Icons.copy_outlined),
                          label: Text(
                            language.t('Nakili mwaliko', 'Copy invitation'),
                          ),
                        ),
                      if (meeting.raisedHandQueue.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.back_hand_outlined,
                              size: 18,
                              color: AppColors.gold,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${language.t('Foleni ya mikono (ndani ya app)', 'Hand-raise queue (local only)')}: '
                                '${meeting.raisedHandQueue.map((participant) => participant.name).join(', ')}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const Divider(height: 20),
                      if (participants.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            language.t(
                              'Washiriki hawapatikani kwenye paneli hii.',
                              'No participants are available in this panel.',
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.muted),
                          ),
                        )
                      else
                        ...participants.map((participant) {
                          final isPinned = participant.isPinnedInterpreter;
                          final roleName =
                              participant.role == UserRole.interpreter
                              ? participant.signLanguageType.localizedLabel(
                                  language.isSwahili,
                                )
                              : participant.role.localizedLabel(
                                  language.isSwahili,
                                );
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppColors.navy,
                                child: Icon(
                                  participant.role == UserRole.interpreter
                                      ? Icons.sign_language
                                      : Icons.person_outline,
                                  color: Colors.white,
                                ),
                              ),
                              title: Text(
                                participant.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '$roleName${participant.isMuted ? ' • ${language.t('Kimya', 'Muted')}' : ''}'
                                '${participant.isHandRaised ? ' • ${language.t('Mkono juu', 'Hand raised')}' : ''}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: AppColors.muted),
                              ),
                              trailing: IconButton(
                                tooltip: isPinned
                                    ? language.t(
                                        'Amepiniwa ndani ya app',
                                        'Pinned locally',
                                      )
                                    : language.t(
                                        'Pini kwenye paneli ya ndani',
                                        'Pin in local panel',
                                      ),
                                onPressed: isPinned
                                    ? null
                                    : () => meeting.pinInterpreter(participant),
                                icon: Icon(
                                  isPinned
                                      ? Icons.push_pin
                                      : Icons.push_pin_outlined,
                                  color: isPinned
                                      ? AppColors.teal
                                      : AppColors.muted,
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _unavailableAction(String label, IconData icon) {
    return OutlinedButton.icon(
      onPressed: null,
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}
