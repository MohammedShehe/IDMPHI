// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../services/sign_library.dart';
import '../services/sign_playback_controller.dart';
import '../theme/app_theme.dart';

/// Shows illustrated Tanzanian Sign Language pictures one after another with
/// a caption, progress bar, timeline and playback controls.
class SignPlayer extends StatefulWidget {
  final SignPlaybackController controller;

  /// A small layout without timeline and controls, used inside the meeting
  /// room's floating interpreter window.
  final bool compact;
  final bool swahili;
  final String? idleTitle;
  final String? idleHint;

  /// Optional button shown in the empty state (for example "start listening").
  final Widget? idleAction;

  const SignPlayer({
    super.key,
    required this.controller,
    this.compact = false,
    this.swahili = true,
    this.idleTitle,
    this.idleHint,
    this.idleAction,
  });

  @override
  State<SignPlayer> createState() => _SignPlayerState();
}

class _SignPlayerState extends State<SignPlayer> {
  static const double _thumbWidth = 68;
  final ScrollController _timelineScroll = ScrollController();

  String _t(String sw, String en) => widget.swahili ? sw : en;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant SignPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _timelineScroll.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    final controller = widget.controller;
    // Warm the image cache for the next pictures so there is no flicker.
    final steps = controller.steps;
    for (
      var i = controller.currentIndex;
      i < controller.currentIndex + 4;
      i++
    ) {
      if (i < 0 || i >= steps.length) continue;
      precacheImage(AssetImage(steps[i].asset.assetPath), context).catchError((
        Object _,
      ) {
        // A missing picture is handled by the Image errorBuilder.
      });
    }
    if (_timelineScroll.hasClients && controller.currentIndex >= 0) {
      final viewport = _timelineScroll.position.viewportDimension;
      final target =
          controller.currentIndex * _thumbWidth - (viewport - _thumbWidth) / 2;
      _timelineScroll.animateTo(
        target.clamp(0.0, _timelineScroll.position.maxScrollExtent),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) =>
          widget.compact ? _buildCompact(context) : _buildFull(context),
    );
  }

  // ---------------------------------------------------------------- full

  Widget _buildFull(BuildContext context) {
    final controller = widget.controller;
    final step = controller.current;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140D2132),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
            child: Row(
              children: [
                _statusPill(),
                const Spacer(),
                if (controller.length > 0)
                  Text(
                    '${controller.currentIndex + 1} / ${controller.length}',
                    key: const ValueKey('sign-player-counter'),
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                _speedMenu(),
              ],
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE6EDF2)),
              ),
              child: AspectRatio(
                aspectRatio: 1.25,
                child: _stage(step, compact: false),
              ),
            ),
          ),
          _captionBlock(step),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _progressBar(),
          ),
          if (controller.length > 1) ...[
            const SizedBox(height: 10),
            _timeline(),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
            child: _controls(),
          ),
        ],
      ),
    );
  }

  Widget _statusPill() {
    final controller = widget.controller;
    final String label;
    final Color color;
    if (controller.isEmpty) {
      label = _t('Tayari', 'Ready');
      color = AppColors.muted;
    } else if (controller.isPlaying) {
      label = _t('Inaonyesha alama', 'Signing');
      color = AppColors.teal;
    } else if (controller.isFinished) {
      label = _t('Imekamilika', 'Finished');
      color = AppColors.navy;
    } else {
      label = _t('Imesimamishwa', 'Paused');
      color = AppColors.gold;
    }
    return Container(
      key: const ValueKey('sign-player-status'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _speedMenu() {
    final controller = widget.controller;
    return PopupMenuButton<double>(
      key: const ValueKey('sign-player-speed'),
      tooltip: _t('Kasi ya alama', 'Signing speed'),
      initialValue: controller.speed,
      onSelected: controller.setSpeed,
      itemBuilder: (context) => [
        for (final speed in SignPlaybackController.speeds)
          PopupMenuItem<double>(
            value: speed,
            child: Text('${_speedLabel(speed)}×'),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.speed, size: 18, color: AppColors.muted),
            const SizedBox(width: 4),
            Text(
              '${_speedLabel(controller.speed)}×',
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _speedLabel(double speed) =>
      speed == speed.roundToDouble() ? speed.toStringAsFixed(0) : '$speed';

  Widget _stage(SignStep? step, {required bool compact}) {
    final controller = widget.controller;
    if (step == null) {
      return _emptyStage(compact: compact);
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: Padding(
        key: ValueKey<String>('${controller.currentIndex}-${step.asset.id}'),
        padding: EdgeInsets.all(compact ? 2 : 10),
        child: Semantics(
          image: true,
          label: _t('Alama ya ${step.caption}', 'Sign for ${step.caption}'),
          child: Image.asset(
            step.asset.assetPath,
            fit: BoxFit.contain,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
            errorBuilder: (context, error, stackTrace) => Center(
              child: Icon(
                Icons.sign_language,
                size: compact ? 32 : 64,
                color: AppColors.border,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyStage({required bool compact}) {
    final content = Padding(
      padding: EdgeInsets.all(compact ? 6 : 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(compact ? 8 : 16),
            decoration: BoxDecoration(
              color: AppColors.teal.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.sign_language,
              size: compact ? 24 : 44,
              color: AppColors.teal,
            ),
          ),
          SizedBox(height: compact ? 4 : 14),
          Text(
            widget.idleTitle ?? _t('Tayari kutafsiri', 'Ready to translate'),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
              fontSize: compact ? 12 : 17,
            ),
          ),
          if (!compact || widget.idleHint != null) ...[
            const SizedBox(height: 4),
            Text(
              widget.idleHint ??
                  _t(
                    'Sema au andika sentensi ili kuona alama za TSL.',
                    'Speak or type a sentence to see TSL signs.',
                  ),
              textAlign: TextAlign.center,
              maxLines: compact ? 2 : 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: compact ? 10 : 13,
                height: 1.35,
              ),
            ),
          ],
          if (widget.idleAction != null) ...[
            SizedBox(height: compact ? 4 : 10),
            widget.idleAction!,
          ],
        ],
      ),
    );
    return Center(
      // Scales the message down instead of overflowing in tiny windows.
      child: compact
          ? FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(width: 200, child: content),
            )
          : content,
    );
  }

  Widget _captionBlock(SignStep? step) {
    if (step == null) {
      return const SizedBox(height: 14);
    }
    final english = step.asset.englishLabel;
    final said =
        SignLibrary.normalize(step.sourceText) !=
            SignLibrary.normalize(step.caption) &&
        !step.isFingerspelling;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        children: [
          if (step.isFingerspelling)
            _spellingCaption(step)
          else
            Text(
              step.caption,
              key: const ValueKey('sign-player-caption'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
              ),
            ),
          if (english.isNotEmpty && !step.isFingerspelling) ...[
            const SizedBox(height: 2),
            Text(
              english,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 14),
            ),
          ],
          if (said) ...[
            const SizedBox(height: 4),
            Text(
              _t(
                'Ulisema: "${step.sourceText}"',
                'You said: "${step.sourceText}"',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _spellingCaption(SignStep step) {
    final spelling = step.spelling ?? step.caption;
    return Column(
      children: [
        Text(
          _t('HERUFI ZA MKONO', 'FINGERSPELLING'),
          style: const TextStyle(
            color: AppColors.gold,
            fontWeight: FontWeight.w800,
            fontSize: 11,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text.rich(
          key: const ValueKey('sign-player-caption'),
          TextSpan(
            children: [
              for (var i = 0; i < spelling.length; i++)
                TextSpan(
                  text: spelling[i],
                  style: TextStyle(
                    color: i == step.letterIndex
                        ? AppColors.teal
                        : AppColors.border,
                    fontSize: i == step.letterIndex ? 32 : 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3,
                  ),
                ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _progressBar() {
    final controller = widget.controller;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: TweenAnimationBuilder<double>(
        key: ValueKey<String>(
          '${controller.currentIndex}-${controller.isPlaying}-${controller.speed}',
        ),
        tween: Tween<double>(begin: 0, end: controller.isPlaying ? 1 : 0),
        duration: controller.isPlaying
            ? controller.currentDuration
            : Duration.zero,
        builder: (context, value, _) => LinearProgressIndicator(
          value: value,
          minHeight: 4,
          backgroundColor: AppColors.border,
          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.teal),
        ),
      ),
    );
  }

  Widget _timeline() {
    final controller = widget.controller;
    final steps = controller.steps;
    return SizedBox(
      height: 86,
      child: ListView.builder(
        key: const ValueKey('sign-player-timeline'),
        controller: _timelineScroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: steps.length,
        itemExtent: _thumbWidth,
        itemBuilder: (context, index) {
          final step = steps[index];
          final isCurrent = index == controller.currentIndex;
          final isPast = index < controller.currentIndex;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => controller.jumpTo(index),
              child: Opacity(
                opacity: isPast ? 0.55 : 1,
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isCurrent ? AppColors.teal : AppColors.border,
                          width: isCurrent ? 2.5 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Image.asset(
                          step.asset.assetPath,
                          fit: BoxFit.contain,
                          cacheWidth: 120,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.sign_language, size: 20),
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      step.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: isCurrent
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: isCurrent ? AppColors.teal : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _controls() {
    final controller = widget.controller;
    final hasSteps = !controller.isEmpty;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          key: const ValueKey('sign-player-replay'),
          tooltip: _t('Rudia tangu mwanzo', 'Replay from the start'),
          onPressed: hasSteps ? controller.replay : null,
          icon: const Icon(Icons.replay),
        ),
        IconButton(
          key: const ValueKey('sign-player-previous'),
          tooltip: _t('Alama iliyotangulia', 'Previous sign'),
          onPressed: controller.hasPrevious ? controller.previous : null,
          icon: const Icon(Icons.skip_previous),
        ),
        IconButton.filled(
          key: const ValueKey('sign-player-play'),
          tooltip: controller.isPlaying
              ? _t('Simamisha', 'Pause')
              : _t('Cheza', 'Play'),
          onPressed: hasSteps ? controller.togglePlay : null,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.teal,
            foregroundColor: Colors.white,
            minimumSize: const Size(52, 52),
          ),
          icon: Icon(
            controller.isPlaying ? Icons.pause : Icons.play_arrow,
            size: 30,
          ),
        ),
        IconButton(
          key: const ValueKey('sign-player-next'),
          tooltip: _t('Alama inayofuata', 'Next sign'),
          onPressed: hasSteps && !controller.isFinished
              ? controller.next
              : null,
          icon: const Icon(Icons.skip_next),
        ),
        IconButton(
          key: const ValueKey('sign-player-clear'),
          tooltip: _t('Futa mfuatano', 'Clear sequence'),
          onPressed: hasSteps ? controller.clear : null,
          icon: const Icon(Icons.delete_sweep_outlined),
        ),
      ],
    );
  }

  // ------------------------------------------------------------- compact

  Widget _buildCompact(BuildContext context) {
    final controller = widget.controller;
    final step = controller.current;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: controller.isEmpty ? null : controller.togglePlay,
      child: Container(
        color: Colors.white,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: _stage(step, compact: true),
            ),
            if (step != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  color: AppColors.navy,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          step.isFingerspelling
                              ? '${step.spelling ?? step.caption}  ·  ${step.caption}'
                              : step.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Icon(
                        controller.isPlaying
                            ? Icons.pause_circle_outline
                            : Icons.play_circle_outline,
                        color: Colors.white70,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
