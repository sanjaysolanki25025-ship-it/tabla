import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../common/constants/app_ad_ids.dart';
import '../../../common/localization/app_localization.dart';
import '../../../data/helpers/ad_helper.dart';
import '../../../data/helpers/firebase_helper.dart';
import '../../../data/helpers/preferences_helper.dart';

part 'splash_event.dart';
part 'splash_state.dart';

class SplashBloc extends Bloc<SplashEvent, SplashState> {
  SplashBloc({
    this.splashDuration = const Duration(seconds: 6),
    AppPreferences? preferences,
    AppLocalization? localization,
    TablaAdService? adService,
    TablaFirebaseService? firebaseService,
  })  : _preferences = preferences ?? AppPreferences(),
        _localization = localization ?? AppLocalization.instance,
        _adService = adService ?? GoogleMobileAdsService.instance,
        _firebaseService = firebaseService ?? FirebaseTelemetryService.instance,
        super(SplashState.initial()) {
    on<InitializeSplashEvent>(_initializeSplashEvent);
  }

  final Duration splashDuration;
  final AppPreferences _preferences;
  final AppLocalization _localization;
  final TablaAdService _adService;
  final TablaFirebaseService _firebaseService;

  Future<void> _initializeSplashEvent(
    InitializeSplashEvent event,
    Emitter<SplashState> emit,
  ) async {
    emit(state.copyWith(status: SplashStatus.loading));
    final splashTimer = Future<void>.delayed(splashDuration);
    final syncStopwatch = Stopwatch()..start();
    try {
      await _firebaseService.ensureRemoteConfigSynced(
        timeout: const Duration(milliseconds: 2500),
      );
      syncStopwatch.stop();
      var showAllAds = _firebaseService.isAdEnabled;
      var showOnboardingAds = showAllAds && _firebaseService.isOnboardingAdEnabled;
      if (!isClosed) {
        emit(state.copyWith(onboardingAdEnabled: showOnboardingAds));
      }

      if (showOnboardingAds) {
        unawaited(_adService.preloadInterstitial(InterstitialAdSlot.splash));
      }

      await _preferences.init();
      await _localization.init(preferences: _preferences);

      final hasCompletedOnboarding = _preferences.getBool(
        AppPreferences.onboarding,
        defaultValue: false,
      );
      final hasSelectedLanguage = _preferences.getBool(
        AppPreferences.isLanguageSelected,
        defaultValue: false,
      );

      final langCode = _localization.currentLanguage.code;
      unawaited(
        _firebaseService.setUserProperty(
          name: 'app_language',
          value: langCode,
        ),
      );
      unawaited(_firebaseService.setCustomKey('app_language', langCode));
      unawaited(
        _firebaseService.logEvent(
          'app_initialized',
          parameters: {
            'has_completed_onboarding': hasCompletedOnboarding ? 1 : 0,
            'has_selected_language': hasSelectedLanguage ? 1 : 0,
            'app_language': langCode,
            'ad_show': showAllAds ? 1 : 0,
            'onboarding_ad_show': _firebaseService.isOnboardingAdEnabled ? 1 : 0,
          },
        ),
      );

      // Give the splash interstitial brief priority before firing native ad
      // preloads, while keeping enough splash time for native ads to finish.
      if (showOnboardingAds && splashDuration >= const Duration(seconds: 3)) {
        final remainingMs = (2000 - syncStopwatch.elapsedMilliseconds).clamp(
          500,
          2000,
        );
        await _waitBrieflyForSplashInterstitial(
          Duration(milliseconds: remainingMs),
        );
      }

      showAllAds = _firebaseService.isAdEnabled;
      showOnboardingAds = showAllAds && _firebaseService.isOnboardingAdEnabled;
      if (!isClosed && showOnboardingAds != state.onboardingAdEnabled) {
        emit(state.copyWith(onboardingAdEnabled: showOnboardingAds));
        if (showOnboardingAds) {
          unawaited(_adService.preloadInterstitial(InterstitialAdSlot.splash));
        }
      }

      if (showOnboardingAds &&
          (!hasCompletedOnboarding || !hasSelectedLanguage)) {
        unawaited(_adService.preloadAll());
      } else if (showAllAds) {
        unawaited(_adService.preloadSlot(NativeAdSlot.homeTop));
      }
      await splashTimer;

      // Re-read in case Remote Config finished activating during the splash wait.
      final latestAllAds = _firebaseService.isAdEnabled;
      final latestOnboardingAdEnabled =
          latestAllAds && _firebaseService.isOnboardingAdEnabled;
      if (!isClosed) {
        final SplashStatus nextStatus;
        if (!hasCompletedOnboarding) {
          nextStatus = SplashStatus.navigateToOnboarding;
        } else if (!hasSelectedLanguage) {
          nextStatus = SplashStatus.navigateToLanguage;
        } else {
          nextStatus = SplashStatus.navigateToHome;
        }
        if (latestOnboardingAdEnabled) {
          unawaited(_adService.preloadInterstitial(InterstitialAdSlot.splash));
          if (!hasCompletedOnboarding || !hasSelectedLanguage) {
            unawaited(_adService.preloadAll());
          } else {
            unawaited(_adService.preloadSlot(NativeAdSlot.homeTop));
          }
        } else if (latestAllAds) {
          unawaited(_adService.preloadSlot(NativeAdSlot.homeTop));
        }
        emit(
          state.copyWith(
            status: nextStatus,
            onboardingAdEnabled: latestOnboardingAdEnabled,
          ),
        );
      }
    } catch (e, stack) {
      unawaited(
        _firebaseService.recordError(
          e,
          stack,
          reason: 'Splash initialization failed',
        ),
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            status: SplashStatus.navigateToHome,
            onboardingAdEnabled:
                _firebaseService.isAdEnabled &&
                _firebaseService.isOnboardingAdEnabled,
            errorMessage: e.toString(),
          ),
        );
      }
    }
  }

  Future<void> _waitBrieflyForSplashInterstitial(Duration maxWait) async {
    final notifier = _adService.watchInterstitialSlot(InterstitialAdSlot.splash);
    final initialStatus = notifier.value.status;
    if (initialStatus == InterstitialAdLoadStatus.loaded ||
        initialStatus == InterstitialAdLoadStatus.failed) {
      return;
    }

    final completer = Completer<void>();
    void onUpdate() {
      final status = notifier.value.status;
      if ((status == InterstitialAdLoadStatus.loaded ||
              status == InterstitialAdLoadStatus.failed ||
              isClosed) &&
          !completer.isCompleted) {
        completer.complete();
      }
    }

    notifier.addListener(onUpdate);
    final timer = Timer(maxWait, () {
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    try {
      onUpdate();
      await completer.future;
    } finally {
      timer.cancel();
      notifier.removeListener(onUpdate);
    }
  }
}
