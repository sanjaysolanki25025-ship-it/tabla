import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_ad_ids.dart';
import '../../../common/constants/app_colors.dart';
import '../../../common/constants/app_images.dart';
import '../../../common/constants/app_strings.dart';
import '../../../common/constants/app_text_styles.dart';
import '../../../common/localization/app_localization.dart';
import '../../../common/widgets/common_image.dart';
import '../../../common/widgets/common_native_ad.dart';
import '../../../common/widgets/common_sized_box.dart';
import '../../../common/widgets/common_text.dart';
import '../../../data/helpers/firebase_helper.dart';
import '../bloc/onboarding_bloc.dart';
import '../model/onboarding_page_model.dart';

class OnboardingContent extends StatefulWidget {
  const OnboardingContent({super.key});

  @override
  State<OnboardingContent> createState() => _OnboardingContentState();
}

class _OnboardingContentState extends State<OnboardingContent> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _animateToPage(int index) {
    if (!_pageController.hasClients) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    AppLocalization.watch(context);
    final pages = OnboardingPageModel.pages;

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
        BlocBuilder<OnboardingBloc, OnboardingState>(
          builder: (context, state) {
            return Column(
              children: [
                Expanded(
                  child: SafeArea(
                    bottom: false,
                    child: PageView.builder(
                      key: const Key('onboarding_page_view'),
                      controller: _pageController,
                      itemCount: pages.length,
                      onPageChanged: (index) {
                        context.read<OnboardingBloc>().add(
                          OnboardingPageChangedEvent(index),
                        );
                      },
                      itemBuilder: (context, index) {
                        return _OnboardingSlide(page: pages[index]);
                      },
                    ),
                  ),
                ),
                _OnboardingBottomBar(
                  currentPage: state.currentPage,
                  totalPages: pages.length,
                  isLastPage: state.isLastPage,
                  isCompleting: state.status == OnboardingStatus.completing,
                  onSelectPage: _animateToPage,
                  onNext: () => _animateToPage(state.currentPage + 1),
                  onGetStarted: () => context.read<OnboardingBloc>().add(
                    CompleteOnboardingEvent(),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({required this.page});

  final OnboardingPageModel page;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 6.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 10,
            child: Center(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceDark,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(color: AppColors.accentGold),
                      ),
                      child: CommonText(
                        page.badge,
                        style: AppTextStyles.eyebrowBadge,
                      ),
                    ),
                    const SBH5(),
                    CommonText(
                      page.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.heroTitle,
                    ),
                    const SBH5(),
                    CommonText(
                      page.subtitle,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.heroSubtitle,
                    ),
                    const SBH7(),
                    for (int i = 0; i < page.features.length; i++) ...[
                      _OnboardingFeatureRow(feature: page.features[i]),
                      if (i < page.features.length - 1) const SBH5(),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SBW15(),
          Expanded(
            flex: 10,
            child: _OnboardingShowcaseCard(page: page),
          ),
        ],
      ),
    );
  }
}

class _OnboardingFeatureRow extends StatelessWidget {
  const _OnboardingFeatureRow({required this.feature});

  final OnboardingFeatureItem feature;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 22.h,
          height: 22.h,
          decoration: BoxDecoration(
            color: AppColors.surfaceDark,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.accentGold),
          ),
          child: Icon(
            feature.icon,
            color: AppColors.accentAmber,
            size: 12.h,
          ),
        ),
        const SBW10(),
        Expanded(
          child: CommonText(
            feature.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _OnboardingShowcaseCard extends StatelessWidget {
  const _OnboardingShowcaseCard({required this.page});

  final OnboardingPageModel page;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.secondaryBackground,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17.r),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const Opacity(
              opacity: 0.3,
              child: CommonImage(
                imagePath: AppImages.background,
                fit: BoxFit.cover,
              ),
            ),
            const ColoredBox(color: AppColors.overlayScrim),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Column(
                    children: [
                      if (!page.isGuidedLessonSlide)
                        _SlideOneTopAccents()
                      else
                        _SlideTwoTopBadges(),
                      Expanded(
                        child: Center(
                          child: !page.isGuidedLessonSlide
                              ? _DualTablaShowcase(
                                  maxWidth: constraints.maxWidth,
                                  maxHeight: constraints.maxHeight - 54.h,
                                )
                              : _GuidedDrumShowcase(
                                  maxWidth: constraints.maxWidth,
                                  maxHeight: constraints.maxHeight - 54.h,
                                ),
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceDark,
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(color: AppColors.accentGold),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              page.isGuidedLessonSlide
                                  ? Icons.auto_awesome_rounded
                                  : Icons.graphic_eq_rounded,
                              color: AppColors.accentAmber,
                              size: 13.h,
                            ),
                            const SBW5(),
                            Flexible(
                              child: CommonText(
                                page.showcaseLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.compactBadgeLabel,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideOneTopAccents extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        CommonImage(
          imagePath: AppImages.padTopLeftBright,
          width: 26.w,
          height: 20.h,
          fit: BoxFit.contain,
        ),
        CommonImage(
          imagePath: AppImages.padTopCenterBright,
          width: 26.w,
          height: 20.h,
          fit: BoxFit.contain,
        ),
        CommonImage(
          imagePath: AppImages.padTopRightBright,
          width: 26.w,
          height: 20.h,
          fit: BoxFit.contain,
        ),
      ],
    );
  }
}

class _SlideTwoTopBadges extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
          decoration: BoxDecoration(
            color: AppColors.surfaceDark,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7.h,
                height: 7.h,
                decoration: const BoxDecoration(
                  color: AppColors.difficultyGreen,
                  shape: BoxShape.circle,
                ),
              ),
              const SBW5(),
              Container(
                width: 7.h,
                height: 7.h,
                decoration: const BoxDecoration(
                  color: AppColors.difficultyYellow,
                  shape: BoxShape.circle,
                ),
              ),
              const SBW5(),
              Container(
                width: 7.h,
                height: 7.h,
                decoration: const BoxDecoration(
                  color: AppColors.difficultyRed,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
        CommonImage(
          imagePath: AppImages.listen,
          width: 72.w,
          height: 22.h,
          fit: BoxFit.contain,
        ),
      ],
    );
  }
}

class _DualTablaShowcase extends StatelessWidget {
  const _DualTablaShowcase({
    required this.maxWidth,
    required this.maxHeight,
  });

  final double maxWidth;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final drumSize = math.max(
      76.0,
      math.min(maxWidth * 0.45, maxHeight * 0.94),
    );

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
        SBBox(
          width: drumSize,
          height: drumSize,
          child: Stack(
            fit: StackFit.expand,
            children: const [
              CommonImage(imagePath: AppImages.tablaLeftMain),
              CommonImage(imagePath: AppImages.tablaLeftMid),
              CommonImage(imagePath: AppImages.tablaLeftInner),
            ],
          ),
        ),
        const SBW10(),
        SBBox(
          width: drumSize * 0.94,
          height: drumSize * 0.94,
          child: Stack(
            fit: StackFit.expand,
            children: const [
              CommonImage(imagePath: AppImages.tablaRightMain),
              CommonImage(imagePath: AppImages.tablaRightMid),
              CommonImage(imagePath: AppImages.tablaRightInner),
            ],
          ),
        ),
      ],
      ),
    );
  }
}

