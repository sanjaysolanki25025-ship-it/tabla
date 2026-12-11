import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_ad_ids.dart';
import '../../../common/constants/app_colors.dart';
import '../../../common/constants/app_images.dart';
import '../../../common/constants/app_strings.dart';
import '../../../common/constants/app_text_styles.dart';
import '../../../common/localization/app_language.dart';
import '../../../common/localization/app_localization.dart';
import '../../../common/widgets/common_image.dart';
import '../../../common/widgets/common_native_ad.dart';
import '../../../common/widgets/common_sized_box.dart';
import '../../../common/widgets/common_text.dart';
import '../../../data/helpers/firebase_helper.dart';
import '../bloc/language_bloc.dart';

class LanguageContent extends StatelessWidget {
  const LanguageContent({super.key});

  @override
  Widget build(BuildContext context) {
    AppLocalization.watch(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        const Opacity(
          opacity: 0.24,
          child: CommonImage(
            imagePath: AppStrings.backgroundImageAsset,
            fit: BoxFit.cover,
          ),
        ),
        const ColoredBox(color: AppColors.overlayScrim),
        BlocBuilder<LanguageBloc, LanguageState>(
          builder: (context, state) {
            return Column(
              children: [
                _LanguageHeaderBar(
                  isFromSettings: state.isFromSettings,
                  selectedLanguage: state.selectedLanguage,
                  onBack: () {
                    context.read<LanguageBloc>().add(
                      CancelLanguageSelectionEvent(),
                    );
                    Navigator.of(context).maybePop(false);
                  },
                ),
                Expanded(
                  child: SafeArea(
                    top: false,
                    bottom: false,
                    child: GridView.builder(
                      key: const Key('language_grid'),
                      padding: EdgeInsets.symmetric(
                        horizontal: 18.w,
                        vertical: 10.h,
                      ),
                      itemCount: AppLanguage.values.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 8.h,
                        crossAxisSpacing: 10.w,
                        childAspectRatio: 3.6,
                      ),
                      itemBuilder: (context, index) {
                        final language = AppLanguage.values[index];
                        final isSelected = language == state.selectedLanguage;
                        return _LanguageCard(
                          key: Key('language_item_${language.code}'),
                          language: language,
                          isSelected: isSelected,
                          onTap: () {
                            context.read<LanguageBloc>().add(
                              SelectLanguageEvent(language),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
                _LanguageBottomBar(
                  isFromSettings: state.isFromSettings,
                  isSaving: state.status == LanguageStatus.saving,
                  onConfirm: () {
                    context.read<LanguageBloc>().add(ConfirmLanguageEvent());
                  },
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _LanguageHeaderBar extends StatelessWidget {
  const _LanguageHeaderBar({
    required this.isFromSettings,
    required this.selectedLanguage,
    required this.onBack,
  });

  final bool isFromSettings;
  final AppLanguage selectedLanguage;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 44.h,
      decoration: const BoxDecoration(
        color: AppColors.topBarBackdrop,
        border: Border(
          bottom: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Opacity(
            opacity: 0.45,
            child: CommonImage(
              imagePath: AppStrings.headerBackgroundImageAsset,
              fit: BoxFit.fill,
            ),
          ),
          SafeArea(
            top: false,
            bottom: false,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w),
              child: Row(
                children: [
                  if (isFromSettings) ...[
                    Tooltip(
                      message: AppStrings.backLabel,
                      child: InkWell(
                        key: const Key('language_back_button'),
                        onTap: onBack,
                        borderRadius: BorderRadius.circular(16.r),
                        child: Container(
                          width: 30.h,
                          height: 30.h,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceDark,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.textPrimary,
                            size: 16.h,
                          ),
                        ),
                      ),
                    ),
                    const SBW10(),
                  ] else ...[
                    Container(
                      width: 26.h,
                      height: 26.h,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceDark,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.accentGold),
                      ),
                      child: const ClipOval(
                        child: CommonImage(
                          imagePath: AppImages.appIcon,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SBW10(),
                  ],
                  Icon(
                    Icons.translate_rounded,
                    color: AppColors.accentGold,
                    size: 18.h,
                  ),
                  const SBW10(),
                  Expanded(
                    child: CommonText(
                      AppStrings.languageSelectionTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.screenHeader,
                    ),
                  ),
                  const SBW10(),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: AppColors.accentGold),
                    ),
                    child: CommonText(
                      '${selectedLanguage.nativeName} • ${selectedLanguage.badgeCode}',
                      style: AppTextStyles.compactBadgeLabel,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    super.key,
    required this.language,
    required this.isSelected,
    required this.onTap,
  });

  final AppLanguage language;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.surfaceElevated
              : AppColors.secondaryBackground,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: isSelected ? AppColors.accentGold : AppColors.borderSubtle,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 30.h,
              height: 30.h,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.accentGold
                    : AppColors.surfaceDark,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? AppColors.accentAmber
                      : AppColors.borderSubtle,
                ),
              ),
              child: CommonText(
                language.badgeCode,
                style: AppTextStyles.compactBadgeLabel,
                color: isSelected
                    ? AppColors.primaryBackground
                    : AppColors.accentAmber,
              ),
            ),
            const SBW10(),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  CommonText(
                    language.nativeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cardTitle,
                    color: isSelected
                        ? AppColors.accentAmber
                        : AppColors.textPrimary,
                  ),
                  CommonText(
                    language.englishName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cardSubtitle,
                  ),
                ],
              ),
            ),
            const SBW5(),
            if (isSelected)
              Icon(
                Icons.check_circle_rounded,
                color: AppColors.accentAmber,
                size: 18.h,
              )
            else
              Icon(
                Icons.radio_button_unchecked_rounded,
                color: AppColors.textMuted,
                size: 18.h,
              ),
          ],
        ),
      ),
    );
  }
}

class _LanguageBottomBar extends StatelessWidget {
  const _LanguageBottomBar({
    required this.isFromSettings,
    required this.isSaving,
    required this.onConfirm,
  });

  final bool isFromSettings;
  final bool isSaving;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final firebaseService = TablaFirebaseScope.of(context);

    return Container(
      width: double.infinity,
      height: 64.h,
      decoration: const BoxDecoration(
        color: AppColors.topBarBackdrop,
        border: Border(
          top: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Row(
          children: [
            Expanded(
              child: ListenableBuilder(
                listenable: Listenable.merge([
                  firebaseService.adEnabledListenable,
                  firebaseService.onboardingAdEnabledListenable,
                ]),
                builder: (context, _) {
                  final showAd =
                      firebaseService.isAdEnabled &&
                      (isFromSettings || firebaseService.isOnboardingAdEnabled);
                  if (!showAd) {
                    return const SBShrink();
                  }
                  return CommonNativeAd(
                    key: const ValueKey(NativeAdSlot.languageSelection),
                    slot: NativeAdSlot.languageSelection,
                    height: 64.h,
                  );
                },
              ),
            ),
            Padding(
              padding: EdgeInsets.only(right: 18.w),
              child: InkWell(
                key: const Key('language_confirm_button'),
                onTap: isSaving ? null : onConfirm,
                borderRadius: BorderRadius.circular(18.r),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 18.w,
                    vertical: 7.h,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.accentGold, AppColors.accentAmber],
                    ),
                    borderRadius: BorderRadius.circular(18.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CommonText(
                        isFromSettings
                            ? AppStrings.languageSaveLabel
                            : AppStrings.languageContinueLabel,
                        style: AppTextStyles.buttonLabel,
                        color: AppColors.primaryBackground,
                        fontWeight: FontWeight.w700,
                      ),
                      const SBW5(),
                      Icon(
                        isFromSettings
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded,
                        color: AppColors.primaryBackground,
                        size: 16.h,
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
}
