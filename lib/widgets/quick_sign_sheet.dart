// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/quick_sign.dart';
import '../providers/language_provider.dart';
import '../theme/app_theme.dart';

class QuickSignSheet extends StatelessWidget {
  final Function(QuickSign) onSignSelected;

  const QuickSignSheet({super.key, required this.onSignSelected});

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LanguageProvider>();
    final quickSigns = [
      QuickSign(
        id: '1',
        iconEmoji: '🤟',
        titleSwahili: 'Asante Sana',
        titleEnglish: 'Thank You',
        tslGloss: 'ASANTE SANA TSL',
      ),
      QuickSign(
        id: '2',
        iconEmoji: '✋',
        titleSwahili: 'Naomba Kuzungumza',
        titleEnglish: 'Request to Speak',
        tslGloss: 'OMBA ZUNGUMZA',
      ),
      QuickSign(
        id: '3',
        iconEmoji: '👍',
        titleSwahili: 'Nimeelewa Vizuri',
        titleEnglish: 'I Understand',
        tslGloss: 'ELEWA VIZURI',
      ),
      QuickSign(
        id: '4',
        iconEmoji: '❓',
        titleSwahili: 'Rudia Tafsiri TSL',
        titleEnglish: 'Repeat Sign Translation',
        tslGloss: 'RUDIA TAFSIRI TSL',
      ),
      QuickSign(
        id: '5',
        iconEmoji: '🔍',
        titleSwahili: 'Kuzoza Mkalimani',
        titleEnglish: 'Focus Interpreter',
        tslGloss: 'FOASI MKALIMANI',
      ),
      QuickSign(
        id: '6',
        iconEmoji: '👏',
        titleSwahili: 'Makofi Viziwi',
        titleEnglish: 'Sign Applaud',
        tslGloss: 'MAKOFI VIZIWI',
      ),
    ];

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.back_hand, color: AppColors.teal),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    language.t('Alama za haraka', 'Quick signs'),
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
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth < 360 ? 1 : 2;
                return GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: quickSigns.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    childAspectRatio: columns == 1 ? 4.0 : 2.8,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemBuilder: (context, index) {
                    final sign = quickSigns[index];
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        onSignSelected(sign);
                        Navigator.pop(context);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Text(
                              sign.iconEmoji,
                              style: const TextStyle(fontSize: 22),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                language.isSwahili
                                    ? sign.titleSwahili
                                    : sign.titleEnglish,
                                style: const TextStyle(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