class _GuidedDrumShowcase extends StatelessWidget {
  const _GuidedDrumShowcase({
    required this.maxWidth,
    required this.maxHeight,
  });

  final double maxWidth;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final drumSize = math.max(
      76.0,
      math.min(maxWidth * 0.54, maxHeight * 0.9),
    );

    return SBBox(
      width: drumSize + 20.w,
      height: drumSize + 10.h,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: drumSize,
            height: drumSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: AppColors.lessonHighlightGlow,
                  blurRadius: 22,
                  spreadRadius: 4,
                ),
              ],
              border: Border.all(
                color: AppColors.lessonHighlight,
                width: 2.2,
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: const [
                CommonImage(imagePath: AppImages.tablaRightMain),
                CommonImage(imagePath: AppImages.tablaRightMid),
                CommonImage(
                  imagePath: AppImages.tablaRightInner,
                  color: AppColors.lessonHighlightOverlay,
                  colorBlendMode: BlendMode.srcATop,
                ),
              ],
            ),
          ),
          Positioned(
            right: 4.w,
            bottom: 4.h,
            child: Container(
              width: 30.h,
              height: 30.h,
              padding: EdgeInsets.all(4.h),
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.lessonHighlight),
              ),
              child: const CommonImage(
                imagePath: AppImages.guiaIcon,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingBottomBar extends StatelessWidget {
  const _OnboardingBottomBar({
    required this.currentPage,
    required this.totalPages,
    required this.isLastPage,
    required this.isCompleting,
    required this.onSelectPage,
    required this.onNext,
    required this.onGetStarted,
  });

  final int currentPage;
  final int totalPages;
  final bool isLastPage;
  final bool isCompleting;
  final ValueChanged<int> onSelectPage;
  final VoidCallback onNext;
  final VoidCallback onGetStarted;

  @override
  Widget build(BuildContext context) {
    final firebaseService = TablaFirebaseScope.of(context);
    final activeSlot = currentPage == 0
        ? NativeAdSlot.onboardingPage1
        : NativeAdSlot.onboardingPage2;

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
            Padding(
              padding: EdgeInsets.only(left: 20.w),
              child: Row(
                children: List.generate(totalPages, (index) {
                  final isActive = index == currentPage;
                  return Padding(
                    padding: EdgeInsets.only(right: 6.w),
                    child: InkWell(
                      key: Key('onboarding_indicator_$index'),
                      onTap: () => onSelectPage(index),
                      borderRadius: BorderRadius.circular(8.r),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: isActive ? 24.w : 8.w,
                        height: 8.h,
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.accentGold
                              : AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(8.r),
                          border: Border.all(
                            color: isActive
                                ? AppColors.accentAmber
                                : AppColors.borderSubtle,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: Listenable.merge([
                  firebaseService.adEnabledListenable,
                  firebaseService.onboardingAdEnabledListenable,
                ]),
                builder: (context, _) {
                  final showOnboardingAds =
                      firebaseService.isAdEnabled &&
                      firebaseService.isOnboardingAdEnabled;
                  if (!showOnboardingAds) {
                    return const SBShrink();
                  }
                  return CommonNativeAd(
                    key: ValueKey(activeSlot),
                    slot: activeSlot,
                    height: 64.h,
                  );
                },
              ),
            ),
            Padding(
              padding: EdgeInsets.only(right: 20.w),
              child: !isLastPage
                  ? Tooltip(
                      message: AppStrings.onboardingNextLabel,
                      child: InkWell(
                        key: const Key('onboarding_next_button'),
                        onTap: onNext,
                        borderRadius: BorderRadius.circular(18.r),
                        child: Container(
                          width: 46.w,
                          height: 38.h,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceDark,
                            borderRadius: BorderRadius.circular(18.r),
                            border: Border.all(color: AppColors.accentGold),
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            color: AppColors.accentAmber,
                            size: 19.h,
                          ),
                        ),
                      ),
                    )
                  : Tooltip(
                      message: AppStrings.onboardingGetStartedLabel,
                      child: InkWell(
                        key: const Key('onboarding_get_started_button'),
                        onTap: isCompleting ? null : onGetStarted,
                        borderRadius: BorderRadius.circular(18.r),
                        child: Container(
                          width: 50.w,
                          height: 38.h,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.accentGold,
                                AppColors.accentAmber,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(18.r),
                          ),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: AppColors.primaryBackground,
                            size: 22.h,
                          ),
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
