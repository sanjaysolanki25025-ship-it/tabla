import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';

abstract final class AppTextStyles {
  static TextStyle get screenHeader => TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14.sp,
    fontWeight: FontWeight.w700,
  );

  static TextStyle get topBarTitle => TextStyle(
    color: AppColors.textPrimary,
    fontSize: 12.5.sp,
    fontWeight: FontWeight.w700,
  );

  static TextStyle get dialogHeading => TextStyle(
    color: AppColors.textPrimary,
    fontSize: 15.sp,
    fontWeight: FontWeight.w700,
  );

  static TextStyle get dialogTitle => TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14.sp,
    fontWeight: FontWeight.w800,
  );

  static TextStyle get cardTitle => TextStyle(
    color: AppColors.textPrimary,
    fontSize: 13.sp,
    fontWeight: FontWeight.w600,
  );

  static TextStyle get cardTitleBold => TextStyle(
    color: AppColors.textPrimary,
    fontSize: 13.5.sp,
    fontWeight: FontWeight.w700,
  );

  static TextStyle get cardSubtitle => TextStyle(
    color: AppColors.textSecondary,
    fontSize: 10.5.sp,
    fontWeight: FontWeight.w400,
  );

  static TextStyle get bodyMedium => TextStyle(
    color: AppColors.textPrimary,
    fontSize: 12.sp,
    fontWeight: FontWeight.w500,
  );

  static TextStyle get bodySmall => TextStyle(
    color: AppColors.textSecondary,
    fontSize: 11.sp,
    fontWeight: FontWeight.w400,
  );

  static TextStyle get badgeLabel => TextStyle(
    color: AppColors.accentAmber,
    fontSize: 10.5.sp,
    fontWeight: FontWeight.w700,
  );

  static TextStyle get compactBadgeLabel => TextStyle(
    color: AppColors.accentAmber,
    fontSize: 10.sp,
    fontWeight: FontWeight.w700,
  );

  static TextStyle get chipLabel => TextStyle(
    color: AppColors.textSecondary,
    fontSize: 11.5.sp,
    fontWeight: FontWeight.w500,
  );

  static TextStyle get buttonLabel => TextStyle(
    color: AppColors.textPrimary,
    fontSize: 11.5.sp,
    fontWeight: FontWeight.w600,
  );

  static TextStyle get statValue => TextStyle(
    color: AppColors.accentAmber,
    fontSize: 12.sp,
    fontWeight: FontWeight.w700,
  );

  static TextStyle get statLabel => TextStyle(
    color: AppColors.textMuted,
    fontSize: 9.5.sp,
    fontWeight: FontWeight.w400,
  );

  static TextStyle get inputText => TextStyle(
    color: AppColors.textPrimary,
    fontSize: 12.sp,
    fontWeight: FontWeight.w400,
  );

  static TextStyle get inputHint => TextStyle(
    color: AppColors.textMuted,
    fontSize: 12.sp,
    fontWeight: FontWeight.w400,
  );

  static TextStyle get heroTitle => TextStyle(
    color: AppColors.textPrimary,
    fontSize: 20.sp,
    fontWeight: FontWeight.w800,
    height: 1.18,
  );

  static TextStyle get heroSubtitle => TextStyle(
    color: AppColors.textSecondary,
    fontSize: 11.5.sp,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  static TextStyle get eyebrowBadge => TextStyle(
    color: AppColors.accentAmber,
    fontSize: 9.5.sp,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.0,
  );
}
