// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/language_provider.dart';
import '../providers/meeting_provider.dart';
import '../services/transcript_export_service.dart';
import '../theme/app_theme.dart';
import 'translate_speech_sheet.dart';

class MeetingTranscriptDialog extends StatelessWidget {
  const MeetingTranscriptDialog({super.key});

  Future<void> _copyTranscript(
    BuildContext context,
    MeetingProvider meeting,
    LanguageProvider language,
  ) async {
    if (meeting.liveCaptions.isEmpty) {
      _showMessage(
        context,
        language.t(
          'Bado hakuna manukuu ya kunakili.',
          'No captions to copy yet.',
        ),
      );
      return;
    }

    final text = TranscriptExportService.formatTranscript(
      meeting.liveCaptions,
      title: language.t('Manukuu ya mkutano', 'Meeting captions'),
    );
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (!context.mounted) return;
      _showMessage(
        context,
        language.t('Manukuu yamenakiliwa.', 'Captions copied.'),
      );
    } catch (error) {
      debugPrint('Could not copy meeting transcript: $error');
      if (!context.mounted) return;
      _showMessage(
        context,
        language.t(
          'Imeshindikana kunakili manukuu.',
          'Could not copy captions.',
        ),
      );
    }
  }

  Future<void> _exportTranscript(
    BuildContext context,
    MeetingProvider meeting,
    LanguageProvider language,
  ) async {
    if (meeting.liveCaptions.isEmpty) {
      _showMessage(
        context,
        language.t(
          'Bado hakuna manukuu ya kupakua.',
          'No captions to export yet.',
        ),
      );
      return;
    }

    final contents = TranscriptExportService.formatTranscript(
      meeting.liveCaptions,
      title: language.t('Manukuu ya mkutano', 'Meeting captions'),
    );
    final meetingId = meeting.activeMeeting?.id ?? 'local';
    try {
      final path = await TranscriptExportService.saveText(
        fileName: 'idmphi-transcript-$meetingId',
        contents: contents,
      );
      if (!context.mounted || path.isEmpty) return;
      _showMessage(
        context,
        language.t('Manukuu yamehifadhiwa: $path', 'Transcript saved: $path'),
      );
    } catch (error) {
      debugPrint('Could not export meeting transcript: $error');
      if (!context.mounted) return;
      _showMessage(
        context,
        language.t(
          'Imeshindikana kuhifadhi manukuu.',
          'Could not save transcript.',
        ),
      );
    }
  }

  Future<void> _toggleMicrophone(
    BuildContext context,
    MeetingProvider meeting,
    LanguageProvider language,
  ) async {
    if (meeting.isCaptioning) {
      await meeting.stopLocalCaptions();
      return;
    }

    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          language.t(
            'Washa manukuu ya maikrofoni?',
            'Start microphone captions?',
          ),
        ),
        content: Text(
          language.t(
            'IDMPHI itasikiliza maikrofoni ya kifaa hiki pekee; haitapokea sauti ya washiriki kutoka Jitsi. Huduma ya utambuzi ya mfumo au kivinjari inaweza kuchakata sauti nje ya kifaa. Endelea tu ikiwa umekubali hilo na umearifu wanaozungumza.',
            'IDMPHI will listen to this device microphone only; it cannot receive participant audio from Jitsi. The operating system or browser recognition service may process audio off-device. Continue only if you accept this and have informed people speaking.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(language.t('Ghairi', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(language.t('Ninakubali', 'Continue')),
          ),
        ],
      ),
    );
    if (accepted != true) return;

    await meeting.startLocalCaptions(
      localeId: meeting.speechLocaleId,
      languageCode: meeting.speechLanguageCode,
    );
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final meeting = context.watch<MeetingProvider>();
    final language = context.watch<LanguageProvider>();
    final captions = meeting.liveCaptions;
    final draft = meeting.liveCaptionDraft;

    return SafeArea(
      child: Container(
        height: MediaQuery.sizeOf(context).height * 0.88,
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.closed_caption,
                  color: AppColors.teal,
                  size: 26,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    language.t('Manukuu ya mkutano', 'Meeting transcript'),
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: language.t('Tafsiri', 'Translation'),
                  icon: const Icon(Icons.translate, color: AppColors.teal),
                  onPressed: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => const TranslateSpeechSheet(),
                  ),
                ),
                IconButton(
                  tooltip: language.t('Funga', 'Close'),
                  icon: const Icon(Icons.close, color: AppColors.ink),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Text(
                  language.t(
                    'Manukuu hutoka kwenye maikrofoni ya kifaa hiki, si sauti ya Jitsi. Utambuzi unaweza kutumia huduma ya mfumo/kivinjari; ruhusa na upatikanaji hutegemea jukwaa.',
                    'Captions come from this device microphone, not Jitsi audio. Recognition may use an operating system/browser service; availability and permissions vary by platform.',
                  ),
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: meeting.speechLocaleId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: language.t(
                        'Lugha inayozungumzwa',
                        'Spoken language',
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'sw_TZ',
                        child: Text(
                          language.t(
                            'Kiswahili (Tanzania)',
                            'Swahili (Tanzania)',
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const DropdownMenuItem(
                        value: 'en_US',
                        child: Text('English'),
                      ),
                    ],
                    onChanged: meeting.isCaptioning
                        ? null
                        : (localeId) {
                            if (localeId == null) return;
                            meeting.setSpeechLanguage(
                              localeId: localeId,
                              languageCode: localeId.startsWith('sw')
                                  ? 'sw'
                                  : 'en',
                            );
                          },
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  key: const ValueKey('toggle-local-captions'),
                  onPressed: () =>
                      _toggleMicrophone(context, meeting, language),
                  icon: Icon(meeting.isCaptioning ? Icons.stop : Icons.mic),
                  label: Text(
                    language.t(
                      meeting.isCaptioning ? 'Simamisha' : 'Anza',
                      meeting.isCaptioning ? 'Stop' : 'Start',
                    ),
                  ),
                ),
              ],
            ),
            if (meeting.speechError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  meeting.speechError!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 12),
                ),
              ),
            if (meeting.captionStorageError != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  meeting.captionStorageError!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 12),
                ),
              ),
            const Divider(height: 20),
            Expanded(
              child: captions.isEmpty && draft.isEmpty
                  ? Center(
                      child: Text(
                        language.t(
                          'Anza maikrofoni ili kuonyesha na kuhifadhi manukuu ya kifaa hiki.',
                          'Start the microphone to show and save this device’s captions.',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    )
                  : ListView.builder(
                      itemCount: captions.length + (draft.isNotEmpty ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (draft.isNotEmpty && index == 0) {
                          return _CaptionTile(
                            senderName: language.t(
                              'Maikrofoni ya kifaa • moja kwa moja',
                              'Device microphone • live',
                            ),
                            text: draft,
                            timestamp: '',
                            translatedText: null,
                            isDraft: true,
                          );
                        }
                        final captionIndex = index - (draft.isNotEmpty ? 1 : 0);
                        final caption = captions[captionIndex];
                        return _CaptionTile(
                          senderName: caption.senderName,
                          text: caption.text,
                          timestamp: caption.displayTimestamp,
                          translatedText: caption.translatedText,
                        );
                      },
                    ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _copyTranscript(context, meeting, language),
                    icon: const Icon(Icons.copy),
                    label: Text(language.t('Nakili', 'Copy')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () =>
                        _exportTranscript(context, meeting, language),
                    icon: const Icon(Icons.download),
                    label: Text(language.t('Pakua .txt', 'Export .txt')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CaptionTile extends StatelessWidget {
  final String senderName;
  final String text;
  final String timestamp;
  final String? translatedText;
  final bool isDraft;

  const _CaptionTile({
    required this.senderName,
    required this.text,
    required this.timestamp,
    required this.translatedText,
    this.isDraft = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDraft ? const Color(0xFFEAF4F3) : AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDraft ? AppColors.teal : AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  senderName,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              if (timestamp.isNotEmpty)
                Text(
                  timestamp,
                  style: const TextStyle(color: AppColors.muted, fontSize: 10),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 14,
              height: 1.3,
            ),
          ),
          if (translatedText != null && translatedText!.isNotEmpty) ...[
            const Divider(height: 16),
            Text(
              translatedText!,
              style: const TextStyle(
                color: AppColors.teal,
                fontSize: 14,
                height: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
