import 'dart:async';
import 'dart:convert';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/constants/app_ad_ids.dart';
import '../../firebase_options.dart';

abstract class TablaFirebaseService {
  static const String onboardingAdShowKey = 'onboarding_ad_show';
  static const String adShowKey = 'ad_show';
  static const String liveAdKey = 'live_ad';

  bool get isInitialized;
  bool get isAdEnabled;
  ValueListenable<bool> get adEnabledListenable;
  bool get isOnboardingAdEnabled;
  ValueListenable<bool> get onboardingAdEnabledListenable;
  Map<String, String> get liveAdIds;
  NavigatorObserver? get navigatorObserver;

  Future<void> initialize();

  Future<void> ensureRemoteConfigSynced({
    Duration timeout = const Duration(seconds: 2),
  });

  Future<void> logScreenView({
    required String screenName,
    String? screenClass,
  });

  Future<void> logEvent(
    String name, {
    Map<String, Object>? parameters,
  });

  Future<void> setUserProperty({
    required String name,
    required String? value,
  });

  Future<void> setCustomKey(String key, Object value);

  Future<void> logBreadcrumb(String message);

  Future<void> recordError(
    Object exception,
    StackTrace? stack, {
    String? reason,
    bool fatal = false,
  });

  Future<void> recordFlutterError(
    FlutterErrorDetails details, {
    bool fatal = false,
  });
}

class FirebaseTelemetryService implements TablaFirebaseService {
  FirebaseTelemetryService._();

  static final FirebaseTelemetryService instance =
      FirebaseTelemetryService._();

  bool _isInitialized = false;
  final ValueNotifier<bool> _adEnabledNotifier = ValueNotifier<bool>(true);
  final ValueNotifier<bool> _onboardingAdEnabledNotifier =
      ValueNotifier<bool>(true);
  Map<String, String> _liveAdIds = const <String, String>{};
  Future<void>? _initializingFuture;
  Future<void>? _remoteConfigSyncFuture;
  FirebaseAnalytics? _analytics;
  FirebaseCrashlytics? _crashlytics;
  FirebaseRemoteConfig? _remoteConfig;
  NavigatorObserver? _navigatorObserver;

  bool get _isSupportedPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  bool get isInitialized => _isInitialized;

  @override
  bool get isAdEnabled => _adEnabledNotifier.value;

  @override
  ValueListenable<bool> get adEnabledListenable => _adEnabledNotifier;

  @override
  bool get isOnboardingAdEnabled => _onboardingAdEnabledNotifier.value;

  @override
  ValueListenable<bool> get onboardingAdEnabledListenable =>
      _onboardingAdEnabledNotifier;

  @override
  Map<String, String> get liveAdIds => _liveAdIds;

  @override
  NavigatorObserver? get navigatorObserver => _navigatorObserver;

