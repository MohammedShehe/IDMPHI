// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../providers/meeting_provider.dart';
import '../models/sign_language_type.dart';
import '../theme/app_theme.dart';

const _customJitsiHost = 'custom';

class AccessibilitySettingsScreen extends StatelessWidget {
  const AccessibilitySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final langProv = Provider.of<LanguageProvider>(context);
    final config = auth.currentUser.accessibilityConfig;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          langProv.t('Mipangilio', 'Settings and accessibility'),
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
            padding: const EdgeInsets.all(16.0),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Language Switcher Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.language,
                          color: AppColors.teal,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                langProv.t('Lugha ya app', 'App language'),
                                style: const TextStyle(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                langProv.isSwahili ? 'Kiswahili' : 'English',
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: langProv.isSwahili,
                          activeTrackColor: AppColors.teal,
                          onChanged: (value) async {
                            try {
                              await langProv.setLanguage(
                                value
                                    ? AppLanguage.swahili
                                    : AppLanguage.english,
                              );
                            } catch (error) {
                              FlutterError.reportError(
                                FlutterErrorDetails(
                                  exception: error,
                                  library: 'IDMPHI language preference',
                                ),
                              );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    langProv.t(
                                      'Imeshindikana kuhifadhi lugha.',
                                      'Could not save the language preference.',
                                    ),
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const _JitsiServerSettingsCard(),
                  const SizedBox(height: 16),
                  Text(
                    langProv.t('Ufikivu', 'Accessibility'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.closed_caption,
                              color: AppColors.teal,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              langProv.t(
                                'Ukubwa wa manukuu: ${config.captionFontSizeSp.toInt()} sp',
                                'Caption size: ${config.captionFontSizeSp.toInt()} sp',
                              ),
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        SliderTheme(
                          data: SliderTheme.of(context)
                              .copyWith(activeTrackColor: AppColors.teal),
                          child: Slider(
                            value: config.captionFontSizeSp,
                            min: 16.0,
                            max: 32.0,
                            divisions: 8,
                            onChanged: (val) => auth.updateCaptionFontSize(val),
                          ),
                        ),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.navy,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            langProv.t(
                              'Habari za asubuhi, karibu kwenye mkutano.',
                              'Good morning, welcome to the meeting.',
                            ),
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: config.captionFontSizeSp,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: Text(
                      langProv.t('Utofautishaji wa juu', 'High contrast'),
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      langProv.t(
                        'Huongeza utofauti wa rangi kwa urahisi wa kuona.',
                        'Increases color contrast for easier reading.',
                      ),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    value: config.highContrastEnabled,
                    activeThumbColor: AppColors.teal,
                    onChanged: (val) => auth.toggleHighContrast(val),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    title: Text(
                      langProv.t(
                        'Onyesha dirisha la mkalimani',
                        'Show interpreter window',
                      ),
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      langProv.t(
                        'Onyesha dirisha la Lugha ya Alama.',
                        'Show the sign-language window.',
                      ),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    value: config.showSignLanguageWindow,
                    activeThumbColor: AppColors.teal,
                    onChanged: (val) => auth.toggleSignWindow(val),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    langProv.t(
                      'Chagua lugha ya alama ya msingi',
                      'Choose a primary sign language',
                    ),
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...[SignLanguageType.tsl, SignLanguageType.isl].map((
                    signType,
                  ) {
                    final isSelected =
                        (config.preferredSignLanguage == signType);
                    return GestureDetector(
                      onTap: () => auth.updateSignLanguagePreference(signType),
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.teal
                                : AppColors.border,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.back_hand, color: AppColors.teal),
                            const SizedBox(width: 12),
                            Text(
                              signType.localizedLabel(langProv.isSwahili),
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.shield_outlined,
                                color: AppColors.teal,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  langProv.t(
                                    'Faragha na usalama',
                                    'Privacy and security',
                                  ),
                                  style: const TextStyle(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            langProv.t(
                              'Wasifu na historia ya chat huhifadhiwa kwenye kifaa na hifadhidata haijasimbwa kwa njia fiche. App hii haina uthibitishaji wa utambulisho. Mikutano hupitia seva ya Jitsi iliyochaguliwa; usijadili taarifa za siri.',
                              'Your profile and chat history are stored on this device, and the database is not encrypted. This app does not verify identity. Calls use the selected Jitsi server; do not discuss confidential information.',
                            ),
                            style: const TextStyle(
                              color: AppColors.muted,
                              height: 1.45,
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

class _JitsiServerSettingsCard extends StatefulWidget {
  const _JitsiServerSettingsCard();

  @override
  State<_JitsiServerSettingsCard> createState() =>
      _JitsiServerSettingsCardState();
}

class _JitsiServerSettingsCardState extends State<_JitsiServerSettingsCard> {
  static const _presetHosts = [
    'meet.ffmuc.net',
    'meet.jitsi.si',
    'meet.jit.si',
  ];

  late final TextEditingController _hostController;
  String? _error;
  bool _isSaving = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _hostController = TextEditingController(
      text: context.read<MeetingProvider>().jitsiServerHost,
    );
  }

  @override
  void dispose() {
    _hostController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _isSaving = true;
      _error = null;
      _saved = false;
    });
    try {
      await context.read<MeetingProvider>().setJitsiServerHost(
        _hostController.text,
      );
      if (mounted) setState(() => _saved = true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error is FormatException
              ? 'Enter a hostname only, without https:// or a path.'
              : 'Could not save the Jitsi server host.';
        });
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LanguageProvider>();
    final selectedHost = _presetHosts.contains(_hostController.text)
        ? _hostController.text
        : _customJitsiHost;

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
          Text(
            language.t('Seva ya Jitsi', 'Jitsi server'),
            style: const TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            language.t(
              'Mikutano mipya na viungo vya mwaliko vitatumia seva hii.',
              'New meetings and invite links will use this server.',
            ),
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: selectedHost,
            decoration: InputDecoration(
              labelText: language.t('Chagua seva', 'Choose a server'),
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final host in _presetHosts)
                DropdownMenuItem(value: host, child: Text(host)),
              DropdownMenuItem(
                value: _customJitsiHost,
                child: Text(language.t('Seva nyingine', 'Custom host')),
              ),
            ],
            onChanged: (host) {
              if (host == null) return;
              setState(() {
                if (host == _customJitsiHost) {
                  if (_presetHosts.contains(_hostController.text)) {
                    _hostController.clear();
                  }
                } else {
                  _hostController.text = host;
                }
                _saved = false;
              });
            },
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _hostController,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: language.t('Jina la seva', 'Server hostname'),
              hintText: 'meet.ffmuc.net',
              border: const OutlineInputBorder(),
              errorText: _error,
            ),
            onChanged: (_) => setState(() => _saved = false),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: _isSaving ? null : _save,
              child: Text(
                _isSaving
                    ? language.t('Inahifadhi...', 'Saving...')
                    : _saved
                    ? language.t('Imehifadhiwa', 'Saved')
                    : language.t('Hifadhi seva', 'Save server'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
