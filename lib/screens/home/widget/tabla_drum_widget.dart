import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_colors.dart';
import '../../../common/widgets/common_image.dart';
import '../model/tabla_instrument.dart';

class TablaDrumWidget extends StatefulWidget {
  const TablaDrumWidget({
    super.key,
    required this.side,
    required this.size,
    required this.hitCount,
    this.pressSensitivity = 0.75,
    this.highlightedZones = const {},
  });

  final TablaDrumSide side;
  final double size;
  final int hitCount;
  final double pressSensitivity;
  final Set<TablaSoundZone> highlightedZones;

  @override
  State<TablaDrumWidget> createState() => _TablaDrumWidgetState();
}

class _TablaDrumWidgetState extends State<TablaDrumWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;

  double get _normalizedSensitivity => widget.pressSensitivity.clamp(0.2, 1.0);

  Duration get _attackDuration =>
      Duration(milliseconds: (80 - (40 * _normalizedSensitivity)).round());

  Duration get _releaseDuration =>
      Duration(milliseconds: (90 - (30 * _normalizedSensitivity)).round());

  double get _pressedScale => 1.0 - (0.025 + (0.065 * _normalizedSensitivity));

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: _attackDuration,
      reverseDuration: _releaseDuration,
    )..addStatusListener(_handlePressStatus);
  }

  void _handlePressStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      _pressController.reverse();
    }
  }

  @override
  void didUpdateWidget(covariant TablaDrumWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pressSensitivity != oldWidget.pressSensitivity) {
      _pressController
        ..duration = _attackDuration
        ..reverseDuration = _releaseDuration;
    }
    if (widget.hitCount > oldWidget.hitCount) {
      _triggerPressAnimation();
    }
  }

  void _triggerPressAnimation() {
    _pressController.forward(from: 0.0);
  }

  @override
  void dispose() {
    _pressController.removeStatusListener(_handlePressStatus);
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layers = widget.side == TablaDrumSide.left
        ? TablaSoundZone.leftDrumLayersTopToBottom.reversed
        : TablaSoundZone.rightDrumLayersTopToBottom.reversed;

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _pressController,
        builder: (context, child) {
          final t = Curves.easeOut.transform(_pressController.value);
          final scale = 1.0 + ((_pressedScale - 1.0) * t);
          return Transform.scale(scale: scale, child: child);
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (final layer in layers)
              _buildLayer(
                layer,
                isHighlighted: widget.highlightedZones.contains(layer),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLayer(TablaSoundZone layer, {required bool isHighlighted}) {
    final image = CommonImage(
      key: ValueKey('drum_layer_${layer.name}'),
      imagePath: layer.imageAsset,
      width: widget.size,
      height: widget.size,
      fit: BoxFit.fill,
      semanticLabel: layer.semanticLabel,
    );

    if (!isHighlighted) return image;

    return ColorFiltered(
      key: ValueKey('drum_layer_highlighted_${layer.name}'),
      colorFilter: const ColorFilter.mode(
        AppColors.lessonHighlightOverlay,
        BlendMode.srcATop,
      ),
      child: image,
    );
  }
}
