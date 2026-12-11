import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_strings.dart';

class OnboardingFeatureItem {
  const OnboardingFeatureItem({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;
}

class OnboardingPageModel {
  const OnboardingPageModel({
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.features,
    required this.showcaseLabel,
    required this.isGuidedLessonSlide,
  });

  final String badge;
  final String title;
  final String subtitle;
  final List<OnboardingFeatureItem> features;
  final String showcaseLabel;
  final bool isGuidedLessonSlide;

  static List<OnboardingPageModel> get pages => [
    OnboardingPageModel(
      badge: AppStrings.onboardingBadge1,
      title: AppStrings.onboardingTitle1,
      subtitle: AppStrings.onboardingSubtitle1,
      features: [
        OnboardingFeatureItem(
          icon: Icons.touch_app_rounded,
          label: AppStrings.onboardingFeature1A,
        ),
        OnboardingFeatureItem(
          icon: Icons.music_note_rounded,
          label: AppStrings.onboardingFeature1B,
        ),
        OnboardingFeatureItem(
          icon: Icons.fiber_manual_record_rounded,
          label: AppStrings.onboardingFeature1C,
        ),
      ],
      showcaseLabel: AppStrings.onboardingShowcaseLabel1,
      isGuidedLessonSlide: false,
    ),
    OnboardingPageModel(
      badge: AppStrings.onboardingBadge2,
      title: AppStrings.onboardingTitle2,
      subtitle: AppStrings.onboardingSubtitle2,
      features: [
        OnboardingFeatureItem(
          icon: Icons.headphones_rounded,
          label: AppStrings.onboardingFeature2A,
        ),
        OnboardingFeatureItem(
          icon: Icons.school_rounded,
          label: AppStrings.onboardingFeature2B,
        ),
        OnboardingFeatureItem(
          icon: Icons.tune_rounded,
          label: AppStrings.onboardingFeature2C,
        ),
      ],
      showcaseLabel: AppStrings.onboardingShowcaseLabel2,
      isGuidedLessonSlide: true,
    ),
  ];
}
