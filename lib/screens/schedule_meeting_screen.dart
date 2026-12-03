// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../providers/meeting_provider.dart';
import '../theme/app_theme.dart';
import '../utils/meeting_invite.dart';

class ScheduleMeetingScreen extends StatefulWidget {
  const ScheduleMeetingScreen({super.key});

  @override
  State<ScheduleMeetingScreen> createState() => _ScheduleMeetingScreenState();
}

class _ScheduleMeetingScreenState extends State<ScheduleMeetingScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final language = context.read<LanguageProvider>();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
    );
    if (time == null || !mounted) return;

    final scheduledAt = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (scheduledAt.isBefore(now)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            language.t(
              'Chagua muda ulio mbele ya sasa.',
              'Choose a future date and time.',
            ),
          ),
        ),
      );
      return;
    }

    _dateController.text =
        '${MaterialLocalizations.of(context).formatMediumDate(scheduledAt)} • '
        '${MaterialLocalizations.of(context).formatTimeOfDay(time)}';
  }

  @override
  Widget build(BuildContext context) {
    final meetingProv = Provider.of<MeetingProvider>(context);
    final language = context.watch<LanguageProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          language.t('Panga mkutano jumuishi', 'Schedule a meeting'),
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
          constraints: const BoxConstraints(maxWidth: 700),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    language.t('Kichwa cha mkutano', 'Meeting title'),
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _titleController,
                    style: const TextStyle(color: AppColors.ink),
                    decoration: InputDecoration(
                      hintText: language.t(
                        'Mfano: Mkutano wa Haki za Viziwi Zanzibar',
                        'Example: Inclusive education meeting',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    language.t('Tarehe na muda', 'Date and time'),
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _dateController,
                    readOnly: true,
                    onTap: _pickDateTime,
                    style: const TextStyle(color: AppColors.ink),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(
                        Icons.calendar_month,
                        color: AppColors.teal,
                      ),
                      hintText: language.t(
                        'Chagua tarehe na muda',
                        'Select date and time',
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (_dateController.text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                language.t(
                                  'Chagua tarehe na muda wa mkutano.',
                                  'Select a date and time for the meeting.',
                                ),
                              ),
                            ),
                          );
                          return;
                        }
                        final title = _titleController.text.trim().isNotEmpty
                            ? _titleController.text.trim()
                            : language.t('Mkutano wa IDMPHI', 'IDMPHI meeting');
                        final meeting = meetingProv.scheduleMeeting(
                          title: title,
                          hostName: Provider.of<AuthProvider>(
                            context,
                            listen: false,
                          ).currentUser.name,
                          startTime: _dateController.text.trim(),
                        );
                        await copyMeetingInvite(context, meeting);
                        if (!context.mounted) return;
                        Navigator.pop(context);
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.check_circle_outline),
                          const SizedBox(width: 8),
                          Text(
                            language.t(
                              'Tengeneza kiungo cha mkutano',
                              'Create meeting invite',
                            ),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
