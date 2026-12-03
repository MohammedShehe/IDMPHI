import 'dart:typed_data';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ScreenShareView extends StatelessWidget {
  final String contentType;
  final String contentTitle;
  final Uint8List? fileBytes;
  final String? fileName;
  final VoidCallback onStopShare;

  const ScreenShareView({
    super.key,
    required this.contentType,
    required this.contentTitle,
    this.fileBytes,
    this.fileName,
    required this.onStopShare,
  });

  @override
  Widget build(BuildContext context) {
    IconData icon = Icons.screen_share;
    if (contentType == 'Photo') icon = Icons.image;
    if (contentType == 'Camera') icon = Icons.camera_alt;
    if (contentType == 'Document') icon = Icons.picture_as_pdf;
    if (contentType == 'URL') icon = Icons.language;

    return Container(
      width: double.infinity,
      height: 310,
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.teal, width: 1.5),
      ),
      child: Column(
        children: [
          // Top bar of sharing canvas
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: const BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              children: [
                Icon(icon, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Live Share: ${fileName ?? contentTitle}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton.icon(
                  onPressed: onStopShare,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: AppColors.danger,
                  ),
                  icon: const Icon(Icons.stop, size: 14),
                  label: const Text(
                    'Stop preview',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          // Content Viewer Area
          Expanded(
            child: Center(
              child: fileBytes != null && contentType == 'Photo'
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(fileBytes!, fit: BoxFit.contain),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(icon, color: AppColors.teal, size: 48),
                          const SizedBox(height: 8),
                          Text(
                            fileName ?? contentTitle,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            contentType == 'URL' ? 'URL: $contentTitle' : 'Local preview only; not shared with meeting participants.',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
