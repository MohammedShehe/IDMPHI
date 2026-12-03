// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/language_provider.dart';
import '../providers/meeting_provider.dart';
import '../theme/app_theme.dart';

class InterpreterPortalScreen extends StatelessWidget {
  const InterpreterPortalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final meetings = context.watch<MeetingProvider>().recentMeetings;
    final language = context.watch<LanguageProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          language.t('Portal ya wakalimani', 'Interpreter portal'),
          style: const TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: AppColors.teal,
                        child: Icon(Icons.sign_language, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          language.t(
                            'Chagua mkutano uliopangwa ili kujiunga. '
                                'Ukurasa huu hauhakiki vyeti vya mkalimani.',
                            'Choose a scheduled meeting to join. '
                                'This page does not verify interpreter credentials.',
                          ),
                          style: const TextStyle(
                            color: AppColors.ink,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  language.t('Mikutano iliyopangwa', 'Scheduled meetings'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: meetings.isEmpty
                      ? Center(
                          child: Text(
                            language.t(
                              'Hakuna mikutano iliyopangwa kwa sasa.',
                              'There are no scheduled meetings yet.',
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.muted),
                          ),
                        )
                      : ListView.separated(
                          itemCount: meetings.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final meeting = meetings[index];
                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.event_available,
                                        color: AppColors.teal,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          meeting.title,
                                          style: const TextStyle(
                                            color: AppColors.ink,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${language.t('Mwenyeji', 'Host')}: '
                                    '${meeting.hostName}\n'
                                    '${language.t('Muda', 'Time')}: '
                                    '${meeting.startTime}',
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      height: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton.icon(
                                      onPressed: () {
                                        context
                                            .read<MeetingProvider>()
                                            .joinMeeting(meeting.id);
                                        Navigator.pushNamed(
                                          context,
                                          '/meeting_room',
                                        );
                                      },
                                      icon: const Icon(Icons.video_call),
                                      label: Text(
                                        language.t(
                                          'Jiunge kama mkalimani',
                                          'Join as interpreter',
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
