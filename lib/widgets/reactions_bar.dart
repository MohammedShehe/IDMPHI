// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/meeting_provider.dart';

class ReactionsBar extends StatelessWidget {
  const ReactionsBar({super.key});

  @override
  Widget build(BuildContext context) {
    final meetingProv = Provider.of<MeetingProvider>(context);
    const emojis = [
      '👍',
      '👎',
      '❤️',
      '😂',
      '😮',
      '😢',
      '👏',
      '🙌',
      '🙏',
      '🎉',
      '🔥',
      '💯',
      '🤔',
      '👀',
      '✅',
      '❌',
      '🤝',
      '💡',
      '🥳',
      '🚀',
      '🤟',
      '😴',
      '🎤',
      '☕',
    ];

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: SingleChildScrollView(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E2C),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFFFD54F), width: 1),
            ),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: emojis.map((emoji) {
                return InkWell(
                  onTap: () {
                    meetingProv.sendReaction(emoji);
                    Navigator.pop(context);
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Text(emoji, style: const TextStyle(fontSize: 28)),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}
