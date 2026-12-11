import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_colors.dart';
import '../../../common/widgets/common_image.dart';
import '../../../common/widgets/common_sized_box.dart';
import '../model/tabla_instrument.dart';

class EffectPadWidget extends StatefulWidget {
  const EffectPadWidget({
    super.key,
    required this.zone,
    required this.width,
    required this.height,
    required this.hitCount,
    this.pressSensitivity = 0.75,
    this.isHighlighted = false,
  });

  final TablaSoundZone zone;
  final double width;
  final double height;
  final int hitCount;
  final double pressSensitivity;
  final bool isHighlighted;

  @override
  State<EffectPadWidget> createState() => _EffectPadWidgetState();
}

class _EffectPadWidgetState extends State<EffectPadWidget>
    with TickerProviderStateMixin {
  late final AnimationController _pressController;

  late final AnimationController _glowController;
  late final Animation<double> _glowScaleAnimation;
  late final Animation<double> _glowOpacityAnimation;

  double get _normalizedSensitivity => widget.pressSensitivity.clamp(0.2, 1.0);

  Duration get _attackDuration =>
      Duration(milliseconds: (80 - (40 * _normalizedSensitivity)).round());

  Duration get _releaseDuration =>
      Duration(milliseconds: (95 - (30 * _normalizedSensitivity)).round());

  double get _pressedScale => 1.0 + (0.04 + (0.08 * _normalizedSensitivity));

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: _attackDuration,
      reverseDuration: _releaseDuration,
    )..addStatusListener(_handlePressStatus);

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _glowScaleAnimation = Tween<double>(begin: 1.0, end: 2.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeOut),
    );
    _glowOpacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeOut),
    );
  }

  void _handlePressStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      _pressController.reverse();
    }
  }

  @override
  void didUpdateWidget(covariant EffectPadWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pressSensitivity != oldWidget.pressSensitivity) {
      _pressController
        ..duration = _attackDuration
        ..reverseDuration = _releaseDuration;
    }
    if (widget.hitCount > oldWidget.hitCount) {
      _triggerHitAnimations();
    }
  }

  void _triggerHitAnimations() {
    _pressController.forward(from: 0.0);
    _glowController.forward(from: 0.0);
  }

  @override
  void dispose() {
    _pressController.removeStatusListener(_handlePressStatus);
    _pressController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightAsset = widget.zone.brightImageAsset;
    final baseImage = CommonImage(
      key: ValueKey('pad_base_${widget.zone.name}'),
      imagePath: widget.zone.imageAsset,
      width: widget.width,
      height: widget.height,
      fit: BoxFit.fill,
      semanticLabel: widget.zone.semanticLabel,
    );

    final displayedBase = widget.isHighlighted
        ? ColorFiltered(
            key: ValueKey('pad_highlighted_${widget.zone.name}'),
            colorFilter: const ColorFilter.mode(
              AppColors.lessonHighlightOverlay,
              BlendMode.srcATop,
            ),
            child: baseImage,
          )
        : baseImage;

    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _pressController,
            builder: (context, child) {
              final t = Curves.easeOut.transform(_pressController.value);
              final scale = 1.0 + ((_pressedScale - 1.0) * t);
              return Transform.scale(scale: scale, child: child);
            },
            child: displayedBase,
          ),
          if (brightAsset != null)
            AnimatedBuilder(
              animation: _glowController,
              builder: (context, child) {
                if (!_glowController.isAnimating &&
                    _glowController.value == 0.0) {
                  return const SBShrink();
                }
                return Opacity(
                  opacity:
                      (_glowOpacityAnimation.value * _normalizedSensitivity)
                          .clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: _glowScaleAnimation.value,
                    child: child,
                  ),
                );
              },
              child: CommonImage(
                imagePath: brightAsset,
                width: widget.width,
                height: widget.height,
                fit: BoxFit.fill,
              ),
            ),
        ],
      ),
    );
  }
}
