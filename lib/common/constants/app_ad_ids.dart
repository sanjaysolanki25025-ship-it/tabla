import 'package:flutter/foundation.dart';

import '../localization/app_language.dart' show AppLanguage;

enum NativeAdSlot {
  onboardingPage1,
  onboardingPage2,
  languageSelection,
  homeTop,
  settingTop,
  recordingTop,
  sensitivityTop,
  lessonsTop,
}

enum InterstitialAdSlot {
  splash,
  onboardingComplete,
  languageComplete,
  backPress,
  lessonCategory,
}

enum RewardedAdSlot {
  lessonUnlock,
}

abstract final class AppAdIds {
  static const String nativeAdFactoryId = 'tabla_bottom_native_ad';

  /// Google official Android Native Advanced test ad unit ID.
  static const String _androidTestNativeAdUnitId =
      'ca-app-pub-3940256099942544/2247696110';

  /// Google official Android Interstitial test ad unit ID.
  static const String _androidTestInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/1033173712';

  /// Google official Android Rewarded test ad unit ID.
  static const String _androidTestRewardedAdUnitId =
      'ca-app-pub-3940256099942544/5224354917';

  // Firebase Remote Config `live_ad` JSON keys
  static const String onboardingPage1NativeKey = 'onboarding_page_1_native_id';
  static const String onboardingPage2NativeKey = 'onboarding_page_2_native_id';
  static const String languageSelectionNativeKey =
      'language_selection_native_id';
  static const String homeTopNativeKey = 'home_top_native_id';
  static const String settingTopNativeKey = 'setting_top_native_id';
  static const String recordingTopNativeKey = 'recording_top_native_id';
  static const String sensitivityTopNativeKey = 'sensitivity_top_native_id';
  static const String lessonsTopNativeKey = 'lessons_top_native_id';

  static const String splashInterstitialKey = 'splash_interstitial_id';
  static const String onboardingCompleteInterstitialKey =
      'onboarding_complete_interstitial_id';
  static const String languageCompleteInterstitialKey =
      'language_complete_interstitial_id';
  static const String backPressInterstitialKey = 'back_press_interstitial_id';
  static const String lessonCategoryInterstitialKey =
      'lesson_category_interstitial_id';

  static const String lessonUnlockRewardedKey = 'lesson_unlock_rewarded_id';

  static Map<String, String> _liveAdIds = const <String, String>{};

  @visibleForTesting
  static bool? debugModeOverrideForTest;

  static bool get _useTestAds => debugModeOverrideForTest ?? kDebugMode;

  static Map<String, String> get liveAdIds => _liveAdIds;

  static void updateLiveAdIds(Map<String, String> ids) {
    final sanitized = <String, String>{};
    for (final entry in ids.entries) {
      final key = entry.key.trim();
      final value = entry.value.trim();
      if (key.isNotEmpty && value.isNotEmpty) {
        sanitized[key] = value;
      }
    }
    _liveAdIds = Map<String, String>.unmodifiable(sanitized);
  }

  static String _resolveId({
    required String key,
    required String testAdUnitId,
  }) {
    if (_useTestAds) {
      return testAdUnitId;
    }
    return _liveAdIds[key] ?? '';
  }

  static String get onboardingPage1NativeId =>
      adUnitIdFor(NativeAdSlot.onboardingPage1);
  static String get onboardingPage2NativeId =>
      adUnitIdFor(NativeAdSlot.onboardingPage2);
  static String get languageSelectionNativeId =>
      adUnitIdFor(NativeAdSlot.languageSelection);
  static String get homeTopNativeId => adUnitIdFor(NativeAdSlot.homeTop);
  static String get settingTopNativeId => adUnitIdFor(NativeAdSlot.settingTop);
  static String get recordingTopNativeId =>
      adUnitIdFor(NativeAdSlot.recordingTop);
  static String get sensitivityTopNativeId =>
      adUnitIdFor(NativeAdSlot.sensitivityTop);
  static String get lessonsTopNativeId => adUnitIdFor(NativeAdSlot.lessonsTop);

  static String get splashInterstitialId =>
      interstitialAdUnitIdFor(InterstitialAdSlot.splash);
  static String get onboardingCompleteInterstitialId =>
      interstitialAdUnitIdFor(InterstitialAdSlot.onboardingComplete);
  static String get languageCompleteInterstitialId =>
      interstitialAdUnitIdFor(InterstitialAdSlot.languageComplete);
  static String get backPressInterstitialId =>
      interstitialAdUnitIdFor(InterstitialAdSlot.backPress);
  static String get lessonCategoryInterstitialId =>
      interstitialAdUnitIdFor(InterstitialAdSlot.lessonCategory);

  static String get lessonUnlockRewardedId =>
      rewardedAdUnitIdFor(RewardedAdSlot.lessonUnlock);

  static String remoteConfigKeyForNative(NativeAdSlot slot) {
    switch (slot) {
      case NativeAdSlot.onboardingPage1:
        return onboardingPage1NativeKey;
      case NativeAdSlot.onboardingPage2:
        return onboardingPage2NativeKey;
      case NativeAdSlot.languageSelection:
        return languageSelectionNativeKey;
      case NativeAdSlot.homeTop:
        return homeTopNativeKey;
      case NativeAdSlot.settingTop:
        return settingTopNativeKey;
      case NativeAdSlot.recordingTop:
        return recordingTopNativeKey;
      case NativeAdSlot.sensitivityTop:
        return sensitivityTopNativeKey;
      case NativeAdSlot.lessonsTop:
        return lessonsTopNativeKey;
    }
  }

  static String remoteConfigKeyForInterstitial(InterstitialAdSlot slot) {
    switch (slot) {
      case InterstitialAdSlot.splash:
        return splashInterstitialKey;
      case InterstitialAdSlot.onboardingComplete:
        return onboardingCompleteInterstitialKey;
      case InterstitialAdSlot.languageComplete:
        return languageCompleteInterstitialKey;
      case InterstitialAdSlot.backPress:
        return backPressInterstitialKey;
      case InterstitialAdSlot.lessonCategory:
        return lessonCategoryInterstitialKey;
    }
  }

  static String remoteConfigKeyForRewarded(RewardedAdSlot slot) {
    switch (slot) {
      case RewardedAdSlot.lessonUnlock:
        return lessonUnlockRewardedKey;
    }
  }

  static String adUnitIdFor(NativeAdSlot slot) {
    return _resolveId(
      key: remoteConfigKeyForNative(slot),
      testAdUnitId: _androidTestNativeAdUnitId,
    );
  }

  static String interstitialAdUnitIdFor(InterstitialAdSlot slot) {
    return _resolveId(
      key: remoteConfigKeyForInterstitial(slot),
      testAdUnitId: _androidTestInterstitialAdUnitId,
    );
  }

  static String rewardedAdUnitIdFor(RewardedAdSlot slot) {
    return _resolveId(
      key: remoteConfigKeyForRewarded(slot),
      testAdUnitId: _androidTestRewardedAdUnitId,
    );
  }

  // Keep import anchor clean if needed later; unused warning avoided.
  static String get defaultTestLocaleCode => AppLanguage.en.code;
}