  @override
  Future<void> initialize() async {
    if (_isInitialized || !_isSupportedPlatform) {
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
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }

      final analytics = FirebaseAnalytics.instance;
      final crashlytics = FirebaseCrashlytics.instance;

      await analytics.setAnalyticsCollectionEnabled(true);
      await crashlytics.setCrashlyticsCollectionEnabled(true);

      _analytics = analytics;
      _crashlytics = crashlytics;
      _navigatorObserver = FirebaseAnalyticsObserver(analytics: analytics);
      _isInitialized = true;

      try {
        final remoteConfig = FirebaseRemoteConfig.instance;
        await remoteConfig.setConfigSettings(
          RemoteConfigSettings(
            fetchTimeout: const Duration(seconds: 5),
            minimumFetchInterval: kDebugMode
                ? Duration.zero
                : const Duration(minutes: 1),
          ),
        );
        await remoteConfig.setDefaults(const <String, Object>{
          TablaFirebaseService.adShowKey: true,
          TablaFirebaseService.onboardingAdShowKey: true,
          TablaFirebaseService.liveAdKey: '{}',
        });
        await remoteConfig.ensureInitialized();

        _remoteConfig = remoteConfig;
        _applyRemoteConfigValues(remoteConfig);
        unawaited(
          crashlytics.setCustomKey(
            TablaFirebaseService.adShowKey,
            isAdEnabled,
          ),
        );
        unawaited(
          crashlytics.setCustomKey(
            TablaFirebaseService.onboardingAdShowKey,
            isOnboardingAdEnabled,
          ),
        );
        unawaited(
          crashlytics.setCustomKey(
            '${TablaFirebaseService.liveAdKey}_count',
            _liveAdIds.length,
          ),
        );
        final syncFuture = _syncRemoteConfig(remoteConfig, crashlytics);
        _remoteConfigSyncFuture = syncFuture;
        unawaited(syncFuture);
      } catch (e) {
        debugPrint('Firebase Remote Config initialize failed: $e');
      }
    } on MissingPluginException catch (e) {
      debugPrint('Firebase initialize skipped (missing plugin): $e');
    } catch (e) {
      debugPrint('Firebase initialize failed: $e');
    }
  }

  bool _readBoolParam(
    FirebaseRemoteConfig remoteConfig,
    String key, {
    bool defaultValue = true,
  }) {
    final raw = remoteConfig.getValue(key);
    if (raw.source == ValueSource.valueStatic) {
      return defaultValue;
    }
    final normalized = raw.asString().trim().toLowerCase();
    if (normalized == 'false' || normalized == '0') {
      return false;
    }
    if (normalized == 'true' || normalized == '1') {
      return true;
    }
    return remoteConfig.getBool(key);
  }

  @visibleForTesting
  static Map<String, String> parseLiveAdJson(String rawJson) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      return const <String, String>{};
    }
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map) {
        return const <String, String>{};
      }
      final result = <String, String>{};
      for (final entry in decoded.entries) {
        final key = entry.key.toString().trim();
        final value = entry.value?.toString().trim() ?? '';
        if (key.isNotEmpty && value.isNotEmpty) {
          result[key] = value;
        }
      }
      return Map<String, String>.unmodifiable(result);
    } catch (e) {
      debugPrint('Firebase Remote Config live_ad JSON parse failed: $e');
      return const <String, String>{};
    }
  }

  void _applyRemoteConfigValues(FirebaseRemoteConfig remoteConfig) {
    _updateAdEnabled(
      _readBoolParam(remoteConfig, TablaFirebaseService.adShowKey),
    );
    _updateOnboardingAdEnabled(
      _readBoolParam(remoteConfig, TablaFirebaseService.onboardingAdShowKey),
    );
    final liveAdRaw = remoteConfig.getValue(TablaFirebaseService.liveAdKey);
    final parsedLiveAds = parseLiveAdJson(liveAdRaw.asString());
    _liveAdIds = parsedLiveAds;
    AppAdIds.updateLiveAdIds(parsedLiveAds);
  }

  void _updateAdEnabled(bool value) {
    if (_adEnabledNotifier.value != value) {
      _adEnabledNotifier.value = value;
    }
  }

  void _updateOnboardingAdEnabled(bool value) {
    if (_onboardingAdEnabledNotifier.value != value) {
      _onboardingAdEnabledNotifier.value = value;
    }
  }

  Future<void> _syncRemoteConfig(
    FirebaseRemoteConfig remoteConfig,
    FirebaseCrashlytics crashlytics,
  ) async {
    try {
      await remoteConfig.fetchAndActivate();
      _applyRemoteConfigValues(remoteConfig);
      await crashlytics.setCustomKey(
        TablaFirebaseService.adShowKey,
        isAdEnabled,
      );
      await crashlytics.setCustomKey(
        TablaFirebaseService.onboardingAdShowKey,
        isOnboardingAdEnabled,
      );
      await crashlytics.setCustomKey(
        '${TablaFirebaseService.liveAdKey}_count',
        _liveAdIds.length,
      );
      final adShowRaw = remoteConfig.getValue(TablaFirebaseService.adShowKey);
      final onboardingRaw = remoteConfig.getValue(
        TablaFirebaseService.onboardingAdShowKey,
      );
      final liveAdRaw = remoteConfig.getValue(TablaFirebaseService.liveAdKey);
      debugPrint(
        'Firebase Remote Config synced: '
        '${TablaFirebaseService.adShowKey}=$isAdEnabled '
        '(source=${adShowRaw.source.name}, raw="${adShowRaw.asString()}"), '
        '${TablaFirebaseService.onboardingAdShowKey}=$isOnboardingAdEnabled '
        '(source=${onboardingRaw.source.name}, raw="${onboardingRaw.asString()}"), '
        '${TablaFirebaseService.liveAdKey}_count=${_liveAdIds.length} '
        '(source=${liveAdRaw.source.name})',
      );
    } catch (e, stack) {
      debugPrint('Firebase Remote Config sync failed: $e');
      unawaited(
        recordError(
          e,
          stack,
          reason: 'Remote Config fetchAndActivate failed',
        ),
      );
    }
  }

  @override
  Future<void> ensureRemoteConfigSynced({
    Duration timeout = const Duration(seconds: 2),
  }) async {
    if (!_isInitialized || !_isSupportedPlatform) {
      return;
    }
    final pending = _remoteConfigSyncFuture;
    if (pending == null) {
      final remoteConfig = _remoteConfig;
      if (remoteConfig != null) {
        _applyRemoteConfigValues(remoteConfig);
      }
      return;
    }
    try {
      await pending.timeout(timeout);
    } on TimeoutException {
      debugPrint(
        'Firebase Remote Config sync timed out after ${timeout.inMilliseconds}ms; '
        'using ${TablaFirebaseService.adShowKey}=$isAdEnabled, '
        '${TablaFirebaseService.onboardingAdShowKey}=$isOnboardingAdEnabled, '
        '${TablaFirebaseService.liveAdKey}_count=${_liveAdIds.length}',
      );
    } catch (e) {
      debugPrint('Firebase Remote Config await skipped: $e');
    }
  }

  void installGlobalErrorHandlers() {
    if (!_isInitialized || !_isSupportedPlatform) return;

    final previousFlutterErrorHandler = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      previousFlutterErrorHandler?.call(details);
      unawaited(recordFlutterError(details, fatal: true));
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      unawaited(
        recordError(
          error,
          stack,
          reason: 'Uncaught PlatformDispatcher error',
          fatal: true,
        ),
      );
      return true;
    };
  }

  @override
  Future<void> logScreenView({
    required String screenName,
    String? screenClass,
  }) async {
    if (!_isInitialized) return;
    try {
      await _analytics?.logScreenView(
        screenName: screenName,
        screenClass: screenClass,
      );
      await _crashlytics?.setCustomKey('current_screen', screenName);
      await _crashlytics?.log('screen_view: $screenName');
    } catch (e) {
      debugPrint('Firebase logScreenView($screenName) skipped: $e');
    }
  }

  @override
  Future<void> logEvent(
    String name, {
    Map<String, Object>? parameters,
  }) async {
    if (!_isInitialized) return;
    try {
      await _analytics?.logEvent(
        name: name,
        parameters: parameters,
      );
      final suffix = parameters == null || parameters.isEmpty
          ? ''
          : ' $parameters';
      await _crashlytics?.log('event: $name$suffix');
    } catch (e) {
      debugPrint('Firebase logEvent($name) skipped: $e');
    }
  }

  @override
  Future<void> setUserProperty({
    required String name,
    required String? value,
  }) async {
    if (!_isInitialized) return;
    try {
      await _analytics?.setUserProperty(name: name, value: value);
    } catch (e) {
      debugPrint('Firebase setUserProperty($name) skipped: $e');
    }
  }

  @override
  Future<void> setCustomKey(String key, Object value) async {
    if (!_isInitialized) return;
    try {
      await _crashlytics?.setCustomKey(key, value);
    } catch (e) {
      debugPrint('Firebase setCustomKey($key) skipped: $e');
    }
  }

  @override
  Future<void> logBreadcrumb(String message) async {
    if (!_isInitialized) return;
    try {
      await _crashlytics?.log(message);
    } catch (e) {
      debugPrint('Firebase logBreadcrumb skipped: $e');
    }
  }

  @override
  Future<void> recordError(
    Object exception,
    StackTrace? stack, {
    String? reason,
    bool fatal = false,
  }) async {
    if (!_isInitialized) return;
    try {
      await _crashlytics?.recordError(
        exception,
        stack,
        reason: reason,
        fatal: fatal,
      );
    } catch (e) {
      debugPrint('Firebase recordError skipped: $e');
    }
  }

  @override
  Future<void> recordFlutterError(
    FlutterErrorDetails details, {
    bool fatal = false,
  }) async {
    if (!_isInitialized) return;
    try {
      if (fatal) {
        await _crashlytics?.recordFlutterFatalError(details);
      } else {
        await _crashlytics?.recordFlutterError(details);
      }
    } catch (e) {
      debugPrint('Firebase recordFlutterError skipped: $e');
    }
  }
}

class TablaFirebaseScope extends InheritedWidget {
  const TablaFirebaseScope({
    super.key,
    required this.firebaseService,
    required super.child,
  });

  final TablaFirebaseService firebaseService;

  static TablaFirebaseService? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<TablaFirebaseScope>()
        ?.firebaseService;
  }

  static TablaFirebaseService of(BuildContext context) {
    return maybeOf(context) ?? FirebaseTelemetryService.instance;
  }

  @override
  bool updateShouldNotify(TablaFirebaseScope oldWidget) {
    return firebaseService != oldWidget.firebaseService;
  }
}
