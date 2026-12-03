import 'dart:ui';

import 'package:camera/camera.dart';

class HandLandmarkerAdapter {
  const HandLandmarkerAdapter();

  factory HandLandmarkerAdapter.create() => const HandLandmarkerAdapter();

  Stream<List<List<Offset>>> get landmarkStream =>
      const Stream<List<List<Offset>>>.empty();

  void processFrame(CameraImage image, int sensorOrientation) {}

  void dispose() {}
}
