// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../providers/meeting_provider.dart';
import '../theme/app_theme.dart';
import '../utils/meeting_invite.dart';

class MeetingInfoDialog extends StatelessWidget {
  const MeetingInfoDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final meetings = context.watch<MeetingProvider>();
    final meeting = meetings.activeMeeting;
    final language = context.watch<LanguageProvider>();
    final noMeeting = language.t(
      'Hakuna mkutano uliochaguliwa.',
      'No meeting selected.',
    );

    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    color: AppColors.teal,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      language.t('Taarifa za mkutano', 'Meeting information'),
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: language.t('Funga', 'Close'),
                    icon: const Icon(Icons.close, color: AppColors.ink),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 8),
              _infoRow(
                Icons.title,
                language.t('Kichwa cha mkutano', 'Meeting title'),
                meeting?.title ?? noMeeting,
              ),
              _infoRow(
                Icons.vpn_key,
                language.t('Kitambulisho cha mkutano', 'Meeting ID'),
                meeting?.id ?? noMeeting,
              ),
              _infoRow(
                Icons.person_pin,
                language.t('Mwenyeji', 'Host'),
                meeting?.hostName ?? language.t('Haipatikani', 'Unavailable'),
              ),
              _infoRow(
                Icons.people,
                language.t('Washiriki', 'Participants'),
                language.t(
                  'Tazama washiriki kupitia Jitsi. Orodha ya ndani haijasawazishwa.',
                  'View participants in Jitsi. The local list is not synchronized.',
                ),
              ),
              _infoRow(
                Icons.link,
                language.t('Kiungo cha kujiunga', 'Meeting link'),
                meeting != null
                    ? getMeetingInviteLink(
                        meeting,
                        serverHost: meetings.jitsiServerHost,
                      )
                    : noMeeting,
              ),
              _infoRow(
                Icons.lock,
                language.t('Usalama na faragha', 'Security and privacy'),
                language.t(
                  'Mkutano unaendeshwa na huduma ya Jitsi iliyochaguliwa. '
                      'Usimbaji fiche wa mwisho-hadi-mwisho haujahakikishwa.',
                  'Meetings use the selected Jitsi service. '
                      'End-to-end encryption is not guaranteed.',
                ),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final buttonWidth = constraints.maxWidth < 440
                      ? constraints.maxWidth
                      : (constraints.maxWidth - 10) / 2;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: buttonWidth,
                        child: OutlinedButton.icon(
                          onPressed: meeting == null
                              ? null
                              : () {
                                  copyMeetingInvite(context, meeting);
                                  Navigator.pop(context);
                                },
                          icon: const Icon(Icons.copy, size: 18),
                          label: Text(
                            language.t('Nakili kiungo', 'Copy link'),
                            maxLines: 2,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: buttonWidth,
                        child: FilledButton.icon(
                          onPressed: meeting == null
                              ? null
                              : () {
                                  openLiveMeeting(
                                    context,
                                    meeting,
                                    displayName: context
                                        .read<AuthProvider>()
                                        .currentUser
                                        .name,
                                  );
                                  Navigator.pop(context);
                                },
                          icon: const Icon(Icons.open_in_new, size: 18),
                          label: Text(
                            language.t(
                              'Fungua mkutano wa Jitsi',
                              'Open Jitsi meeting',
                            ),
                            maxLines: 2,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.teal, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
                SelectableText(
                  value,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
