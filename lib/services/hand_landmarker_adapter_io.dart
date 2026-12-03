import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:hand_landmarker/hand_landmarker.dart';

class HandLandmarkerAdapter {
  final HandLandmarkerPlugin _plugin;

  HandLandmarkerAdapter._(this._plugin);

  factory HandLandmarkerAdapter.create() {
    return HandLandmarkerAdapter._(
      HandLandmarkerPlugin.create(
        numHands: 2,
        minHandDetectionConfidence: 0.7,
        delegate: HandLandmarkerDelegate.gpu,
      ),
    );
  }

  Stream<List<List<Offset>>> get landmarkStream => _plugin.landmarkStream.map(
    (hands) => hands
        .map(
          (hand) => hand.landmarks
              .map((point) => Offset(point.x, point.y))
              .toList(growable: false),
        )
        .toList(growable: false),
  );

  void processFrame(CameraImage image, int sensorOrientation) {
    _plugin.processFrame(image, sensorOrientation);
  }

  void dispose() {
    _plugin.dispose();
  }
}
