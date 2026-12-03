// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:provider/provider.dart';

import '../models/meeting_model.dart';
import '../models/sign_language_type.dart';
import '../providers/meeting_provider.dart';

class VideoTile extends StatelessWidget {
  final Participant participant;
  final VoidCallback onTap;

  const VideoTile({super.key, required this.participant, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final meetingProv = Provider.of<MeetingProvider>(context);
    final isLocalUser = (participant.id == selfParticipantId);
    final showLiveCamera =
        isLocalUser &&
        participant.isVideoOn &&
        meetingProv.isCameraInitialized &&
        meetingProv.cameraController != null;

    Color borderColor = Colors.transparent;
    if (participant.isPinnedInterpreter) {
      borderColor = const Color(0xFFFFD54F);
    } else if (participant.isSpeaking) {
      borderColor = const Color(0xFF2E7D32);
    } else if (participant.isHandRaised) {
      borderColor = const Color(0xFFFF8F00);
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFF232334),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: 2),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (showLiveCamera)
                CameraPreview(meetingProv.cameraController!)
              else
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Color(participant.avatarColorValue),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          participant.role == UserRole.interpreter
                              ? Icons.star
                              : Icons.person,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        participant.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              // Gradient name banner at the bottom when camera is on
              if (showLiveCamera)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black87, Colors.transparent],
                      ),
                    ),
                    child: Text(
                      participant.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              if (participant.role == UserRole.interpreter)
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD54F),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'TSL INTERPRETER',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 6,
                right: 6,
                child: Row(
                  children: [
                    if (participant.isHandRaised)
                      const CircleAvatar(
                        radius: 11,
                        backgroundColor: Color(0xFFFF8F00),
                        child: Icon(
                          Icons.back_hand,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    if (participant.isMuted) ...[
                      const SizedBox(width: 4),
                      const CircleAvatar(
                        radius: 11,
                        backgroundColor: Colors.black87,
                        child: Icon(Icons.mic_off, size: 12, color: Colors.red),
                      ),
                    ] else ...[
                      const SizedBox(width: 4),
                      const CircleAvatar(
                        radius: 11,
                        backgroundColor: Color(0xFF2E7D32),
                        child: Icon(Icons.mic, size: 12, color: Colors.white),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
