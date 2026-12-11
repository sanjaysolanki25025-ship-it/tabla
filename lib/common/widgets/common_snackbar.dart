import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import 'common_sized_box.dart';
import 'common_text.dart';

enum CommonSnackBarType {
  info,
  success,
  error,
}

abstract final class CommonSnackBar {
  static void show(
    BuildContext context, {
    required String message,
    CommonSnackBarType type = CommonSnackBarType.info,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 2),
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    messenger.removeCurrentSnackBar();

    final accentColor = switch (type) {
      CommonSnackBarType.success => AppColors.accentSuccess,
      CommonSnackBarType.error => AppColors.recordRed,
      CommonSnackBarType.info => AppColors.accentGold,
    };

    final iconData = switch (type) {
      CommonSnackBarType.success => Icons.check_circle_rounded,
      CommonSnackBarType.error => Icons.error_rounded,
      CommonSnackBarType.info => Icons.graphic_eq_rounded,
    };

    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceElevated,
        elevation: 6,
        duration: duration,
        margin: EdgeInsets.symmetric(horizontal: 24.w, vertical: 10.h),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
          side: BorderSide(color: accentColor, width: 1),
        ),
        content: Row(
          children: [
            Icon(iconData, color: accentColor, size: 18.h),
            const SBW10(),
            Expanded(
              child: CommonText(
                message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMedium,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SBW10(),
              TextButton(
                onPressed: () {
                  messenger.hideCurrentSnackBar();
                  onAction();
                },
                style: TextButton.styleFrom(
                  foregroundColor: accentColor,
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: CommonText(
                  actionLabel,
                  style: AppTextStyles.bodyMedium,
                  color: accentColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static void info(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    show(
      context,
      message: message,
      type: CommonSnackBarType.info,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void success(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    show(
      context,
      message: message,
      type: CommonSnackBarType.success,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void error(
    BuildContext context,
    String message,
  ) {
    show(
      context,
      message: message,
      type: CommonSnackBarType.error,
      duration: const Duration(seconds: 3),
    );
  }
}
