import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/meeting_model.dart';
import '../models/sign_language_type.dart';
import '../providers/language_provider.dart';
import '../theme/app_theme.dart';
import 'meeting_sign_panel.dart';

class InterpreterWindow extends StatefulWidget {
  final Participant? interpreter;
  final SignLanguageType selectedSignLanguage;

  const InterpreterWindow({
    super.key,
    required this.interpreter,
    required this.selectedSignLanguage,
  });

  @override
  State<InterpreterWindow> createState() => _InterpreterWindowState();
}

class _InterpreterWindowState extends State<InterpreterWindow> {
  Offset? _position;
  double _width = 220;
  double _height = 150;
  bool _showAvatar = true;

  void _move(
    Offset delta, {
    required Offset current,
    required double maxLeft,
    required double maxTop,
  }) {
    final start = _position ?? current;
    setState(() {
      _position = Offset(
        (start.dx + delta.dx).clamp(0, maxLeft).toDouble(),
        (start.dy + delta.dy).clamp(0, maxTop).toDouble(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LanguageProvider>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final canvasWidth = constraints.maxWidth;
        final canvasHeight = constraints.maxHeight;
        final widthLimit = math.min(320.0, canvasWidth);
        final minWidth = math.min(160.0, widthLimit);
        final width = _width.clamp(minWidth, widthLimit).toDouble();
        final heightLimit = math.max(
          math.min(110.0, canvasHeight),
          math.min(230.0, canvasHeight - 80),
        );
        final minHeight = math.min(110.0, heightLimit);
        final height = _height.clamp(minHeight, heightLimit).toDouble();
        final maxLeft = math.max(0.0, canvasWidth - width);
        final bottomReserve = math.min(120.0, canvasHeight - height);
        final maxTop = math.max(0.0, canvasHeight - height - bottomReserve);
        final initialPosition = Offset(
          maxLeft > 12 ? maxLeft - 12 : 0,
          math.min(88, maxTop),
        );
        final position = _position ?? initialPosition;
        final left = position.dx.clamp(0, maxLeft).toDouble();
        final top = position.dy.clamp(0, maxTop).toDouble();

        return Stack(
          children: [
            Positioned(
              left: left,
              top: top,
              width: width,
              height: height,
              child: Container(
                key: const ValueKey('interpreter-window'),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.teal, width: 2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x2617324D),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    GestureDetector(
                      key: const ValueKey('interpreter-window-drag-handle'),
                      behavior: HitTestBehavior.opaque,
                      onPanUpdate: (details) => _move(
                        details.delta,
                        current: Offset(left, top),
                        maxLeft: maxLeft,
                        maxTop: maxTop,
                      ),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        color: AppColors.navy,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.back_hand,
                              color: AppColors.gold,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                widget.selectedSignLanguage.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            Tooltip(
                              message: language.t(
                                _showAvatar
                                    ? 'Onyesha video ya mkalimani'
                                    : 'Onyesha alama za TSL',
                                _showAvatar
                                    ? 'Show live interpreter video'
                                    : 'Show TSL sign translation',
                              ),
                              child: IconButton(
                                key: const ValueKey(
                                  'interpreter-window-view-toggle',
                                ),
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints.tightFor(
                                  width: 32,
                                  height: 32,
                                ),
                                onPressed: () =>
                                    setState(() => _showAvatar = !_showAvatar),
                                icon: Icon(
                                  _showAvatar
                                      ? Icons.videocam_outlined
                                      : Icons.auto_awesome,
                                  color: Colors.white,
                                  size: 17,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: _showAvatar
                          ? Padding(
                              padding: const EdgeInsets.all(2),
                              child: const MeetingSignPanel(),
                            )
                          : Padding(
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.videocam_off_outlined,
                                    color: AppColors.muted,
                                    size: 30,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.interpreter?.name ??
                                        language.t(
                                          'Mkalimani TSL',
                                          'TSL interpreter',
                                        ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: AppColors.ink,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    language.t(
                                      'Video ya mkalimani haijaunganishwa',
                                      'Interpreter video is not connected',
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: left + width - 32,
              top: top + height - 32,
              child: GestureDetector(
                key: const ValueKey('interpreter-window-resize-handle'),
                onPanUpdate: (details) {
                  setState(() {
                    _width = (_width + details.delta.dx)
                        .clamp(minWidth, widthLimit)
                        .toDouble();
                    _height = (_height + details.delta.dy)
                        .clamp(minHeight, heightLimit)
                        .toDouble();
                    _position = Offset(left, top);
                  });
                },
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.bottomRight,
                  padding: const EdgeInsets.only(right: 4, bottom: 4),
                  child: const Icon(
                    Icons.drag_handle,
                    color: AppColors.teal,
                    size: 20,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
