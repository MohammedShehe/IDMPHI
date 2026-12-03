// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/language_provider.dart';
import '../providers/meeting_provider.dart';
import '../theme/app_theme.dart';

class TranslateSpeechSheet extends StatelessWidget {
  const TranslateSpeechSheet({super.key});

  static const _languages = [
    ('sw', 'Kiswahili (Tanzania / EA)', '🇹🇿'),
    ('en', 'English (International)', '🇬🇧'),
    ('fr', 'Français (French)', '🇫🇷'),
    ('ar', 'العربية (Arabic)', '🇸🇦'),
    ('es', 'Español (Spanish)', '🇪🇸'),
    ('de', 'Deutsch (German)', '🇩🇪'),
    ('zh', '中文 (Chinese)', '🇨🇳'),
  ];

  Future<void> _toggleTranslation(
    BuildContext context,
    MeetingProvider meeting,
    LanguageProvider language,
    bool enabled,
  ) async {
    if (!enabled) {
      meeting.configureLiveTranslation(enabled: false);
      return;
    }

    var allowInternet = false;
    if (meeting.requiresInternetTranslation) {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            language.t('Tafsiri kupitia mtandao', 'Online translation'),
          ),
          content: Text(
            language.t(
              'Nakala za manukuu zitatumwa kwa huduma ya Google Translate kupitia kifurushi kisicho rasmi. Huduma inaweza kubadilika au kushindwa; usiwashe kwa mkutano wenye taarifa za siri. Sauti haipelekwi na tafsiri hii.',
              'Caption text will be sent to Google Translate through an unofficial package. The service may change or fail; do not enable it for confidential meetings. Audio is not sent by translation.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(language.t('Ghairi', 'Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(language.t('Ninakubali', 'I agree')),
            ),
          ],
        ),
      );
      if (accepted != true) return;
      allowInternet = true;
    }

    meeting.configureLiveTranslation(
      enabled: true,
      allowInternetTranslation: allowInternet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final meeting = context.watch<MeetingProvider>();
    final language = context.watch<LanguageProvider>();

    return SafeArea(
      child: Container(
        height: MediaQuery.sizeOf(context).height * 0.88,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.translate, color: AppColors.teal, size: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    language.t('Tafsiri ya manukuu', 'Caption translation'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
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
                padding: EdgeInsets.zero,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        meeting.requiresInternetTranslation
                            ? language.t(
                                'Web/Desktop: tafsiri hutuma maandishi kwa huduma ya nje baada ya ruhusa yako. Android/iOS: tafsiri hufanyika kwenye kifaa; modeli zinaweza kupakuliwa.',
                                'Web/Desktop: translation sends text to an external service after your consent. Android/iOS: translation runs on-device; language models may be downloaded.',
                              )
                            : language.t(
                                'Tafsiri hufanyika kwenye kifaa. Modeli za lugha zinaweza kupakuliwa mara ya kwanza; maandishi ya manukuu hayatumwi kwa huduma ya tafsiri.',
                                'Translation runs on-device. Language models may download the first time; caption text is not sent to the translation service.',
                              ),
                        style: const TextStyle(
                          color: AppColors.muted,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                  if (meeting.translationError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        meeting.translationError!,
                        style: const TextStyle(color: AppColors.danger),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                language.t(
                                  'Tafsiri manukuu mapya',
                                  'Translate new captions',
                                ),
                                style: const TextStyle(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                language.t(
                                  'Manukuu yaliyokwishaandikwa hayatafsiriwi upya.',
                                  'Existing transcript entries are not translated retroactively.',
                                ),
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          activeTrackColor: AppColors.teal,
                          value: meeting.isLiveTranslationEnabled,
                          onChanged: (enabled) => _toggleTranslation(
                            context,
                            meeting,
                            language,
                            enabled,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 4),
                    child: Text(
                      language.t('Lugha lengwa', 'Target language'),
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  ..._languages.map((item) {
                    final isSelected = meeting.targetTranslationCode == item.$1;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Material(
                        color: isSelected
                            ? const Color(0xFFEAF4F3)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => meeting.setTargetTranslationLanguage(
                            item.$2,
                            code: item.$1,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Text(
                                  item.$3,
                                  style: const TextStyle(fontSize: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    item.$2,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.ink,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(
                                    Icons.check_circle,
                                    color: AppColors.teal,
                                  ),
                              ],
                            ),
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
    );
  }
}
