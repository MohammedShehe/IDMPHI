// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/caption_message.dart';
import '../theme/app_theme.dart';

class LiveCaptionOverlay extends StatelessWidget {
  final List<CaptionMessage> captions;
  final String? draft;
  final double fontSizeSp;

  const LiveCaptionOverlay({
    super.key,
    required this.captions,
    this.draft,
    this.fontSizeSp = 20.0,
  });

  @override
  Widget build(BuildContext context) {
    final hasDraft = draft != null && draft!.isNotEmpty;
    if (captions.isEmpty && !hasDraft) return const SizedBox.shrink();

    final latest = captions.isEmpty ? null : captions.last;
    final text = hasDraft ? draft! : latest!.text;
    final translatedText = hasDraft ? null : latest?.translatedText;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.teal, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A17324D),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.closed_caption, color: AppColors.teal, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  hasDraft
                      ? 'LIVE • DEVICE MICROPHONE'
                      : 'DEVICE MICROPHONE • ${latest!.senderName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
              if (!hasDraft && latest != null)
                Text(
                  latest.timestamp,
                  style: const TextStyle(color: AppColors.muted, fontSize: 10),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: TextStyle(
              color: AppColors.ink,
              fontSize: fontSizeSp,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (translatedText != null && translatedText.isNotEmpty) ...[
            const Divider(height: 16),
            Text(
              translatedText,
              style: TextStyle(
                color: AppColors.teal,
                fontSize: fontSizeSp * 0.9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
