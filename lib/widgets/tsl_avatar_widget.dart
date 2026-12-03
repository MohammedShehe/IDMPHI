import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../services/tsl_dictionary_service.dart';

class TslAvatarWidget extends StatefulWidget {
  final TslEntry? entry;
  final Color backgroundColor;

  const TslAvatarWidget({
    super.key,
    required this.entry,
    this.backgroundColor = const Color(0xFF16222A),
  });

  @override
  State<TslAvatarWidget> createState() => _TslAvatarWidgetState();
}

class _TslAvatarWidgetState extends State<TslAvatarWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void didUpdateWidget(covariant TslAvatarWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entry?.word != widget.entry?.word) {
      _controller.forward(from: 0);
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: widget.backgroundColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF263848), width: 1.5),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedBuilder(
                animation: _progress,
                builder: (context, _) => CustomPaint(
                  painter: _TslAvatarPainter(
                    progress: _progress.value,
                    entry: widget.entry,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
              Positioned(
                bottom: 14,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B).withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFFFD54F),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.back_hand,
                          color: Color(0xFFFFD54F),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          widget.entry != null
                              ? '${widget.entry!.word.toUpperCase()} (${widget.entry!.category})'
                              : 'TSL AVATAR • TAYARI',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _TslAvatarPainter extends CustomPainter {
  final double progress;
  final TslEntry? entry;

  _TslAvatarPainter({required this.progress, required this.entry});

  @override
  void paint(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height);
    final center = Offset(size.width / 2, size.height * 0.48);
    final shoulderY = center.dy + unit * 0.14;
    final leftShoulder = Offset(center.dx - unit * 0.22, shoulderY);
    final rightShoulder = Offset(center.dx + unit * 0.22, shoulderY);
    final leftWrist = Offset(center.dx - unit * 0.32, shoulderY + unit * 0.26);
    final baseRightWrist = Offset(
      center.dx + unit * 0.32,
      shoulderY + unit * 0.26,
    );
    final motion = entry?.motion;
    final hand = entry?.hand;
    final movementOffset = _movementOffset(unit, motion);
    final rightWrist = baseRightWrist + movementOffset;

    // 1. Torso & Collared Shirt
    final torsoPaint = Paint()
      ..shader = LinearGradient(
        colors: [const Color(0xFF1E88E5), const Color(0xFF1565C0)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, shoulderY, size.width, size.height - shoulderY));

    final torsoPath = Path()
      ..moveTo(center.dx - unit * 0.25, shoulderY)
      ..quadraticBezierTo(
        center.dx,
        shoulderY - unit * 0.08,
        center.dx + unit * 0.25,
        shoulderY,
      )
      ..lineTo(center.dx + unit * 0.34, size.height)
      ..lineTo(center.dx - unit * 0.34, size.height)
      ..close();
    canvas.drawPath(torsoPath, torsoPaint);

    // Collar
    final collarPaint = Paint()..color = Colors.white;
    final leftCollar = Path()
      ..moveTo(center.dx, shoulderY - unit * 0.03)
      ..lineTo(center.dx - unit * 0.12, shoulderY + unit * 0.08)
      ..lineTo(center.dx - unit * 0.04, shoulderY + unit * 0.04)
      ..close();
    final rightCollar = Path()
      ..moveTo(center.dx, shoulderY - unit * 0.03)
      ..lineTo(center.dx + unit * 0.12, shoulderY + unit * 0.08)
      ..lineTo(center.dx + unit * 0.04, shoulderY + unit * 0.04)
      ..close();
    canvas.drawPath(leftCollar, collarPaint);
    canvas.drawPath(rightCollar, collarPaint);

    // 2. Neck & Head
    final skinColor = const Color(0xFFD49372);
    final skinShadow = const Color(0xFFB87856);
    final skinPaint = Paint()..color = skinColor;
    final neckRect = Rect.fromCenter(
      center: Offset(center.dx, shoulderY - unit * 0.02),
      width: unit * 0.14,
      height: unit * 0.12,
    );
    canvas.drawRect(neckRect, skinPaint);

    final headCenter = Offset(center.dx, center.dy - unit * 0.19);
    // Head shape
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: headCenter,
          width: unit * 0.28,
          height: unit * 0.35,
        ),
        Radius.circular(unit * 0.14),
      ),
      skinPaint,
    );

    // Hair
    final hairPaint = Paint()..color = const Color(0xFF1A202C);
    canvas.drawArc(
      Rect.fromCenter(
        center: headCenter + Offset(0, -unit * 0.06),
        width: unit * 0.29,
        height: unit * 0.26,
      ),
      math.pi,
      math.pi,
      true,
      hairPaint,
    );

    _paintFace(canvas, headCenter, unit, motion?.expression);

    // 3. Arms & Hands
    _paintArm(canvas, leftShoulder, leftWrist, unit, skinColor, skinShadow);
    _paintArm(canvas, rightShoulder, rightWrist, unit, skinColor, skinShadow);

    _paintHand(
      canvas,
      leftWrist,
      unit,
      hand?.twoHanded == true
          ? hand!.fingerStates
          : const [0.35, 0.7, 0.7, 0.7, 0.7],
      isRight: false,
    );
    _paintHand(
      canvas,
      rightWrist,
      unit,
      hand?.fingerStates ?? const [0.8, 1, 1, 1, 1],
      isRight: true,
    );
  }

  Offset _movementOffset(double unit, TslMotion? motion) {
    if (motion == null) {
      return Offset(0, math.sin(progress * math.pi * 2) * unit * 0.015);
    }
    final phase = progress * math.max(1, motion.repetitions) * math.pi * 2;
    final eased = Curves.easeInOutCubic.transform(progress);
    final path = Offset.lerp(motion.start, motion.end, eased) ?? Offset.zero;
    final amplitude = unit * 0.45;
    final cycleOffset = switch (motion.movement) {
      TslMovement.staticPose => Offset.zero,
      TslMovement.wave => Offset(math.sin(phase) * unit * 0.06, 0),
      TslMovement.circular => Offset(
        math.cos(phase) * unit * 0.05,
        math.sin(phase) * unit * 0.05,
      ),
      TslMovement.tap => Offset(0, math.sin(phase).abs() * unit * 0.045),
      TslMovement.forward => const Offset(0, 0),
      TslMovement.upDown => Offset(0, math.sin(phase) * unit * 0.055),
      TslMovement.sideToSide => Offset(math.sin(phase) * unit * 0.055, 0),
      TslMovement.arc => Offset(
        math.cos(phase) * unit * 0.05,
        math.sin(phase).abs() * unit * 0.055,
      ),
    };
    return Offset(path.dx * amplitude, -path.dy * amplitude) + cycleOffset;
  }

  void _paintArm(
    Canvas canvas,
    Offset shoulder,
    Offset wrist,
    double unit,
    Color skinColor,
    Color skinShadow,
  ) {
    final elbow = Offset(
      (shoulder.dx + wrist.dx) / 2,
      math.max(shoulder.dy, wrist.dy) + unit * 0.05,
    );
    final armPaint = Paint()
      ..color = skinColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * 0.082
      ..strokeCap = StrokeCap.round;

    final shadowPaint = Paint()
      ..color = skinShadow
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * 0.082
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(shoulder + const Offset(0, 2), elbow + const Offset(0, 2), shadowPaint);
    canvas.drawLine(elbow + const Offset(0, 2), wrist + const Offset(0, 2), shadowPaint);

    canvas.drawLine(shoulder, elbow, armPaint);
    canvas.drawLine(elbow, wrist, armPaint);

    canvas.drawCircle(elbow, unit * 0.044, Paint()..color = skinColor);
    canvas.drawCircle(elbow, unit * 0.044, Paint()..color = skinShadow..style = PaintingStyle.stroke..strokeWidth = 2);
    canvas.drawCircle(wrist, unit * 0.044, Paint()..color = skinColor);
  }

  void _paintHand(
    Canvas canvas,
    Offset wrist,
    double unit,
    List<double> states, {
    required bool isRight,
  }) {
    final scale = isRight ? 1.0 : -1.0;
    final palmCenter = wrist + Offset(scale * unit * 0.02, -unit * 0.015);
    final handColor = const Color(0xFFD49372);
    final handPaint = Paint()
      ..color = handColor
      ..strokeWidth = unit * 0.016
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final palmPaint = Paint()
      ..color = handColor
      ..style = PaintingStyle.fill;

    // Palm
    canvas.drawCircle(palmCenter, unit * 0.034, palmPaint);
    canvas.drawCircle(palmCenter, unit * 0.034, handPaint);

    // 4 fingers + thumb (5 articulated fingers)
    final fingerSpread = [-0.72, -0.26, 0.2, 0.62];
    for (var index = 0; index < 4; index++) {
      final extension = states[index + 1].clamp(0.0, 1.0);
      final angle = fingerSpread[index] * scale;
      final length = unit * (0.058 + extension * 0.11);
      final direction = Offset(math.sin(angle), -math.cos(angle));
      final base = palmCenter + Offset(scale * unit * 0.028, 0);
      final joint = base + direction * length * 0.52;
      final tip = base + direction * length;

      // Draw phalanx segments
      canvas.drawLine(base, joint, handPaint);
      canvas.drawLine(joint, tip, handPaint);
      canvas.drawCircle(joint, unit * 0.007, palmPaint);
      canvas.drawCircle(joint, unit * 0.007, handPaint);
    }

    // Thumb
    final thumbExtension = states.first.clamp(0.0, 1.0);
    final thumbBase = palmCenter + Offset(-scale * unit * 0.018, unit * 0.014);
    final thumbTip = thumbBase +
        Offset(
          -scale * unit * (0.028 + thumbExtension * 0.07),
          -unit * (0.018 + thumbExtension * 0.04),
        );
    canvas.drawLine(thumbBase, thumbTip, handPaint);
    canvas.drawCircle(
      thumbTip,
      unit * 0.006,
      palmPaint,
    );
  }

  void _paintFace(
    Canvas canvas,
    Offset center,
    double unit,
    TslExpression? expression,
  ) {
    final faceInk = Paint()
      ..color = const Color(0xFF2D3748)
      ..strokeWidth = unit * 0.01
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final smile = expression == TslExpression.smile;
    final question = expression == TslExpression.question;
    final sad = expression == TslExpression.sad || expression == TslExpression.pain;

    // Eyes
    for (final side in [-1.0, 1.0]) {
      final eye = Offset(center.dx + side * unit * 0.052, center.dy - unit * 0.02);
      // Eye white / iris
      canvas.drawCircle(
        eye,
        unit * 0.012,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        eye,
        unit * 0.006,
        Paint()..color = const Color(0xFF1A202C),
      );
      // Highlight dot
      canvas.drawCircle(
        eye + Offset(-unit * 0.002, -unit * 0.002),
        unit * 0.0025,
        Paint()..color = Colors.white,
      );

      // Eyebrows
      final browStart = eye + Offset(-unit * 0.022, -unit * 0.038);
      final browEnd = eye + Offset(unit * 0.022, -unit * 0.038);
      final browTop = question && side > 0 ? -unit * 0.025 : -unit * 0.008;
      canvas.drawLine(
        browStart,
        Offset((browStart.dx + browEnd.dx) / 2, browStart.dy + browTop),
        faceInk,
      );
      canvas.drawLine(
        Offset((browStart.dx + browEnd.dx) / 2, browStart.dy + browTop),
        browEnd,
        faceInk,
      );
    }

    // Nose
    final nosePath = Path()
      ..moveTo(center.dx, center.dy - unit * 0.008)
      ..lineTo(center.dx - unit * 0.008, center.dy + unit * 0.018)
      ..lineTo(center.dx + unit * 0.006, center.dy + unit * 0.018);
    canvas.drawPath(
      nosePath,
      Paint()
        ..color = const Color(0xFFB87856)
        ..style = PaintingStyle.stroke
        ..strokeWidth = unit * 0.007
        ..strokeCap = StrokeCap.round,
    );

    // Mouth
    final mouth = Rect.fromCenter(
      center: Offset(center.dx, center.dy + unit * 0.058),
      width: unit * (expression == TslExpression.question ? 0.025 : 0.07),
      height: unit * (expression == TslExpression.question ? 0.035 : 0.025),
    );

    if (expression == TslExpression.question) {
      canvas.drawOval(mouth, faceInk);
    } else {
      canvas.drawArc(
        mouth,
        sad ? math.pi * 1.1 : 0.15,
        math.pi * 0.75,
        false,
        faceInk,
      );
    }

    if (smile) {
      canvas.drawArc(
        Rect.fromCenter(
          center: mouth.center,
          width: unit * 0.065,
          height: unit * 0.038,
        ),
        0.15,
        math.pi * 0.75,
        false,
        faceInk,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TslAvatarPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.entry != entry;
}
