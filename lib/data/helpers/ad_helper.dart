import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/constants/app_ad_ids.dart';
import 'firebase_helper.dart';

enum NativeAdLoadStatus {
  idle,
  loading,
  loaded,
  failed,
}

enum InterstitialAdLoadStatus {
  idle,
  loading,
  loaded,
  showing,
  failed,
}

enum RewardedAdLoadStatus {
  idle,
  loading,
  loaded,
  showing,
  failed,
}

enum RewardedAdOutcome {
  rewardEarned,
  dismissedWithoutReward,
  unavailable,
}

@immutable
class NativeAdSlotState {
  const NativeAdSlotState({
    required this.status,
    this.ad,
    this.hasImpression = false,
    this.retryCount = 0,
    this.errorMessage,
  });

  const NativeAdSlotState.idle()
    : status = NativeAdLoadStatus.idle,
      ad = null,
      hasImpression = false,
      retryCount = 0,
      errorMessage = null;

  final NativeAdLoadStatus status;
  final NativeAd? ad;
  final bool hasImpression;
  final int retryCount;
  final String? errorMessage;

  NativeAdSlotState copyWith({
    NativeAdLoadStatus? status,
    NativeAd? ad,
    bool clearAd = false,
    bool? hasImpression,
    int? retryCount,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NativeAdSlotState(
      status: status ?? this.status,
      ad: clearAd ? null : (ad ?? this.ad),
      hasImpression: hasImpression ?? this.hasImpression,
      retryCount: retryCount ?? this.retryCount,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

@immutable
class InterstitialAdSlotState {
  const InterstitialAdSlotState({
    required this.status,
    this.ad,
    this.loadedAt,
    this.retryCount = 0,
    this.errorMessage,
  });

  const InterstitialAdSlotState.idle()
    : status = InterstitialAdLoadStatus.idle,
      ad = null,
      loadedAt = null,
      retryCount = 0,
      errorMessage = null;

  final InterstitialAdLoadStatus status;
  final InterstitialAd? ad;
  final DateTime? loadedAt;
  final int retryCount;
  final String? errorMessage;

  bool get isFresh {
    if (ad == null || loadedAt == null) return false;
    return DateTime.now().difference(loadedAt!) < const Duration(minutes: 55);
  }

  InterstitialAdSlotState copyWith({
    InterstitialAdLoadStatus? status,
    InterstitialAd? ad,
    bool clearAd = false,
    DateTime? loadedAt,
    bool clearLoadedAt = false,
    int? retryCount,
    String? errorMessage,
    bool clearError = false,
  }) {
    return InterstitialAdSlotState(
      status: status ?? this.status,
      ad: clearAd ? null : (ad ?? this.ad),
      loadedAt: clearLoadedAt ? null : (loadedAt ?? this.loadedAt),
      retryCount: retryCount ?? this.retryCount,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

@immutable
class RewardedAdSlotState {
  const RewardedAdSlotState({
    required this.status,
    this.ad,
    this.loadedAt,
    this.errorMessage,
  });

  const RewardedAdSlotState.idle()
    : status = RewardedAdLoadStatus.idle,
      ad = null,
      loadedAt = null,
      errorMessage = null;

  final RewardedAdLoadStatus status;
  final RewardedAd? ad;
  final DateTime? loadedAt;
  final String? errorMessage;

  bool get isFresh {
    if (ad == null || loadedAt == null) return false;
    return DateTime.now().difference(loadedAt!) < const Duration(minutes: 55);
  }

  RewardedAdSlotState copyWith({
    RewardedAdLoadStatus? status,
    RewardedAd? ad,
    bool clearAd = false,
    DateTime? loadedAt,
    bool clearLoadedAt = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RewardedAdSlotState(
      status: status ?? this.status,
      ad: clearAd ? null : (ad ?? this.ad),
      loadedAt: clearLoadedAt ? null : (loadedAt ?? this.loadedAt),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

abstract class TablaAdService {
  Future<void> initialize();
  Future<void> preloadAll();
  Future<void> preloadSlot(NativeAdSlot slot);
  ValueListenable<NativeAdSlotState> watchSlot(NativeAdSlot slot);
  NativeAd? acquireAdForMount(NativeAdSlot slot);
  void releaseMountedAd(NativeAdSlot slot, {bool reload = true});
  Future<void> preloadInterstitial(InterstitialAdSlot slot);
  ValueListenable<InterstitialAdSlotState> watchInterstitialSlot(
    InterstitialAdSlot slot,
  );
  Future<bool> showInterstitialIfReady(
    InterstitialAdSlot slot, {
    Duration waitTimeout = const Duration(milliseconds: 1500),
  });
  Future<void> preloadRewarded(RewardedAdSlot slot);
  ValueListenable<RewardedAdSlotState> watchRewardedSlot(
    RewardedAdSlot slot,
  );
  Future<RewardedAdOutcome> showRewardedIfReady(
    RewardedAdSlot slot, {
    Duration waitTimeout = const Duration(milliseconds: 3500),
  });
  Future<void> dispose();
}

class GoogleMobileAdsService implements TablaAdService {
  GoogleMobileAdsService._();

  static final GoogleMobileAdsService instance = GoogleMobileAdsService._();

  static const int _maxRetries = 2;

  bool _isInitialized = false;
  Future<void>? _initializingFuture;
  bool _isDisposed = false;

  final Map<NativeAdSlot, ValueNotifier<NativeAdSlotState>> _slotNotifiers = {
    for (final slot in NativeAdSlot.values)
      slot: ValueNotifier<NativeAdSlotState>(const NativeAdSlotState.idle()),
  };

  final Map<NativeAdSlot, Timer?> _retryTimers = {};
  final Set<NativeAdSlot> _mountedSlots = <NativeAdSlot>{};
  final Map<NativeAdSlot, int> _loadGeneration = {
    for (final slot in NativeAdSlot.values) slot: 0,
  };

  final Map<InterstitialAdSlot, ValueNotifier<InterstitialAdSlotState>>
  _interstitialNotifiers = {
    for (final slot in InterstitialAdSlot.values)
      slot: ValueNotifier<InterstitialAdSlotState>(
        const InterstitialAdSlotState.idle(),
      ),
  };

  final Map<InterstitialAdSlot, Timer?> _interstitialRetryTimers = {};
  final Map<InterstitialAdSlot, int> _interstitialGeneration = {
    for (final slot in InterstitialAdSlot.values) slot: 0,
  };
  final Map<InterstitialAdSlot, Future<bool>?> _activeShowFutures = {};
  final Map<InterstitialAdSlot, Completer<bool>?> _activeShowCompleters = {};

  final Map<RewardedAdSlot, ValueNotifier<RewardedAdSlotState>>
  _rewardedNotifiers = {
    for (final slot in RewardedAdSlot.values)
      slot: ValueNotifier<RewardedAdSlotState>(
        const RewardedAdSlotState.idle(),
      ),
  };

  final Map<RewardedAdSlot, int> _rewardedGeneration = {
    for (final slot in RewardedAdSlot.values) slot: 0,
  };
  final Map<RewardedAdSlot, Future<RewardedAdOutcome>?>
  _activeRewardedShowFutures = {};
  final Map<RewardedAdSlot, Completer<RewardedAdOutcome>?>
  _activeRewardedShowCompleters = {};

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<void> initialize() async {
    if (_isDisposed || _isInitialized || !_isMobilePlatform) {
      return;
    }
    if (_initializingFuture != null) {
      return _initializingFuture!;
    }
    final future = _performInitialize();
    _initializingFuture = future;
    try {
      await future;
    } finally {
      if (identical(_initializingFuture, future)) {
        _initializingFuture = null;
      }
    }
  }

  Future<void> _performInitialize() async {
    try {
      await MobileAds.instance.initialize();
      _isInitialized = true;
    } on MissingPluginException catch (e) {
      debugPrint('GoogleMobileAds initialize skipped (missing plugin): $e');
    } catch (e) {
      debugPrint('GoogleMobileAds initialize failed: $e');
    }
  }

  static const List<NativeAdSlot> _startupPreloadSlots = <NativeAdSlot>[
    NativeAdSlot.onboardingPage1,
    NativeAdSlot.onboardingPage2,
    NativeAdSlot.languageSelection,
    NativeAdSlot.homeTop,
  ];

  bool get _isAdBlockedByRemoteConfig =>
      FirebaseTelemetryService.instance.isInitialized &&
      !FirebaseTelemetryService.instance.isAdEnabled;

  @override
  Future<void> preloadAll() async {
    if (_isDisposed || !_isMobilePlatform || _isAdBlockedByRemoteConfig) {
      return;
    }
    await initialize();
    if (_isDisposed || !_isInitialized || _isAdBlockedByRemoteConfig) {
      return;
    }
    await Future.wait(
      _startupPreloadSlots.map((slot) => preloadSlot(slot)),
    );
  }

  @override
  Future<void> preloadSlot(NativeAdSlot slot) async {
    if (_isDisposed || !_isMobilePlatform || _isAdBlockedByRemoteConfig) {
      return;
    }
    if (!_isInitialized) {
      await initialize();
      if (_isDisposed || !_isInitialized || _isAdBlockedByRemoteConfig) {
        return;
      }
    }

    final notifier = _slotNotifiers[slot]!;
    final current = notifier.value;
    if (current.status == NativeAdLoadStatus.loading ||
        (current.status == NativeAdLoadStatus.loaded && current.ad != null)) {
      return;
    }

    _retryTimers[slot]?.cancel();
    _retryTimers[slot] = null;

    final int generation = (_loadGeneration[slot] ?? 0) + 1;
    _loadGeneration[slot] = generation;

    final adUnitId = AppAdIds.adUnitIdFor(slot);
    if (adUnitId.isEmpty) {
      debugPrint(
        'Native[$slot] preload skipped: no live ad ID configured in Remote Config (${TablaFirebaseService.liveAdKey})',
      );
      return;
    }

    notifier.value = current.copyWith(
      status: NativeAdLoadStatus.loading,
      clearError: true,
    );

    late final NativeAd nativeAd;
    nativeAd = NativeAd(
      adUnitId: adUnitId,
      factoryId: AppAdIds.nativeAdFactoryId,
      request: const AdRequest(),
      nativeAdOptions: NativeAdOptions(
        adChoicesPlacement: AdChoicesPlacement.topRightCorner,
        mediaAspectRatio: MediaAspectRatio.any,
      ),
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          if (_isDisposed || _loadGeneration[slot] != generation) {
            ad.dispose();
            return;
          }
          notifier.value = NativeAdSlotState(
            status: NativeAdLoadStatus.loaded,
            ad: ad as NativeAd,
            hasImpression: false,
            retryCount: 0,
          );
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (_isDisposed || _loadGeneration[slot] != generation) {
            return;
          }
          unawaited(
            FirebaseTelemetryService.instance.logEvent(
              'ad_native_load_failed',
              parameters: {
                'slot': slot.name,
                'code': error.code,
              },
            ),
          );
          final nextRetry = notifier.value.retryCount + 1;
          notifier.value = NativeAdSlotState(
            status: NativeAdLoadStatus.failed,
            ad: null,
            hasImpression: false,
            retryCount: nextRetry,
            errorMessage: error.message,
          );
          if (nextRetry <= _maxRetries) {
            final delay = Duration(seconds: nextRetry == 1 ? 2 : 5);
            _retryTimers[slot]?.cancel();
            _retryTimers[slot] = Timer(delay, () {
              if (!_isDisposed) {
                unawaited(preloadSlot(slot));
              }
            });
          }
        },
        onAdImpression: (_) {
          if (_isDisposed || _loadGeneration[slot] != generation) {
            return;
          }
          unawaited(
            FirebaseTelemetryService.instance.logEvent(
              'ad_native_impression',
              parameters: {'slot': slot.name},
            ),
          );
          notifier.value = notifier.value.copyWith(hasImpression: true);
        },
      ),
    );

    try {
      await nativeAd.load();
    } on MissingPluginException catch (e) {
      await nativeAd.dispose();
      if (!_isDisposed && _loadGeneration[slot] == generation) {
        notifier.value = NativeAdSlotState(
          status: NativeAdLoadStatus.failed,
          errorMessage: e.message,
        );
      }
    } catch (e, stack) {
      await nativeAd.dispose();
      unawaited(
        FirebaseTelemetryService.instance.recordError(
          e,
          stack,
          reason: 'NativeAd load exception (${slot.name})',
        ),
      );
      if (!_isDisposed && _loadGeneration[slot] == generation) {
        notifier.value = NativeAdSlotState(
          status: NativeAdLoadStatus.failed,
          errorMessage: e.toString(),
        );
      }
    }
  }

  @override
  ValueListenable<NativeAdSlotState> watchSlot(NativeAdSlot slot) {
    return _slotNotifiers[slot]!;
  }

  @override
  NativeAd? acquireAdForMount(NativeAdSlot slot) {
    if (_isDisposed) return null;
    final state = _slotNotifiers[slot]!.value;
    final ad = state.ad;
    if (state.status != NativeAdLoadStatus.loaded || ad == null) {
      return null;
    }
    if (_mountedSlots.contains(slot)) {
      return null;
    }
    _mountedSlots.add(slot);
    return ad;
  }

  @override
  void releaseMountedAd(NativeAdSlot slot, {bool reload = true}) {
    final wasMounted = _mountedSlots.remove(slot);
    if (!wasMounted) return;

    final notifier = _slotNotifiers[slot]!;
    final mountedAd = notifier.value.ad;
    _loadGeneration[slot] = (_loadGeneration[slot] ?? 0) + 1;
    notifier.value = const NativeAdSlotState.idle();
    if (mountedAd != null) {
      unawaited(mountedAd.dispose());
    }
    if (reload && !_isDisposed) {
      unawaited(preloadSlot(slot));
    }
  }

  @override
  Future<void> preloadInterstitial(InterstitialAdSlot slot) =>
      _preloadInterstitialInternal(slot, isRetry: false);

  Future<void> _preloadInterstitialInternal(
    InterstitialAdSlot slot, {
    required bool isRetry,
  }) async {
    if (_isDisposed || !_isMobilePlatform || _isAdBlockedByRemoteConfig) {
      return;
    }
    if (!_isInitialized) {
      await initialize();
      if (_isDisposed || !_isInitialized || _isAdBlockedByRemoteConfig) {
        debugPrint('Interstitial[$slot] preload skipped: MobileAds not initialized');
        return;
      }
    }

    final notifier = _interstitialNotifiers[slot]!;
    final current = notifier.value;
    if (current.status == InterstitialAdLoadStatus.loading ||
        current.status == InterstitialAdLoadStatus.showing) {
      return;
    }
    if (current.status == InterstitialAdLoadStatus.loaded && current.isFresh) {
      return;
    }
    if (current.status == InterstitialAdLoadStatus.loaded &&
        !current.isFresh &&
        current.ad != null) {
      unawaited(current.ad!.dispose());
    }

    _interstitialRetryTimers[slot]?.cancel();
    _interstitialRetryTimers[slot] = null;

    final adUnitId = AppAdIds.interstitialAdUnitIdFor(slot);
    if (adUnitId.isEmpty) {
      debugPrint(
        'Interstitial[$slot] preload skipped: no live ad ID configured in Remote Config (${TablaFirebaseService.liveAdKey})',
      );
      return;
    }

    final int generation = (_interstitialGeneration[slot] ?? 0) + 1;
    _interstitialGeneration[slot] = generation;

    notifier.value = current.copyWith(
      status: InterstitialAdLoadStatus.loading,
      clearAd: true,
      clearLoadedAt: true,
      retryCount: isRetry ? current.retryCount : 0,
      clearError: true,
    );

    debugPrint('Interstitial[$slot] loading ($adUnitId)...');

    try {
      await InterstitialAd.load(
        adUnitId: adUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            if (_isDisposed || _interstitialGeneration[slot] != generation) {
              unawaited(ad.dispose());
              return;
            }
            debugPrint('Interstitial[$slot] loaded successfully');
            notifier.value = InterstitialAdSlotState(
              status: InterstitialAdLoadStatus.loaded,
              ad: ad,
              loadedAt: DateTime.now(),
              retryCount: 0,
            );
          },
          onAdFailedToLoad: (error) {
            if (_isDisposed || _interstitialGeneration[slot] != generation) {
              return;
            }
            debugPrint(
              'Interstitial[$slot] failed to load: code=${error.code}, domain=${error.domain}, msg=${error.message}',
            );
            unawaited(
              FirebaseTelemetryService.instance.logEvent(
                'ad_interstitial_load_failed',
                parameters: {
                  'slot': slot.name,
                  'code': error.code,
                },
              ),
            );
            final nextRetry = notifier.value.retryCount + 1;
            // Do not auto-retry in the background: with mediation waterfalls,
            // automatic background retries generate extra failed/unshown
            // requests and reduce Match Rate & Show Rate. Only retry on-demand
            // inside showInterstitialIfReady when the user triggers the transition.
            notifier.value = InterstitialAdSlotState(
              status: InterstitialAdLoadStatus.failed,
              retryCount: nextRetry,
              errorMessage: error.message,
            );
          },
        ),
      );
    } on MissingPluginException catch (e) {
      debugPrint('Interstitial[$slot] MissingPluginException: ${e.message}');
      if (!_isDisposed && _interstitialGeneration[slot] == generation) {
        notifier.value = InterstitialAdSlotState(
          status: InterstitialAdLoadStatus.failed,
          retryCount: _maxRetries + 1,
          errorMessage: e.message,
        );
      }
    } catch (e, stack) {
      debugPrint('Interstitial[$slot] load exception: $e');
      unawaited(
        FirebaseTelemetryService.instance.recordError(
          e,
          stack,
          reason: 'InterstitialAd load exception (${slot.name})',
        ),
      );
      if (!_isDisposed && _interstitialGeneration[slot] == generation) {
        notifier.value = InterstitialAdSlotState(
          status: InterstitialAdLoadStatus.failed,
          retryCount: _maxRetries + 1,
          errorMessage: e.toString(),
        );
      }
    }
  }

  @override
  ValueListenable<InterstitialAdSlotState> watchInterstitialSlot(
    InterstitialAdSlot slot,
  ) {
    return _interstitialNotifiers[slot]!;
  }

  @override
  Future<bool> showInterstitialIfReady(
    InterstitialAdSlot slot, {
    Duration waitTimeout = const Duration(milliseconds: 1500),
  }) {
    if (_isDisposed ||
        !_isMobilePlatform ||
        _isAdBlockedByRemoteConfig ||
        AppAdIds.interstitialAdUnitIdFor(slot).isEmpty) {
      return Future<bool>.value(false);
    }
    final active = _activeShowFutures[slot];
    if (active != null) {
      return active;
    }

    final future = _performShowInterstitial(slot, waitTimeout);
    _activeShowFutures[slot] = future;
    return future.whenComplete(() {
      if (identical(_activeShowFutures[slot], future)) {
        _activeShowFutures.remove(slot);
      }
    });
  }

  Future<bool> _performShowInterstitial(
    InterstitialAdSlot slot,
    Duration waitTimeout,
  ) async {
    if (!_isInitialized) {
      await initialize();
      if (_isDisposed || !_isInitialized) {
        debugPrint('Interstitial[$slot] show aborted: MobileAds not initialized');
        return false;
      }
    }

    final notifier = _interstitialNotifiers[slot]!;
    var state = notifier.value;

    if (state.status == InterstitialAdLoadStatus.loaded && !state.isFresh) {
      unawaited(state.ad?.dispose());
      notifier.value = const InterstitialAdSlotState.idle();
      state = notifier.value;
    }

    if (state.status == InterstitialAdLoadStatus.idle) {
      unawaited(preloadInterstitial(slot));
      state = notifier.value;
    } else if (state.status == InterstitialAdLoadStatus.failed &&
        state.retryCount <= 1) {
      // Allow 1 on-demand retry only at the moment the user triggers a show.
      _interstitialRetryTimers[slot]?.cancel();
      _interstitialRetryTimers[slot] = null;
      unawaited(_preloadInterstitialInternal(slot, isRetry: true));
      state = notifier.value;
    }

    if (state.status != InterstitialAdLoadStatus.loaded) {
      final hasExhaustedRetries =
          state.status == InterstitialAdLoadStatus.failed &&
          state.retryCount > 1 &&
          _interstitialRetryTimers[slot] == null;
      if (hasExhaustedRetries || waitTimeout <= Duration.zero) {
        debugPrint(
          'Interstitial[$slot] not ready on show (status=${state.status}, retries=${state.retryCount})',
        );
        return false;
      }

      debugPrint(
        'Interstitial[$slot] waiting up to ${waitTimeout.inMilliseconds}ms (status=${state.status})...',
      );
      final waitCompleter = Completer<void>();
      void onStateChanged() {
        final current = notifier.value;
        final isReady =
            current.status == InterstitialAdLoadStatus.loaded &&
            current.isFresh;
        final isTerminalFailure =
            current.status == InterstitialAdLoadStatus.failed &&
            current.retryCount > 1 &&
            _interstitialRetryTimers[slot] == null;
        if ((isReady || isTerminalFailure || _isDisposed) &&
            !waitCompleter.isCompleted) {
          waitCompleter.complete();
        }
      }

      notifier.addListener(onStateChanged);
      final timeoutTimer = Timer(waitTimeout, () {
        if (!waitCompleter.isCompleted) {
          waitCompleter.complete();
        }
      });

      try {
        onStateChanged();
        await waitCompleter.future;
      } finally {
        timeoutTimer.cancel();
        notifier.removeListener(onStateChanged);
      }

      state = notifier.value;
    }

    if (_isDisposed ||
        state.status != InterstitialAdLoadStatus.loaded ||
        !state.isFresh ||
        state.ad == null) {
      debugPrint(
        'Interstitial[$slot] skipped show after wait (status=${state.status})',
      );
      return false;
    }

    final ad = state.ad!;
    _interstitialRetryTimers[slot]?.cancel();
    _interstitialRetryTimers[slot] = null;
    _interstitialGeneration[slot] = (_interstitialGeneration[slot] ?? 0) + 1;

    notifier.value = InterstitialAdSlotState(
      status: InterstitialAdLoadStatus.showing,
      ad: ad,
      loadedAt: state.loadedAt,
    );

    final showCompleter = Completer<bool>();
    _activeShowCompleters[slot] = showCompleter;

    ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
      onAdShowedFullScreenContent: (_) {
        debugPrint('Interstitial[$slot] showed full screen content');
        unawaited(
          FirebaseTelemetryService.instance.logEvent(
            'ad_interstitial_shown',
            parameters: {'slot': slot.name},
          ),
        );
      },
      onAdDismissedFullScreenContent: (dismissedAd) {
        debugPrint('Interstitial[$slot] dismissed');
        unawaited(dismissedAd.dispose());
        if (!_isDisposed) {
          notifier.value = const InterstitialAdSlotState.idle();
        }
        if (!showCompleter.isCompleted) {
          showCompleter.complete(true);
        }
      },
      onAdFailedToShowFullScreenContent: (failedAd, error) {
        debugPrint(
          'Interstitial[$slot] failed to show: code=${error.code}, msg=${error.message}',
        );
        unawaited(
          FirebaseTelemetryService.instance.logEvent(
            'ad_interstitial_show_failed',
            parameters: {
              'slot': slot.name,
              'code': error.code,
            },
          ),
        );
        unawaited(failedAd.dispose());
        if (!_isDisposed) {
          notifier.value = const InterstitialAdSlotState.idle();
        }
        if (!showCompleter.isCompleted) {
          showCompleter.complete(false);
        }
      },
    );

    try {
      await ad.setImmersiveMode(true);
      await ad.show();
    } catch (e, stack) {
      debugPrint('Interstitial[$slot] show exception: $e');
      unawaited(
        FirebaseTelemetryService.instance.recordError(
          e,
          stack,
          reason: 'InterstitialAd show exception (${slot.name})',
        ),
      );
      unawaited(ad.dispose());
      if (!_isDisposed) {
        notifier.value = const InterstitialAdSlotState.idle();
      }
      if (!showCompleter.isCompleted) {
        showCompleter.complete(false);
      }
    }

    try {
      return await showCompleter.future;
    } finally {
      if (identical(_activeShowCompleters[slot], showCompleter)) {
        _activeShowCompleters.remove(slot);
      }
    }
  }

  @override
  Future<void> preloadRewarded(RewardedAdSlot slot) async {
    if (_isDisposed || !_isMobilePlatform || _isAdBlockedByRemoteConfig) {
      return;
    }
    if (!_isInitialized) {
      await initialize();
      if (_isDisposed || !_isInitialized || _isAdBlockedByRemoteConfig) {
        debugPrint('Rewarded[$slot] preload skipped: MobileAds not initialized');
        return;
      }
    }

    final notifier = _rewardedNotifiers[slot]!;
    final current = notifier.value;
    if (current.status == RewardedAdLoadStatus.loading ||
        current.status == RewardedAdLoadStatus.showing) {
      return;
    }
    if (current.status == RewardedAdLoadStatus.loaded && current.isFresh) {
      return;
    }
    if (current.status == RewardedAdLoadStatus.loaded &&
        !current.isFresh &&
        current.ad != null) {
      unawaited(current.ad!.dispose());
    }

    final adUnitId = AppAdIds.rewardedAdUnitIdFor(slot);
    if (adUnitId.isEmpty) {
      debugPrint(
        'Rewarded[$slot] preload skipped: no live ad ID configured in Remote Config (${TablaFirebaseService.liveAdKey})',
      );
      return;
    }

    final int generation = (_rewardedGeneration[slot] ?? 0) + 1;
    _rewardedGeneration[slot] = generation;

    notifier.value = current.copyWith(
      status: RewardedAdLoadStatus.loading,
      clearAd: true,
      clearLoadedAt: true,
      clearError: true,
    );

    debugPrint('Rewarded[$slot] loading ($adUnitId)...');

    try {
      await RewardedAd.load(
        adUnitId: adUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            if (_isDisposed || _rewardedGeneration[slot] != generation) {
              unawaited(ad.dispose());
              return;
            }
            debugPrint('Rewarded[$slot] loaded successfully');
            notifier.value = RewardedAdSlotState(
              status: RewardedAdLoadStatus.loaded,
              ad: ad,
              loadedAt: DateTime.now(),
            );
          },
          onAdFailedToLoad: (error) {
            if (_isDisposed || _rewardedGeneration[slot] != generation) {
              return;
            }
            debugPrint(
              'Rewarded[$slot] failed to load: code=${error.code}, domain=${error.domain}, msg=${error.message}',
            );
            unawaited(
              FirebaseTelemetryService.instance.logEvent(
                'ad_rewarded_load_failed',
                parameters: {
                  'slot': slot.name,
                  'code': error.code,
                },
              ),
            );
            // Do not auto-retry in background so we avoid extra unmatched requests.
            notifier.value = RewardedAdSlotState(
              status: RewardedAdLoadStatus.failed,
              errorMessage: error.message,
            );
          },
        ),
      );
    } on MissingPluginException catch (e) {
      debugPrint('Rewarded[$slot] MissingPluginException: ${e.message}');
      if (!_isDisposed && _rewardedGeneration[slot] == generation) {
        notifier.value = RewardedAdSlotState(
          status: RewardedAdLoadStatus.failed,
          errorMessage: e.message,
        );
      }
    } catch (e, stack) {
      debugPrint('Rewarded[$slot] load exception: $e');
      unawaited(
        FirebaseTelemetryService.instance.recordError(
          e,
          stack,
          reason: 'RewardedAd load exception (${slot.name})',
        ),
      );
      if (!_isDisposed && _rewardedGeneration[slot] == generation) {
        notifier.value = RewardedAdSlotState(
          status: RewardedAdLoadStatus.failed,
          errorMessage: e.toString(),
        );
      }
    }
  }

  @override
  ValueListenable<RewardedAdSlotState> watchRewardedSlot(RewardedAdSlot slot) {
    return _rewardedNotifiers[slot]!;
  }

  @override
  Future<RewardedAdOutcome> showRewardedIfReady(
    RewardedAdSlot slot, {
    Duration waitTimeout = const Duration(milliseconds: 3500),
  }) {
    if (_isDisposed ||
        !_isMobilePlatform ||
        _isAdBlockedByRemoteConfig ||
        AppAdIds.rewardedAdUnitIdFor(slot).isEmpty) {
      return Future<RewardedAdOutcome>.value(RewardedAdOutcome.unavailable);
    }
    final active = _activeRewardedShowFutures[slot];
    if (active != null) {
      return active;
    }

    final future = _performShowRewarded(slot, waitTimeout);
    _activeRewardedShowFutures[slot] = future;
    return future.whenComplete(() {
      if (identical(_activeRewardedShowFutures[slot], future)) {
        _activeRewardedShowFutures.remove(slot);
      }
    });
  }

  Future<RewardedAdOutcome> _performShowRewarded(
    RewardedAdSlot slot,
    Duration waitTimeout,
  ) async {
    if (!_isInitialized) {
      await initialize();
      if (_isDisposed || !_isInitialized) {
        debugPrint('Rewarded[$slot] show aborted: MobileAds not initialized');
        return RewardedAdOutcome.unavailable;
      }
    }

    final notifier = _rewardedNotifiers[slot]!;
    var state = notifier.value;

    if (state.status == RewardedAdLoadStatus.loaded && !state.isFresh) {
      unawaited(state.ad?.dispose());
      notifier.value = const RewardedAdSlotState.idle();
      state = notifier.value;
    }

    // Load only on demand if idle or previously failed (never auto-retry loops).
    if (state.status == RewardedAdLoadStatus.idle ||
        state.status == RewardedAdLoadStatus.failed) {
      unawaited(preloadRewarded(slot));
      state = notifier.value;
    }

    if (state.status != RewardedAdLoadStatus.loaded) {
      if (waitTimeout <= Duration.zero) {
        return RewardedAdOutcome.unavailable;
      }

      debugPrint(
        'Rewarded[$slot] waiting up to ${waitTimeout.inMilliseconds}ms (status=${state.status})...',
      );
      final waitCompleter = Completer<void>();
      void onStateChanged() {
        final current = notifier.value;
        final isReady =
            current.status == RewardedAdLoadStatus.loaded && current.isFresh;
        final isFailed = current.status == RewardedAdLoadStatus.failed;
        if ((isReady || isFailed || _isDisposed) &&
            !waitCompleter.isCompleted) {
          waitCompleter.complete();
        }
      }

      notifier.addListener(onStateChanged);
      final timeoutTimer = Timer(waitTimeout, () {
        if (!waitCompleter.isCompleted) {
          waitCompleter.complete();
        }
      });

      try {
        onStateChanged();
        await waitCompleter.future;
      } finally {
        timeoutTimer.cancel();
        notifier.removeListener(onStateChanged);
      }

      state = notifier.value;
    }

    if (_isDisposed ||
        state.status != RewardedAdLoadStatus.loaded ||
        !state.isFresh ||
        state.ad == null) {
      debugPrint(
        'Rewarded[$slot] unavailable after wait (status=${state.status})',
      );
      return RewardedAdOutcome.unavailable;
    }

    final ad = state.ad!;
    _rewardedGeneration[slot] = (_rewardedGeneration[slot] ?? 0) + 1;

    notifier.value = RewardedAdSlotState(
      status: RewardedAdLoadStatus.showing,
      ad: ad,
      loadedAt: state.loadedAt,
    );

    final showCompleter = Completer<RewardedAdOutcome>();
    _activeRewardedShowCompleters[slot] = showCompleter;
    var rewardEarned = false;

    ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
      onAdShowedFullScreenContent: (_) {
        debugPrint('Rewarded[$slot] showed full screen content');
        unawaited(
          FirebaseTelemetryService.instance.logEvent(
            'ad_rewarded_shown',
            parameters: {'slot': slot.name},
          ),
        );
      },
      onAdDismissedFullScreenContent: (dismissedAd) {
        debugPrint('Rewarded[$slot] dismissed (rewardEarned=$rewardEarned)');
        unawaited(dismissedAd.dispose());
        if (!_isDisposed) {
          notifier.value = const RewardedAdSlotState.idle();
        }
        if (!showCompleter.isCompleted) {
          showCompleter.complete(
            rewardEarned
                ? RewardedAdOutcome.rewardEarned
                : RewardedAdOutcome.dismissedWithoutReward,
          );
        }
      },
      onAdFailedToShowFullScreenContent: (failedAd, error) {
        debugPrint(
          'Rewarded[$slot] failed to show: code=${error.code}, msg=${error.message}',
        );
        unawaited(
          FirebaseTelemetryService.instance.logEvent(
            'ad_rewarded_show_failed',
            parameters: {
              'slot': slot.name,
              'code': error.code,
            },
          ),
        );
        unawaited(failedAd.dispose());
        if (!_isDisposed) {
          notifier.value = const RewardedAdSlotState.idle();
        }
        if (!showCompleter.isCompleted) {
          showCompleter.complete(RewardedAdOutcome.unavailable);
        }
      },
    );

    try {
      await ad.setImmersiveMode(true);
      await ad.show(
        onUserEarnedReward: (_, reward) {
          rewardEarned = true;
          debugPrint(
            'Rewarded[$slot] earned reward: ${reward.amount} ${reward.type}',
          );
          unawaited(
            FirebaseTelemetryService.instance.logEvent(
              'ad_rewarded_earned',
              parameters: {
                'slot': slot.name,
                'reward_type': reward.type,
                'reward_amount': reward.amount,
              },
            ),
          );
        },
      );
    } catch (e, stack) {
      debugPrint('Rewarded[$slot] show exception: $e');
      unawaited(
        FirebaseTelemetryService.instance.recordError(
          e,
          stack,
          reason: 'RewardedAd show exception (${slot.name})',
        ),
      );
      unawaited(ad.dispose());
      if (!_isDisposed) {
        notifier.value = const RewardedAdSlotState.idle();
      }
      if (!showCompleter.isCompleted) {
        showCompleter.complete(RewardedAdOutcome.unavailable);
      }
    }

    try {
      return await showCompleter.future;
    } finally {
      if (identical(_activeRewardedShowCompleters[slot], showCompleter)) {
        _activeRewardedShowCompleters.remove(slot);
      }
    }
  }

  @override
  Future<void> dispose() async {
    _isDisposed = true;
    for (final timer in _retryTimers.values) {
      timer?.cancel();
    }
    _retryTimers.clear();
    _mountedSlots.clear();
    for (final slot in NativeAdSlot.values) {
      final ad = _slotNotifiers[slot]?.value.ad;
      _slotNotifiers[slot]?.value = const NativeAdSlotState.idle();
      if (ad != null) {
        await ad.dispose();
      }
      _slotNotifiers[slot]?.dispose();
    }

    for (final timer in _interstitialRetryTimers.values) {
      timer?.cancel();
    }
    _interstitialRetryTimers.clear();
    for (final completer in _activeShowCompleters.values) {
      if (completer != null && !completer.isCompleted) {
        completer.complete(false);
      }
    }
    _activeShowCompleters.clear();
    _activeShowFutures.clear();
    for (final slot in InterstitialAdSlot.values) {
      final ad = _interstitialNotifiers[slot]?.value.ad;
      _interstitialNotifiers[slot]?.value =
          const InterstitialAdSlotState.idle();
      if (ad != null) {
        await ad.dispose();
      }
      _interstitialNotifiers[slot]?.dispose();
    }

    for (final completer in _activeRewardedShowCompleters.values) {
      if (completer != null && !completer.isCompleted) {
        completer.complete(RewardedAdOutcome.unavailable);
      }
    }
    _activeRewardedShowCompleters.clear();
    _activeRewardedShowFutures.clear();
    for (final slot in RewardedAdSlot.values) {
      final ad = _rewardedNotifiers[slot]?.value.ad;
      _rewardedNotifiers[slot]?.value = const RewardedAdSlotState.idle();
      if (ad != null) {
        await ad.dispose();
      }
      _rewardedNotifiers[slot]?.dispose();
    }
  }
}

class TablaAdScope extends InheritedWidget {
  const TablaAdScope({
    super.key,
    required this.adService,
    required super.child,
  });

  final TablaAdService adService;

  static TablaAdService? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<TablaAdScope>()
        ?.adService;
  }

  static TablaAdService of(BuildContext context) {
    return maybeOf(context) ?? GoogleMobileAdsService.instance;
  }

  @override
  bool updateShouldNotify(TablaAdScope oldWidget) {
    return adService != oldWidget.adService;
  }
}
