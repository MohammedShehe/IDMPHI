// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/sign_language_type.dart';
import '../providers/language_provider.dart';
import '../theme/app_theme.dart';

class MeetingControlBar extends StatelessWidget {
  final bool isMicOn;
  final bool isVideoOn;
  final bool isHandRaised;
  final bool isCaptionEnabled;
  final SignLanguageType selectedSignLanguage;
  final VoidCallback onMicToggle;
  final VoidCallback onVideoToggle;
  final VoidCallback onHandRaiseToggle;
  final VoidCallback onCaptionToggle;
  final VoidCallback onSignLanguageClick;
  final VoidCallback onQuickSignClick;
  final VoidCallback onChatClick;
  final VoidCallback onParticipantsClick;
  final VoidCallback onReactionsClick;
  final VoidCallback onScreenShareClick;
  final VoidCallback onLeaveClick;

  const MeetingControlBar({
    super.key,
    required this.isMicOn,
    required this.isVideoOn,
    required this.isHandRaised,
    required this.isCaptionEnabled,
    required this.selectedSignLanguage,
    required this.onMicToggle,
    required this.onVideoToggle,
    required this.onHandRaiseToggle,
    required this.onCaptionToggle,
    required this.onSignLanguageClick,
    required this.onQuickSignClick,
    required this.onChatClick,
    required this.onParticipantsClick,
    required this.onReactionsClick,
    required this.onScreenShareClick,
    required this.onLeaveClick,
  });

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LanguageProvider>();
    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.1),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildButton(
              context,
              icon: isMicOn ? Icons.mic : Icons.mic_off,
              label: isMicOn
                  ? language.t('Mikrofoni', 'Mic')
                  : language.t('Kimya', 'Muted'),
              color: isMicOn ? AppColors.teal : AppColors.danger,
              onTap: onMicToggle,
            ),
            _buildButton(
              context,
              icon: isVideoOn ? Icons.videocam : Icons.videocam_off,
              label: isVideoOn
                  ? language.t('Kamera', 'Camera')
                  : language.t('Zima kamera', 'Camera off'),
              color: isVideoOn ? AppColors.navy : AppColors.muted,
              onTap: onVideoToggle,
            ),
            _buildButton(
              context,
              icon: Icons.back_hand,
              label: selectedSignLanguage.code,
              tooltip: language.t('Lugha ya alama', 'Sign language'),
              color: AppColors.teal,
              onTap: onSignLanguageClick,
            ),
            _buildButton(
              context,
              icon: Icons.closed_caption,
              label: language.t('Manukuu', 'Captions'),
              color: isCaptionEnabled ? AppColors.navy : AppColors.muted,
              onTap: onCaptionToggle,
            ),
            _buildButton(
              context,
              icon: Icons.chat_bubble_outline,
              label: language.t('Chat', 'Chat'),
              color: AppColors.teal,
              onTap: onChatClick,
            ),
            _buildButton(
              context,
              icon: Icons.people_outline,
              label: language.t('Watu', 'People'),
              color: AppColors.navy,
              onTap: onParticipantsClick,
            ),
            _buildButton(
              context,
              icon: isHandRaised ? Icons.back_hand : Icons.front_hand_outlined,
              label: isHandRaised
                  ? language.t('Mkono juu', 'Hand raised')
                  : language.t('Nyosha mkono', 'Raise hand'),
              color: isHandRaised ? AppColors.gold : AppColors.teal,
              onTap: onHandRaiseToggle,
            ),
            _buildButton(
              context,
              icon: Icons.open_in_new,
              label: language.t('Mkutano', 'Meeting'),
              tooltip: language.t(
                'Fungua mkutano wa Jitsi',
                'Open Jitsi meeting',
              ),
              color: AppColors.navy,
              onTap: onScreenShareClick,
            ),
            _buildButton(
              context,
              icon: Icons.add_reaction_outlined,
              label: language.t('Hisia', 'Reactions'),
              color: AppColors.gold,
              onTap: onReactionsClick,
            ),
            _buildButton(
              context,
              icon: Icons.sign_language,
              label: language.t('Alama', 'Quick signs'),
              color: AppColors.teal,
              onTap: onQuickSignClick,
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: language.t('Ondoka kwenye mkutano', 'Leave meeting'),
              onPressed: onLeaveClick,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
                shape: const CircleBorder(),
                padding: const EdgeInsets.all(12),
              ),
              icon: const Icon(Icons.call_end, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    String? tooltip,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 66,
      child: Tooltip(
        message: tooltip ?? label,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: tooltip ?? label,
                onPressed: onTap,
                style: IconButton.styleFrom(
                  backgroundColor: color.withValues(alpha: 0.1),
                  shape: const CircleBorder(),
                  minimumSize: const Size(44, 44),
                ),
                icon: Icon(icon, color: color, size: 19),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
