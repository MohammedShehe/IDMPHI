import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/language_provider.dart';
import '../theme/app_theme.dart';

class ShareContentSheet extends StatelessWidget {
  final Function(
    String shareType,
    String title, {
    Uint8List? bytes,
    String? fileName,
  })
  onShareSelected;

  const ShareContentSheet({super.key, required this.onShareSelected});

  Future<void> _pickFile(BuildContext context) async {
    final language = context.read<LanguageProvider>();
    try {
      final result = await FilePicker.pickFiles();
      if (result.isEmpty || !context.mounted) return;
      final file = result.first;
      final bytes = await file.xFile.readAsBytes();
      onShareSelected('Document', file.name, bytes: bytes, fileName: file.name);
      if (context.mounted) Navigator.pop(context);
    } catch (error) {
      debugPrint('Could not select a file to preview: $error');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            language.t(
              'Imeshindikana kusoma faili lililochaguliwa.',
              'Could not read the selected file.',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LanguageProvider>();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.share_outlined, color: AppColors.teal),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    language.t('Kushiriki maudhui', 'Share content'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: language.t('Funga', 'Close'),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  language.t(
                    'Kuchagua faili hapa huonyesha mwonekano wa ndani pekee; hakulitumi kwa washiriki. '
                        'Kwa kushiriki skrini nzima, tumia kitufe cha Screen Share ndani ya mkutano wa Jitsi.',
                    'Selecting a file here only creates a local preview; it does not send it to participants. '
                        'To share your full screen, use Jitsi’s Screen Share control inside the meeting.',
                  ),
                  style: const TextStyle(color: AppColors.muted, height: 1.4),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _pickFile(context),
                icon: const Icon(Icons.attach_file),
                label: Text(
                  language.t(
                    'Chagua faili kwa mwonekano wa ndani',
                    'Select a file for local preview',
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}
