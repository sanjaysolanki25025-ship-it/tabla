import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import 'common_sized_box.dart';

class CommonImage extends StatelessWidget {
  const CommonImage({
    super.key,
    required this.imagePath,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.borderRadius,
    this.color,
    this.colorBlendMode,
    this.semanticLabel,
    this.fallbackWidget,
  });

  final String imagePath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final BorderRadiusGeometry? borderRadius;
  final Color? color;
  final BlendMode? colorBlendMode;
  final String? semanticLabel;
  final Widget? fallbackWidget;

  @override
  Widget build(BuildContext context) {
    Widget imageWidget = Image.asset(
      imagePath,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      color: color,
      colorBlendMode: colorBlendMode,
      semanticLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
      errorBuilder: (context, error, stackTrace) {
        return fallbackWidget ??
            SBBox(
              width: width,
              height: height,
              child: const Icon(
                Icons.broken_image_outlined,
                color: AppColors.textMuted,
              ),
            );
      },
    );

    if (borderRadius != null) {
      imageWidget = ClipRRect(
        borderRadius: borderRadius!,
        child: imageWidget,
      );
    }

    return imageWidget;
  }
}
