import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabla/app.dart';
import 'package:tabla/common/constants/app_ad_ids.dart';
import 'package:tabla/common/constants/app_images.dart';
import 'package:tabla/common/constants/app_sounds.dart';
import 'package:tabla/common/constants/app_strings.dart';
import 'package:tabla/common/localization/app_language.dart';
import 'package:tabla/common/localization/app_localization.dart';
import 'package:tabla/common/widgets/common_image.dart';
import 'package:tabla/common/widgets/common_native_ad.dart';
import 'package:tabla/common/widgets/common_sized_box.dart';
import 'package:tabla/core/routes/app_router.dart';
import 'package:tabla/data/helpers/ad_helper.dart';
import 'package:tabla/data/helpers/audio_helper.dart';
import 'package:tabla/data/helpers/firebase_helper.dart';
import 'package:tabla/data/helpers/lessons_repository.dart';
import 'package:tabla/data/helpers/preferences_helper.dart';
import 'package:tabla/data/helpers/recording_helper.dart';
import 'package:tabla/screens/home/model/tabla_instrument.dart';
import 'package:tabla/screens/home/model/tabla_recording.dart';
import 'package:tabla/screens/home/view/home_screen.dart';
import 'package:tabla/screens/home/widget/asset_alpha_hit_tester.dart';
import 'package:tabla/screens/home/widget/home_top_bar.dart';
import 'package:tabla/screens/language/view/language_screen.dart';
import 'package:tabla/screens/lesson_practice/view/practice_screen.dart';
import 'package:tabla/screens/lessons/model/lesson_model.dart';
import 'package:tabla/screens/lessons/view/lesson_list_screen.dart';
import 'package:tabla/screens/onboarding/view/onboarding_screen.dart';
import 'package:tabla/screens/recording/view/recording_screen.dart';
import 'package:tabla/screens/sensitivity/view/sensitivity_screen.dart';
import 'package:tabla/screens/setting/view/setting_screen.dart';
import 'package:tabla/screens/splash/view/splash_screen.dart';

class _FakeTablaAudioService implements TablaAudioService {
  bool preloaded = false;
  bool disposed = false;
  final List<String> playedAssets = [];
  final List<double> playedVolumes = [];
  String? activeBackgroundAsset;
  double backgroundVolume = 0.55;
  String? playingFilePath;
  double playingFileVolume = 1.0;

  @override
  Future<void> preload() async {
    preloaded = true;
  }

  @override
  Future<void> play(String soundAsset, {double volume = 1.0}) async {
    playedAssets.add(soundAsset);
    playedVolumes.add(volume);
  }

  @override
  Future<void> startBackground(
    String soundAsset, {
    double volume = 0.55,
  }) async {
    activeBackgroundAsset = soundAsset;
    backgroundVolume = volume;
  }

  @override
  Future<void> setBackgroundVolume(double volume) async {
    backgroundVolume = volume;
  }

  @override
  Future<void> stopBackground() async {
    activeBackgroundAsset = null;
  }

  @override
  Future<void> playFile(
    String filePath, {
    double volume = 1.0,
    VoidCallback? onComplete,
  }) async {
    playingFilePath = filePath;
    playingFileVolume = volume;
  }

  @override
  Future<void> pauseFile() async {
    playingFilePath = null;
  }

  @override
  Future<void> stopFile() async {
    playingFilePath = null;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

class _FakeTablaRecordingService implements TablaRecordingService {
  final List<TablaRecordingItem> stored = [];
  List<RecordedHitEvent> lastSavedHits = [];
  List<RecordedBgSegment> lastSavedBgSegments = [];

  @override
  Future<List<TablaRecordingItem>> loadRecordings() async {
    return List<TablaRecordingItem>.from(stored);
  }

  @override
  Future<TablaRecordingItem> saveMixedRecording({
    required int durationMs,
    required List<RecordedHitEvent> hits,
    required List<RecordedBgSegment> bgSegments,
    String? backgroundTrackLabel,
  }) async {
    lastSavedHits = List<RecordedHitEvent>.from(hits);
    lastSavedBgSegments = List<RecordedBgSegment>.from(bgSegments);
    final item = TablaRecordingItem(
      id: 'rec_${stored.length + 1}',
      title: '${AppStrings.recordingNamePrefix} #${stored.length + 1}',
      filePath: '/tmp/fake_rec_${stored.length + 1}.wav',
      createdAt: DateTime(2026, 12, 2, 16, 0),
      durationMs: durationMs,
      sizeBytes: 65536,
      hitCount: hits.length,
      backgroundTrackLabel: backgroundTrackLabel,
    );
    stored.insert(0, item);
    return item;
  }

  @override
  Future<void> deleteRecording(String id) async {
    stored.removeWhere((e) => e.id == id);
  }
}

class _FakeLessonRepository implements LessonRepository {
  _FakeLessonRepository(this.lessons);

  final List<LessonItem> lessons;

  @override
  Future<List<LessonItem>> loadLessons() async => lessons;
}

class _FakeTablaFirebaseService implements TablaFirebaseService {
  _FakeTablaFirebaseService({
    bool adEnabled = true,
    bool onboardingAdEnabled = true,
  }) : _adNotifier = ValueNotifier<bool>(adEnabled),
       _onboardingAdNotifier = ValueNotifier<bool>(onboardingAdEnabled);

  final ValueNotifier<bool> _adNotifier;
  final ValueNotifier<bool> _onboardingAdNotifier;
  bool synced = false;

  @override
  bool get isInitialized => true;

  @override
  bool get isAdEnabled => _adNotifier.value;

  @override
  ValueListenable<bool> get adEnabledListenable => _adNotifier;

  @override
  bool get isOnboardingAdEnabled => _onboardingAdNotifier.value;

  @override
  ValueListenable<bool> get onboardingAdEnabledListenable =>
      _onboardingAdNotifier;

  @override
  Map<String, String> get liveAdIds => const <String, String>{};

  @override
  NavigatorObserver? get navigatorObserver => null;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> ensureRemoteConfigSynced({
    Duration timeout = const Duration(seconds: 2),
  }) async {
    synced = true;
  }

  @override
  Future<void> logScreenView({
    required String screenName,
    String? screenClass,
  }) async {}

  @override
  Future<void> logEvent(
    String name, {
    Map<String, Object>? parameters,
  }) async {}

  @override
  Future<void> setUserProperty({
    required String name,
    required String? value,
  }) async {}

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  Future<void> logBreadcrumb(String message) async {}

  @override
  Future<void> recordError(
    Object exception,
    StackTrace? stack, {
    String? reason,
    bool fatal = false,
  }) async {}

  @override
  Future<void> recordFlutterError(
    FlutterErrorDetails details, {
    bool fatal = false,
  }) async {}
}

class _FakeTablaAdService implements TablaAdService {
  _FakeTablaAdService({
    NativeAdLoadStatus initialStatus = NativeAdLoadStatus.idle,
    InterstitialAdLoadStatus initialInterstitialStatus =
        InterstitialAdLoadStatus.idle,
    RewardedAdLoadStatus initialRewardedStatus = RewardedAdLoadStatus.idle,
  }) : _notifiers = {
         for (final slot in NativeAdSlot.values)
           slot: ValueNotifier<NativeAdSlotState>(
             NativeAdSlotState(status: initialStatus),
           ),
       },
       _interstitialNotifiers = {
         for (final slot in InterstitialAdSlot.values)
           slot: ValueNotifier<InterstitialAdSlotState>(
             InterstitialAdSlotState(status: initialInterstitialStatus),
           ),
       },
       _rewardedNotifiers = {
         for (final slot in RewardedAdSlot.values)
           slot: ValueNotifier<RewardedAdSlotState>(
             RewardedAdSlotState(status: initialRewardedStatus),
           ),
       };

  bool initialized = false;
  bool preloadedAll = false;
  RewardedAdOutcome rewardedOutcome = RewardedAdOutcome.rewardEarned;
  final List<NativeAdSlot> preloadedSlots = [];
  final List<NativeAdSlot> releasedSlots = [];
  final List<InterstitialAdSlot> preloadedInterstitialSlots = [];
  final List<InterstitialAdSlot> shownInterstitialSlots = [];
  final List<RewardedAdSlot> preloadedRewardedSlots = [];
  final List<RewardedAdSlot> shownRewardedSlots = [];
  final Set<NativeAdSlot> _mounted = {};
  final Map<NativeAdSlot, ValueNotifier<NativeAdSlotState>> _notifiers;
  final Map<InterstitialAdSlot, ValueNotifier<InterstitialAdSlotState>>
  _interstitialNotifiers;
  final Map<RewardedAdSlot, ValueNotifier<RewardedAdSlotState>>
  _rewardedNotifiers;

  void setSlotState(NativeAdSlot slot, NativeAdSlotState state) {
    _notifiers[slot]!.value = state;
  }

  @override
  Future<void> initialize() async {
    initialized = true;
  }

  @override
  Future<void> preloadAll() async {
    await initialize();
    preloadedAll = true;
    for (final slot in NativeAdSlot.values) {
      await preloadSlot(slot);
    }
  }

  @override
  Future<void> preloadSlot(NativeAdSlot slot) async {
    preloadedSlots.add(slot);
  }

  @override
  ValueListenable<NativeAdSlotState> watchSlot(NativeAdSlot slot) =>
      _notifiers[slot]!;

  @override
  NativeAd? acquireAdForMount(NativeAdSlot slot) {
    final state = _notifiers[slot]!.value;
    if (state.status != NativeAdLoadStatus.loaded ||
        state.ad == null ||
        _mounted.contains(slot)) {
      return null;
    }
    _mounted.add(slot);
    return state.ad;
  }

  @override
  void releaseMountedAd(NativeAdSlot slot, {bool reload = true}) {
    if (_mounted.remove(slot)) {
      releasedSlots.add(slot);
    }
  }

  @override
  Future<void> preloadInterstitial(InterstitialAdSlot slot) async {
    preloadedInterstitialSlots.add(slot);
  }

  @override
  ValueListenable<InterstitialAdSlotState> watchInterstitialSlot(
    InterstitialAdSlot slot,
  ) => _interstitialNotifiers[slot]!;

  @override
  Future<bool> showInterstitialIfReady(
    InterstitialAdSlot slot, {
    Duration waitTimeout = const Duration(milliseconds: 1500),
  }) async {
    shownInterstitialSlots.add(slot);
    return true;
  }

  @override
  Future<void> preloadRewarded(RewardedAdSlot slot) async {
    preloadedRewardedSlots.add(slot);
  }

  @override
  ValueListenable<RewardedAdSlotState> watchRewardedSlot(
    RewardedAdSlot slot,
  ) => _rewardedNotifiers[slot]!;

  @override
  Future<RewardedAdOutcome> showRewardedIfReady(
    RewardedAdSlot slot, {
    Duration waitTimeout = const Duration(milliseconds: 3500),
  }) async {
    shownRewardedSlots.add(slot);
    return rewardedOutcome;
  }

  @override
  Future<void> dispose() async {
    for (final notifier in _notifiers.values) {
      notifier.dispose();
    }
    for (final notifier in _interstitialNotifiers.values) {
      notifier.dispose();
    }
    for (final notifier in _rewardedNotifiers.values) {
      notifier.dispose();
    }
  }
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('plugins.flutter.io/google_mobile_ads', (
          ByteData? message,
        ) async {
          if (message != null) {
            try {
              final call = const StandardMethodCodec().decodeMethodCall(
                message,
              );
              if (call.method == '_init') {
                return const StandardMethodCodec().encodeSuccessEnvelope(null);
              }
            } catch (_) {}
          }
          return null;
        });
  });

  testWidgets(
    'Landscape SplashScreen -> OnboardingScreen -> LanguageScreen -> HomeScreen on first launch, and skips both on returning launches',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1624, 750);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      await AppPreferences().clear();
      await AppLocalization.instance.setLanguage(AppLanguage.en, persist: false);
      final fakeAudio = _FakeTablaAudioService();
      final fakeRecording = _FakeTablaRecordingService();

      final router = AppRouter.createRouter(
        splashDuration: const Duration(seconds: 6),
        homeAudioService: fakeAudio,
        homeRecordingService: fakeRecording,
      );

      await tester.pumpWidget(TablaApp(router: router));
      await tester.pump();

      expect(find.byType(SplashScreen), findsOneWidget);
      final images = tester.widgetList<CommonImage>(find.byType(CommonImage));
      expect(
        images.map((e) => e.imagePath),
        containsAll([AppImages.splashBackground, AppImages.tablaLogo]),
      );

      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      // First launch goes to OnboardingScreen (page 1 of 2, no top bar / 1/2 / Skip / Tabla)
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.text(AppStrings.onboardingTitle1), findsOneWidget);
      expect(find.text(AppStrings.appName), findsNothing);
      expect(find.text('1 / 2'), findsNothing);
      expect(find.byKey(const Key('onboarding_skip_button')), findsNothing);
      expect(find.byKey(const Key('onboarding_next_button')), findsOneWidget);
      expect(find.text(AppStrings.onboardingNextLabel), findsNothing);
      expect(find.text(AppStrings.onboardingGetStartedLabel), findsNothing);

      // Swipe to page 2
      await tester.fling(
        find.byKey(const Key('onboarding_page_view')),
        const Offset(-400, 0),
        800,
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.onboardingTitle2), findsOneWidget);
      expect(find.text('2 / 2'), findsNothing);
      expect(find.text(AppStrings.onboardingNextLabel), findsNothing);
      expect(find.text(AppStrings.onboardingGetStartedLabel), findsNothing);
      expect(
        find.byKey(const Key('onboarding_get_started_button')),
        findsOneWidget,
      );

      // Tap Get Started -> navigates to LanguageScreen
      await tester.tap(find.byKey(const Key('onboarding_get_started_button')));
      await tester.pumpAndSettle();

      expect(find.byType(LanguageScreen), findsOneWidget);
      expect(find.text(AppStrings.languageSelectionSubtitle), findsNothing);
      expect(
        AppPreferences().getBool(AppPreferences.onboarding, defaultValue: false),
        isTrue,
      );
      expect(
        AppPreferences().getBool(
          AppPreferences.isLanguageSelected,
          defaultValue: false,
        ),
        isFalse,
      );

      // Select Hindi ('hi') and tap Continue -> persists language and navigates to HomeScreen
      await tester.tap(find.byKey(const Key('language_item_hi')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('language_confirm_button')));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(HomeTopBar), findsOneWidget);
      expect(fakeAudio.preloaded, isTrue);
      expect(
        AppPreferences().getBool(
          AppPreferences.isLanguageSelected,
          defaultValue: false,
        ),
        isTrue,
      );
      expect(
        AppPreferences().getString(AppPreferences.appLanguage),
        'hi',
      );
      expect(AppLocalization.instance.currentLanguage, AppLanguage.hi);

      // Tapping recording folder navigates to RecordingScreen with Hindi text
      await tester.tap(find.byKey(const Key('home_recordings_button')));
      await tester.pumpAndSettle();
      expect(find.byType(RecordingScreen), findsOneWidget);
      expect(find.text(AppStrings.noRecordingsTitle), findsOneWidget);
      expect(find.text('अभी कोई रिकॉर्डिंग नहीं'), findsOneWidget);

      await tester.tap(find.byKey(const Key('recordings_back_button')));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      // Returning launch with onboarding=true & is_language_selected=true skips directly to HomeScreen
      final returningRouter = AppRouter.createRouter(
        splashDuration: Duration.zero,
        homeAudioService: fakeAudio,
        homeRecordingService: fakeRecording,
      );
      await tester.pumpWidget(TablaApp(router: returningRouter));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.byType(LanguageScreen), findsNothing);
    },
  );

  testWidgets(
    'Onboarding Next and Get Started buttons navigate to LanguageScreen then HomeScreen',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1624, 750);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      await AppPreferences().clear();
      await AppLocalization.instance.setLanguage(AppLanguage.en, persist: false);

      final router = AppRouter.createRouter(
        splashDuration: Duration.zero,
        homeAudioService: _FakeTablaAudioService(),
        homeRecordingService: _FakeTablaRecordingService(),
      );

      await tester.pumpWidget(TablaApp(router: router));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.onboardingTitle2), findsOneWidget);

      await tester.tap(find.byKey(const Key('onboarding_get_started_button')));
      await tester.pumpAndSettle();
      expect(find.byType(LanguageScreen), findsOneWidget);
      expect(find.text(AppStrings.languageSelectionSubtitle), findsNothing);

      await tester.tap(find.byKey(const Key('language_confirm_button')));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(
        AppPreferences().getBool(AppPreferences.onboarding, defaultValue: false),
        isTrue,
      );
      expect(
        AppPreferences().getBool(
          AppPreferences.isLanguageSelected,
          defaultValue: false,
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'HomeScreen top row cycles all background sounds sequentially then mute without extra mute button, and records tabla+music',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1624, 750);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      await AppPreferences().clear();
      await AppPreferences().setBool(AppPreferences.onboarding, true);
      await AppPreferences().setBool(AppPreferences.isLanguageSelected, true);
      await AppLocalization.instance.setLanguage(AppLanguage.en, persist: false);
      final fakeAudio = _FakeTablaAudioService();
      final fakeRecordingAudio = _FakeTablaAudioService();
      final fakeSettingAudio = _FakeTablaAudioService();
      final fakeRecording = _FakeTablaRecordingService();

      final router = AppRouter.createRouter(
        splashDuration: Duration.zero,
        homeAudioService: fakeAudio,
        recordingAudioService: fakeRecordingAudio,
        settingAudioService: fakeSettingAudio,
        homeRecordingService: fakeRecording,
      );

      await tester.pumpWidget(TablaApp(router: router));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(HomeTopBar), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(HomeTopBar),
          matching: find.byType(Text),
        ),
        findsNothing,
      );
      final topBarImages = tester.widgetList<CommonImage>(
        find.descendant(
          of: find.byType(HomeTopBar),
          matching: find.byType(CommonImage),
        ),
      );
      expect(
        topBarImages.map((e) => e.imagePath),
        isNot(contains(AppImages.logo)),
      );
      expect(find.byKey(const Key('home_record_button')), findsOneWidget);
      expect(find.byKey(const Key('home_background_button')), findsOneWidget);
      expect(
        find.byKey(const Key('home_background_off_button')),
        findsNothing,
      );
      expect(find.byKey(const Key('home_recordings_button')), findsOneWidget);
      expect(find.byKey(const Key('home_settings_button')), findsOneWidget);

      IconData currentBgIcon() {
        final icon = tester.widget<Icon>(
          find.descendant(
            of: find.byKey(const Key('home_background_button')),
            matching: find.byType(Icon),
          ),
        );
        return icon.icon!;
      }

      // Initially muted / off
      expect(fakeAudio.activeBackgroundAsset, isNull);
      expect(currentBgIcon(), Icons.music_off_rounded);

      // Cycle sequentially through all 9 background tracks 1-by-1 with no toast
      for (final track in BackgroundSoundTrack.values) {
        await tester.tap(find.byKey(const Key('home_background_button')));
        await tester.pumpAndSettle();
        expect(fakeAudio.activeBackgroundAsset, track.soundAsset);
        expect(currentBgIcon(), track.icon);
        expect(find.byType(SnackBar), findsNothing);
        // No separate mute button shown while playing
        expect(
          find.byKey(const Key('home_background_off_button')),
          findsNothing,
        );
      }

      // Next tap after last track turns background music OFF (mute) with no toast
      await tester.tap(find.byKey(const Key('home_background_button')));
      await tester.pumpAndSettle();
      expect(fakeAudio.activeBackgroundAsset, isNull);
      expect(currentBgIcon(), Icons.music_off_rounded);
      expect(find.byType(SnackBar), findsNothing);

      // Next tap starts again from track #1 (Tanpura) with no toast
      await tester.tap(find.byKey(const Key('home_background_button')));
      await tester.pumpAndSettle();
      expect(
        fakeAudio.activeBackgroundAsset,
        BackgroundSoundTrack.tanpura.soundAsset,
      );
      expect(currentBgIcon(), BackgroundSoundTrack.tanpura.icon);
      expect(find.byType(SnackBar), findsNothing);

      final playfieldRect = tester.getRect(
        find.byKey(const Key('tabla_playfield_listener')),
      );
      final layout = TablaPlayfieldLayout(playfieldRect.size);

      // Start internal recording (no mic)
      await tester.tap(find.byKey(const Key('home_record_button')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(AppStrings.recordingStartedMsg), findsOneWidget);

      // Tap Left Drum (syahi, skin, outer) + Right Drum + Pads while recording
      final leftRect = layout.leftDrumRect.shift(playfieldRect.topLeft);
      await tester.tapAt(
        Offset(
          leftRect.left + leftRect.width * 0.539,
          leftRect.top + leftRect.height * 0.457,
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(
        Offset(
          leftRect.left + leftRect.width * 0.30,
          leftRect.top + leftRect.height * 0.50,
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(
        Offset(
          leftRect.left + leftRect.width * 0.12,
          leftRect.top + leftRect.height * 0.50,
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));

      final rightRect = layout.rightDrumRect.shift(playfieldRect.topLeft);
      await tester.tapAt(
        Offset(
          rightRect.left + rightRect.width * 0.495,
          rightRect.top + rightRect.height * 0.492,
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(
        Offset(
          rightRect.left + rightRect.width * 0.25,
          rightRect.top + rightRect.height * 0.50,
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(
        Offset(
          rightRect.left + rightRect.width * 0.10,
          rightRect.top + rightRect.height * 0.50,
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));

      // Tap corner & edge pads relative to playfieldRect
      await tester.tapAt(playfieldRect.topLeft + const Offset(10, 10));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(
        Offset(playfieldRect.center.dx, playfieldRect.top + 10),
      );
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(playfieldRect.topRight + const Offset(-10, 10));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(playfieldRect.bottomLeft + const Offset(10, -10));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(
        Offset(playfieldRect.center.dx, playfieldRect.bottom - 10),
      );
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(playfieldRect.bottomRight + const Offset(-10, -10));
      await tester.pump(const Duration(milliseconds: 60));

      expect(fakeAudio.playedAssets, [
        AppSounds.tablaLeftCenter,
        AppSounds.tablaLeftSkin,
        AppSounds.tablaLeftOuter,
        AppSounds.tablaRightCenter,
        AppSounds.tablaRightSkin,
        AppSounds.tablaRightOuter,
        AppSounds.gong,
        AppSounds.crash,
        AppSounds.fill,
        AppSounds.chimes,
        AppSounds.bell,
        AppSounds.gungru,
      ]);

      // Stop recording -> saves mixed recording with both hits + Tanpura bg track
      await tester.tap(find.byKey(const Key('home_record_button')));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.recordingSavedMsg), findsOneWidget);
      expect(fakeRecording.stored.length, 1);
      expect(fakeRecording.lastSavedHits.length, 12);
      expect(fakeRecording.lastSavedBgSegments.length, 1);
      expect(
        fakeRecording.lastSavedBgSegments.first.soundAsset,
        AppSounds.tanpura,
      );

      // Tap recording folder -> navigates to RecordingScreen with RecordingBloc
      expect(
        find.descendant(
          of: find.byKey(const Key('home_recordings_button')),
          matching: find.byIcon(Icons.folder_rounded),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('home_recordings_button')));
      await tester.pumpAndSettle();

      expect(find.byType(RecordingScreen), findsOneWidget);
      expect(find.byKey(const Key('recording_play_rec_1')), findsOneWidget);
      expect(find.byKey(const Key('recording_delete_rec_1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('recording_play_rec_1')));
      await tester.pump();
      expect(fakeRecordingAudio.playingFilePath, '/tmp/fake_rec_1.wav');

      await tester.tap(find.byKey(const Key('recording_delete_rec_1')));
      await tester.pumpAndSettle();
      expect(fakeRecording.stored, isEmpty);
      expect(find.text(AppStrings.noRecordingsTitle), findsOneWidget);
      expect(find.text(AppStrings.recordingDeletedMsg), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('recordings_back_button')));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      // Tap setting icon -> navigates to SettingScreen (option list)
      await tester.tap(find.byKey(const Key('home_settings_button')));
      await tester.pumpAndSettle();
      expect(find.byType(SettingScreen), findsOneWidget);
      expect(
        find.byKey(const Key('setting_sensitivity_option')),
        findsOneWidget,
      );
      expect(find.text(AppStrings.tablaSensitivityTitle), findsOneWidget);
      expect(find.text('75% • ${AppStrings.sensitivityPunchy}'), findsOneWidget);

      // Tap sensitivity option -> navigates to SensitivityScreen
      await tester.tap(find.byKey(const Key('setting_sensitivity_option')));
      await tester.pumpAndSettle();
      expect(find.byType(SensitivityScreen), findsOneWidget);
      expect(
        find.byKey(const Key('sensitivity_test_tabla_drum')),
        findsOneWidget,
      );

      // Change sensitivity preset to Soft (30%) and test right-side tabla
      await tester.tap(find.byKey(const Key('sensitivity_preset_30')));
      await tester.pumpAndSettle();
      expect(find.text('30% • ${AppStrings.sensitivitySoft}'), findsOneWidget);

      final testDrumCenter = tester.getCenter(
        find.byKey(const Key('sensitivity_test_tabla_listener')),
      );
      await tester.tapAt(testDrumCenter);
      await tester.pump();
      expect(fakeSettingAudio.playedAssets, [AppSounds.tablaRightCenter]);
      expect(fakeSettingAudio.playedVolumes.last, closeTo(0.30, 0.01));
      expect(find.text(AppStrings.rightDrumCenterLabel), findsOneWidget);

      // Change sensitivity preset to Max (100%) and test instant playback again
      await tester.tap(find.byKey(const Key('sensitivity_preset_100')));
      await tester.pumpAndSettle();
      expect(find.text('100% • ${AppStrings.sensitivityMax}'), findsOneWidget);

      await tester.tapAt(testDrumCenter);
      await tester.pump();
      expect(fakeSettingAudio.playedVolumes.last, closeTo(1.00, 0.01));

      // Back to SettingScreen -> reflects updated 100% • Max badge & toggle 2nd option OFF
      await tester.tap(find.byKey(const Key('sensitivity_back_button')));
      await tester.pumpAndSettle();
      expect(find.byType(SettingScreen), findsOneWidget);
      expect(find.text('100% • ${AppStrings.sensitivityMax}'), findsOneWidget);

      expect(find.byKey(const Key('setting_record_bg_option')), findsOneWidget);
      expect(find.text(AppStrings.recordWithBgOnSubtitle), findsOneWidget);
      await tester.tap(find.byKey(const Key('setting_record_bg_switch')));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.recordWithBgOffSubtitle), findsOneWidget);

      // Third option: App Sound (full app volume) -> 100% down to 50%
      await tester.ensureVisible(find.byKey(const Key('setting_sound_option')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('setting_sound_option')), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);

      for (int i = 0; i < 5; i++) {
        await tester.tap(find.byKey(const Key('setting_sound_decrease')));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('50%'), findsOneWidget);

      // Fourth option: App Language -> switch to French ('fr') and switch back to English ('en')
      await tester.ensureVisible(find.byKey(const Key('setting_language_option')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('setting_language_option')), findsOneWidget);
      await tester.tap(find.byKey(const Key('setting_language_option')));
      await tester.pumpAndSettle();
      expect(find.byType(LanguageScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('language_item_fr')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('language_confirm_button')));
      await tester.pumpAndSettle();

      expect(find.byType(SettingScreen), findsOneWidget);
      expect(find.text('Paramètres'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Restore back to English so subsequent HomeScreen assertions check English strings
      await tester.ensureVisible(find.byKey(const Key('setting_language_option')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('setting_language_option')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('language_item_en')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('language_confirm_button')));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Navigate back to HomeScreen -> masterVolume 50% scales bg music & drum hits,
      // and recording still excludes bg music
      await tester.tap(find.byKey(const Key('setting_back_button')));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(fakeAudio.backgroundVolume, closeTo(0.275, 0.01));

      await tester.tap(find.byKey(const Key('home_record_button')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(AppStrings.recordingTablaOnlyStartedMsg), findsOneWidget);

      await tester.tapAt(
        Offset(
          rightRect.left + rightRect.width * 0.495,
          rightRect.top + rightRect.height * 0.492,
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(fakeAudio.playedVolumes.last, closeTo(0.50, 0.01));

      await tester.tap(find.byKey(const Key('home_record_button')));
      await tester.pumpAndSettle();
      expect(fakeRecording.lastSavedHits.length, 1);
      expect(fakeRecording.lastSavedBgSegments, isEmpty);

      // Verify RecordingScreen playback also uses 50% App Sound volume
      await tester.tap(find.byKey(const Key('home_recordings_button')));
      await tester.pumpAndSettle();
      expect(find.byType(RecordingScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('recording_play_rec_1')));
      await tester.pump();
      expect(fakeRecordingAudio.playingFileVolume, closeTo(0.50, 0.01));
    },
  );

  test(
    'All 13 language JSON files load cleanly with complete translation keys',
    () {
      const expectedCodes = [
        'en',
        'hi',
        'ar',
        'pt',
        'es',
        'fr',
        'de',
        'it',
        'ja',
        'ko',
        'zh',
        'ru',
        'tr',
      ];
      expect(
        AppLanguage.values.map((e) => e.code).toList(),
        expectedCodes,
      );

      final enRaw = File('assets/lang/en.json').readAsStringSync();
      final enMap = jsonDecode(enRaw) as Map<String, dynamic>;
      expect(enMap.isNotEmpty, isTrue);

      for (final lang in AppLanguage.values) {
        final raw = File('assets/lang/${lang.code}.json').readAsStringSync();
        final map = jsonDecode(raw) as Map<String, dynamic>;
        expect(
          map.keys.toSet(),
          enMap.keys.toSet(),
          reason: '${lang.code}.json keys must match en.json',
        );
        for (final entry in map.entries) {
          expect(
            (entry.value as String).trim().isNotEmpty,
            isTrue,
            reason: '${lang.code}.json key ${entry.key} must not be empty',
          );
        }
      }
    },
  );

  testWidgets(
    'AssetLessonRepository loads bundled lessons from assets/lessons/',
    (WidgetTester tester) async {
      const repo = AssetLessonRepository();
      final lessons = await tester.runAsync(() => repo.loadLessons());
      expect(lessons, isNotNull);
      expect(lessons!.length, greaterThanOrEqualTo(50));
      expect(
        lessons.any((l) => l.category == LessonDifficultyFilter.beginner),
        isTrue,
      );
      expect(
        lessons.any((l) => l.category == LessonDifficultyFilter.medium),
        isTrue,
      );
      expect(
        lessons.any((l) => l.category == LessonDifficultyFilter.hard),
        isTrue,
      );
    },
  );

  testWidgets(
    'Home Play navigates to Lessons, filters, downloads, plays LISTEN with highlight, then step-by-step practice',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1624, 750);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      await AppPreferences().clear();
      await AppPreferences().setBool(AppPreferences.onboarding, true);
      await AppPreferences().setBool(AppPreferences.isLanguageSelected, true);
      await AppLocalization.instance.setLanguage(AppLanguage.en, persist: false);

      final fakeHomeAudio = _FakeTablaAudioService();
      final fakeLessonAudio = _FakeTablaAudioService();
      final fakeRecording = _FakeTablaRecordingService();

      final sampleBeginner = LessonItem.fromJson(
        {
          'id': 60,
          'name': '01. Beginner',
          'difficulty': 1,
          'genre': '#beginner#undefined#undefined',
          'genreOne': 'beginner',
          'bpm': 60,
          'notes': [
            {'note': 4, 'time': 0},
            {'note': 1, 'time': 600},
            {'note': 6, 'time': 1200},
            {'note': 0, 'time': 1500},
          ],
        },
        assetPath: 'assets/lessons/beginner_01.json',
      );
      final sampleMedium = LessonItem.fromJson(
        {
          'id': 39,
          'name': 'Bagh',
          'difficulty': 3,
          'genre': '#medium#null#null',
          'bpm': 104,
          'notes': [
            {'note': 3, 'time': 0},
            {'note': 1, 'time': 500},
            {'note': 0, 'time': 900},
          ],
        },
        assetPath: 'assets/lessons/bagh.json',
      );

      final router = AppRouter.createRouter(
        splashDuration: Duration.zero,
        homeAudioService: fakeHomeAudio,
        lessonAudioService: fakeLessonAudio,
        homeRecordingService: fakeRecording,
        lessonRepository: _FakeLessonRepository([sampleBeginner, sampleMedium]),
        lessonDownloadTickDuration: const Duration(milliseconds: 50),
        lessonListenCueDuration: const Duration(milliseconds: 250),
        lessonStartCueDuration: const Duration(milliseconds: 200),
      );

      await tester.pumpWidget(TablaApp(router: router));
      await tester.pump();
      await tester.pumpAndSettle();

      // Tap Play button in HomeTopBar -> opens LessonsScreen
      expect(find.byKey(const Key('home_lessons_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('home_lessons_button')));
      await tester.pumpAndSettle();

      expect(find.byType(LessonsScreen), findsOneWidget);
      expect(find.text('01. Beginner'), findsOneWidget);
      expect(find.text('Bagh'), findsOneWidget);

      // Filter by Medium -> shows only Bagh
      await tester.tap(find.byKey(const Key('lesson_filter_medium')));
      await tester.pumpAndSettle();
      expect(find.text('Bagh'), findsOneWidget);
      expect(find.text('01. Beginner'), findsNothing);

      // Filter by Beginner -> shows only 01. Beginner
      await tester.tap(find.byKey(const Key('lesson_filter_beginner')));
      await tester.pumpAndSettle();
      expect(find.text('01. Beginner'), findsOneWidget);
      expect(find.text('Bagh'), findsNothing);

      // Tap 01. Beginner -> shows Download dialog first
      await tester.tap(find.byKey(const Key('lesson_item_60')));
      await tester.pump();
      expect(find.byKey(const Key('lessons_download_dialog')), findsOneWidget);
      expect(find.text(AppStrings.lessonDownloadingTitle), findsOneWidget);

      // Let download complete (5 ticks * 50ms) -> opens LessonPracticeScreen
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(LessonPracticeScreen), findsOneWidget);

      // LISTEN dialog appears centered once (no duplicate text), then hides before notes play
      expect(find.byKey(const Key('lesson_listen_overlay')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('lesson_listen_overlay')),
          matching: find.byType(Text),
        ),
        findsNothing,
      );

      await tester.pump(const Duration(milliseconds: 260));
      expect(find.byKey(const Key('lesson_listen_overlay')), findsNothing);

      await tester.pump(const Duration(milliseconds: 120));
      expect(
        find.byKey(const ValueKey('drum_layer_highlighted_rightOuter')),
        findsOneWidget,
      );
      expect(fakeLessonAudio.playedAssets, contains(AppSounds.tablaRightOuter));

      // Skip LISTEN -> shows START dialog once (no duplicate text), then enters PRACTICE
      await tester.tap(find.byKey(const Key('lesson_practice_skip_button')));
      await tester.pump();
      expect(find.byKey(const Key('lesson_start_overlay')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('lesson_start_overlay')),
          matching: find.byType(Text),
        ),
        findsNothing,
      );

      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('lesson_start_overlay')), findsNothing);

      // Step 1: rightOuter highlighted
      expect(
        find.byKey(const ValueKey('drum_layer_highlighted_rightOuter')),
        findsOneWidget,
      );

      final playfieldRect = tester.getRect(
        find.byKey(const Key('lesson_playfield_listener')),
      );
      final layout = TablaPlayfieldLayout(playfieldRect.size);
      final leftRect = layout.leftDrumRect.shift(playfieldRect.topLeft);
      final rightRect = layout.rightDrumRect.shift(playfieldRect.topLeft);

      // Wrong tap (leftOuter) does not advance step 1
      await tester.tapAt(
        Offset(
          leftRect.left + leftRect.width * 0.12,
          leftRect.top + leftRect.height * 0.50,
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('drum_layer_highlighted_rightOuter')),
        findsOneWidget,
      );

      // Correct tap step 1: rightOuter -> advances highlight to step 2 (leftOuter)
      await tester.tapAt(
        Offset(
          rightRect.left + rightRect.width * 0.10,
          rightRect.top + rightRect.height * 0.50,
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('drum_layer_highlighted_leftOuter')),
        findsOneWidget,
      );

      // Correct tap step 2: leftOuter -> advances highlight to step 3 (rightCenter)
      await tester.tapAt(
        Offset(
          leftRect.left + leftRect.width * 0.12,
          leftRect.top + leftRect.height * 0.50,
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('drum_layer_highlighted_rightCenter')),
        findsOneWidget,
      );

      // Correct tap step 3: rightCenter -> shows Lesson Complete dialog
      await tester.tapAt(
        Offset(
          rightRect.left + rightRect.width * 0.495,
          rightRect.top + rightRect.height * 0.492,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('lesson_complete_dialog')), findsOneWidget);
      expect(find.text(AppStrings.lessonCompleteTitle), findsOneWidget);
      expect(find.text('3/3'), findsOneWidget);
      expect(find.text('1'), findsWidgets);

      // Replay restarts LISTEN phase
      await tester.tap(find.byKey(const Key('lesson_replay_button')));
      await tester.pump();
      expect(find.byKey(const Key('lesson_listen_overlay')), findsOneWidget);

      // Skip & finish again, then return to LessonsScreen cleanly
      await tester.tap(find.byKey(const Key('lesson_practice_skip_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      await tester.tapAt(
        Offset(
          rightRect.left + rightRect.width * 0.10,
          rightRect.top + rightRect.height * 0.50,
        ),
      );
      await tester.pump();
      await tester.tapAt(
        Offset(
          leftRect.left + leftRect.width * 0.12,
          leftRect.top + leftRect.height * 0.50,
        ),
      );
      await tester.pump();
      await tester.tapAt(
        Offset(
          rightRect.left + rightRect.width * 0.495,
          rightRect.top + rightRect.height * 0.492,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('lesson_done_button')));
      await tester.pumpAndSettle();
      expect(find.byType(LessonsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Splash preloads all 3 native ad slots and Onboarding/Language render CommonNativeAd cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1624, 750);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      await AppPreferences().clear();
      await AppLocalization.instance.setLanguage(AppLanguage.en, persist: false);

      final fakeAds = _FakeTablaAdService(
        initialStatus: NativeAdLoadStatus.loading,
      );

      expect(AppAdIds.nativeAdFactoryId, 'tabla_bottom_native_ad');
      expect(
        NativeAdSlot.values.map(AppAdIds.adUnitIdFor).toList(),
        hasLength(8),
      );

      final router = AppRouter.createRouter(
        splashDuration: Duration.zero,
        adService: fakeAds,
        homeAudioService: _FakeTablaAudioService(),
        homeRecordingService: _FakeTablaRecordingService(),
      );

      await tester.pumpWidget(TablaApp(router: router, adService: fakeAds));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(fakeAds.initialized, isTrue);
      expect(fakeAds.preloadedAll, isTrue);
      expect(
        fakeAds.preloadedSlots,
        containsAll([
          NativeAdSlot.onboardingPage1,
          NativeAdSlot.onboardingPage2,
          NativeAdSlot.languageSelection,
          NativeAdSlot.homeTop,
        ]),
      );

      // Onboarding Page 1: no placeholder container shown when ad is loading/not ready
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(
        find.byKey(const Key('native_ad_loading_onboardingPage1')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('native_ad_container_onboardingPage1')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(CommonNativeAd),
          matching: find.byType(SBShrink),
        ),
        findsOneWidget,
      );
      expect(find.text(AppStrings.onboardingNextLabel), findsNothing);

      // Go to Onboarding Page 2: no placeholder container shown when ad is loading/not ready
      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('native_ad_loading_onboardingPage2')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('native_ad_container_onboardingPage2')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(CommonNativeAd),
          matching: find.byType(SBShrink),
        ),
        findsOneWidget,
      );
      expect(find.text(AppStrings.onboardingGetStartedLabel), findsNothing);

      // Go to LanguageScreen: no placeholder container shown when ad is loading/not ready
      await tester.tap(find.byKey(const Key('onboarding_get_started_button')));
      await tester.pumpAndSettle();
      expect(find.byType(LanguageScreen), findsOneWidget);
      expect(
        find.byKey(const Key('native_ad_loading_languageSelection')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('native_ad_container_languageSelection')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(CommonNativeAd),
          matching: find.byType(SBShrink),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('language_confirm_button')), findsOneWidget);

      // Continue to HomeScreen -> CommonNativeAd(homeTop) mounted in top bar
      await tester.tap(find.byKey(const Key('language_confirm_button')));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is CommonNativeAd && w.slot == NativeAdSlot.homeTop,
        ),
        findsOneWidget,
      );

      // Open RecordingScreen -> CommonNativeAd(recordingTop) mounted in header
      await tester.tap(find.byKey(const Key('home_recordings_button')));
      await tester.pumpAndSettle();
      expect(find.byType(RecordingScreen), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is CommonNativeAd && w.slot == NativeAdSlot.recordingTop,
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('recordings_back_button')));
      await tester.pumpAndSettle();

      // Open SettingScreen -> CommonNativeAd(settingTop) mounted in header
      await tester.tap(find.byKey(const Key('home_settings_button')));
      await tester.pumpAndSettle();
      expect(find.byType(SettingScreen), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is CommonNativeAd && w.slot == NativeAdSlot.settingTop,
        ),
        findsOneWidget,
      );

      // Open SensitivityScreen -> CommonNativeAd(sensitivityTop) mounted in header
      await tester.tap(find.byKey(const Key('setting_sensitivity_option')));
      await tester.pumpAndSettle();
      expect(find.byType(SensitivityScreen), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is CommonNativeAd && w.slot == NativeAdSlot.sensitivityTop,
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'CommonNativeAd shows empty space when loading/failed and fixed compact photo ad container when loaded',
    (WidgetTester tester) async {
      final fakeAds = _FakeTablaAdService();
      final testAd = NativeAd(
        adUnitId: AppAdIds.onboardingPage1NativeId,
        factoryId: AppAdIds.nativeAdFactoryId,
        listener: NativeAdListener(),
        request: const AdRequest(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: CommonNativeAd(
                slot: NativeAdSlot.onboardingPage1,
                height: 52,
                adService: fakeAds,
                adWidgetBuilder: (context, ad) => const SBBox(
                  key: Key('fake_platform_native_ad'),
                  height: 52,
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.byType(SBShrink), findsOneWidget);

      // Loading and failed states must also render pure empty space (no container box)
      fakeAds.setSlotState(
        NativeAdSlot.onboardingPage1,
        const NativeAdSlotState(status: NativeAdLoadStatus.loading),
      );
      await tester.pump();
      expect(find.byType(SBShrink), findsOneWidget);
      expect(find.byType(Container), findsNothing);

      fakeAds.setSlotState(
        NativeAdSlot.onboardingPage1,
        const NativeAdSlotState(status: NativeAdLoadStatus.failed),
      );
      await tester.pump();
      expect(find.byType(SBShrink), findsOneWidget);
      expect(find.byType(Container), findsNothing);

      // Loaded state uses fixed compact height (52) without expanding the bar
      fakeAds.setSlotState(
        NativeAdSlot.onboardingPage1,
        NativeAdSlotState(status: NativeAdLoadStatus.loaded, ad: testAd),
      );
      await tester.pump();
      final containerFinder = find.byKey(
        const Key('native_ad_container_onboardingPage1'),
      );
      expect(containerFinder, findsOneWidget);
      expect(find.byKey(const Key('fake_platform_native_ad')), findsOneWidget);
      expect(tester.getSize(containerFinder).height, 52.0);

      await tester.pumpWidget(const MaterialApp(home: SBShrink()));
      expect(fakeAds.releasedSlots, contains(NativeAdSlot.onboardingPage1));
    },
  );

  testWidgets(
    'Remote Config onboarding_ad_show=false disables ads on Splash, Onboarding, and Language flow while keeping Home and Settings->Language ads',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1624, 750);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      await AppPreferences().clear();
      await AppLocalization.instance.setLanguage(AppLanguage.en, persist: false);

      final fakeAds = _FakeTablaAdService(
        initialStatus: NativeAdLoadStatus.loading,
      );
      final fakeFirebase = _FakeTablaFirebaseService(
        onboardingAdEnabled: false,
      );

      final router = AppRouter.createRouter(
        splashDuration: Duration.zero,
        adService: fakeAds,
        firebaseService: fakeFirebase,
        homeAudioService: _FakeTablaAudioService(),
        homeRecordingService: _FakeTablaRecordingService(),
      );

      await tester.pumpWidget(
        TablaApp(
          router: router,
          adService: fakeAds,
          firebaseService: fakeFirebase,
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      expect(fakeFirebase.synced, isTrue);
      // Onboarding & splash ads must NOT be preloaded or shown
      expect(fakeAds.preloadedAll, isFalse);
      expect(
        fakeAds.preloadedInterstitialSlots,
        isNot(contains(InterstitialAdSlot.splash)),
      );
      expect(
        fakeAds.shownInterstitialSlots,
        isNot(contains(InterstitialAdSlot.splash)),
      );
      expect(
        fakeAds.preloadedSlots,
        isNot(contains(NativeAdSlot.onboardingPage1)),
      );
      expect(
        fakeAds.preloadedSlots,
        isNot(contains(NativeAdSlot.onboardingPage2)),
      );
      expect(
        fakeAds.preloadedSlots,
        isNot(contains(NativeAdSlot.languageSelection)),
      );
      expect(fakeAds.preloadedSlots, contains(NativeAdSlot.homeTop));

      // Onboarding Page 1 & Page 2: no CommonNativeAd mounted
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.byType(CommonNativeAd), findsNothing);

      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();
      expect(find.byType(CommonNativeAd), findsNothing);

      // Complete onboarding -> LanguageScreen without onboardingComplete interstitial
      await tester.tap(find.byKey(const Key('onboarding_get_started_button')));
      await tester.pumpAndSettle();
      expect(find.byType(LanguageScreen), findsOneWidget);
      expect(
        fakeAds.preloadedInterstitialSlots,
        isNot(contains(InterstitialAdSlot.onboardingComplete)),
      );
      expect(
        fakeAds.shownInterstitialSlots,
        isNot(contains(InterstitialAdSlot.onboardingComplete)),
      );
      // Onboarding LanguageScreen: no CommonNativeAd mounted
      expect(find.byType(CommonNativeAd), findsNothing);
      expect(
        fakeAds.preloadedInterstitialSlots,
        isNot(contains(InterstitialAdSlot.languageComplete)),
      );

      // Confirm language -> HomeScreen without languageComplete interstitial
      await tester.tap(find.byKey(const Key('language_confirm_button')));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(
        fakeAds.shownInterstitialSlots,
        isNot(contains(InterstitialAdSlot.languageComplete)),
      );
      expect(
        fakeAds.preloadedSlots,
        isNot(contains(NativeAdSlot.languageSelection)),
      );
      // HomeScreen still keeps its native ad
      expect(
        find.byWidgetPredicate(
          (w) => w is CommonNativeAd && w.slot == NativeAdSlot.homeTop,
        ),
        findsOneWidget,
      );

      // Settings -> Language still keeps its native ad & backPress interstitial
      await tester.tap(find.byKey(const Key('home_settings_button')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('setting_language_option')),
        150,
        scrollable: find.descendant(
          of: find.byType(SettingScreen),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.ensureVisible(
        find.byKey(const Key('setting_language_option')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('setting_language_option')));
      await tester.pumpAndSettle();
      expect(find.byType(LanguageScreen), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is CommonNativeAd && w.slot == NativeAdSlot.languageSelection,
        ),
        findsOneWidget,
      );
      expect(
        fakeAds.preloadedInterstitialSlots,
        contains(InterstitialAdSlot.backPress),
      );
    },
  );

  testWidgets(
    'Remote Config onboarding_ad_show=false disables Splash interstitial even on returning Splash->Home',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1624, 750);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      await AppPreferences().clear();
      await AppPreferences().setBool(AppPreferences.onboarding, true);
      await AppPreferences().setBool(AppPreferences.isLanguageSelected, true);
      await AppLocalization.instance.setLanguage(AppLanguage.en, persist: false);

      final fakeAds = _FakeTablaAdService(
        initialStatus: NativeAdLoadStatus.loading,
      );
      final fakeFirebase = _FakeTablaFirebaseService(
        onboardingAdEnabled: false,
      );

      final router = AppRouter.createRouter(
        splashDuration: Duration.zero,
        adService: fakeAds,
        firebaseService: fakeFirebase,
        homeAudioService: _FakeTablaAudioService(),
        homeRecordingService: _FakeTablaRecordingService(),
      );

      await tester.pumpWidget(
        TablaApp(
          router: router,
          adService: fakeAds,
          firebaseService: fakeFirebase,
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(
        fakeAds.preloadedInterstitialSlots,
        isNot(contains(InterstitialAdSlot.splash)),
      );
      expect(
        fakeAds.shownInterstitialSlots,
        isNot(contains(InterstitialAdSlot.splash)),
      );
      expect(fakeAds.preloadedSlots, contains(NativeAdSlot.homeTop));
    },
  );

  testWidgets(
    'Remote Config onboarding_ad_show=true preloads and shows all ads in Splash, Onboarding, and Language flow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1624, 750);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      await AppPreferences().clear();
      await AppLocalization.instance.setLanguage(AppLanguage.en, persist: false);

      final fakeAds = _FakeTablaAdService(
        initialStatus: NativeAdLoadStatus.loading,
      );
      final fakeFirebase = _FakeTablaFirebaseService(
        onboardingAdEnabled: true,
      );

      final router = AppRouter.createRouter(
        splashDuration: Duration.zero,
        adService: fakeAds,
        firebaseService: fakeFirebase,
        homeAudioService: _FakeTablaAudioService(),
        homeRecordingService: _FakeTablaRecordingService(),
      );

      await tester.pumpWidget(
        TablaApp(
          router: router,
          adService: fakeAds,
          firebaseService: fakeFirebase,
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      expect(fakeFirebase.synced, isTrue);
      expect(fakeAds.preloadedAll, isTrue);
      expect(
        fakeAds.preloadedInterstitialSlots,
        contains(InterstitialAdSlot.splash),
      );
      expect(
        fakeAds.shownInterstitialSlots,
        contains(InterstitialAdSlot.splash),
      );

      // Onboarding Page 1 & Page 2 mount their native ads
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is CommonNativeAd && w.slot == NativeAdSlot.onboardingPage1,
        ),
        findsOneWidget,
      );
      expect(
        fakeAds.preloadedInterstitialSlots,
        contains(InterstitialAdSlot.onboardingComplete),
      );

      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) => w is CommonNativeAd && w.slot == NativeAdSlot.onboardingPage2,
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('onboarding_get_started_button')));
      await tester.pumpAndSettle();
      expect(
        fakeAds.shownInterstitialSlots,
        contains(InterstitialAdSlot.onboardingComplete),
      );

      // Language screen mounts native ad & preloads/shows languageComplete interstitial
      expect(find.byType(LanguageScreen), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is CommonNativeAd && w.slot == NativeAdSlot.languageSelection,
        ),
        findsOneWidget,
      );
      expect(
        fakeAds.preloadedInterstitialSlots,
        contains(InterstitialAdSlot.languageComplete),
      );

      await tester.tap(find.byKey(const Key('language_confirm_button')));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(
        fakeAds.shownInterstitialSlots,
        contains(InterstitialAdSlot.languageComplete),
      );
    },
  );

  testWidgets(
    'Remote Config ad_show=false disables ALL ads across the entire app (no pre-cache, no show, no native ad UI)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1624, 750);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      await AppPreferences().clear();
      await AppLocalization.instance.setLanguage(AppLanguage.en, persist: false);

      final fakeAds = _FakeTablaAdService(
        initialStatus: NativeAdLoadStatus.loading,
      );
      final fakeFirebase = _FakeTablaFirebaseService(
        adEnabled: false,
        onboardingAdEnabled: true,
      );
      final sampleLesson = LessonItem.fromJson(
        {
          'id': 60,
          'name': '01. Beginner',
          'difficulty': 1,
          'genre': '#beginner#null#null',
          'bpm': 60,
          'notes': [
            {'note': 3, 'time': 0},
          ],
        },
        assetPath: 'assets/lessons/beginner_01.json',
      );

      final router = AppRouter.createRouter(
        splashDuration: Duration.zero,
        adService: fakeAds,
        firebaseService: fakeFirebase,
        homeAudioService: _FakeTablaAudioService(),
        lessonAudioService: _FakeTablaAudioService(),
        homeRecordingService: _FakeTablaRecordingService(),
        lessonRepository: _FakeLessonRepository([sampleLesson]),
        lessonDownloadTickDuration: const Duration(milliseconds: 20),
        lessonListenCueDuration: const Duration(milliseconds: 50),
        lessonStartCueDuration: const Duration(milliseconds: 50),
      );

      await tester.pumpWidget(
        TablaApp(
          router: router,
          adService: fakeAds,
          firebaseService: fakeFirebase,
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      // Onboarding -> Language -> Home
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.byType(CommonNativeAd), findsNothing);
      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('onboarding_get_started_button')));
      await tester.pumpAndSettle();
      expect(find.byType(LanguageScreen), findsOneWidget);
      expect(find.byType(CommonNativeAd), findsNothing);
      await tester.tap(find.byKey(const Key('language_confirm_button')));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      // Home -> Recording -> Back
      await tester.tap(find.byKey(const Key('home_recordings_button')));
      await tester.pumpAndSettle();
      expect(find.byType(RecordingScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('recordings_back_button')));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      // Home -> Settings -> Sensitivity -> Back -> Language -> Back -> Home
      await tester.tap(find.byKey(const Key('home_settings_button')));
      await tester.pumpAndSettle();
      expect(find.byType(SettingScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('setting_sensitivity_option')));
      await tester.pumpAndSettle();
      expect(find.byType(SensitivityScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('sensitivity_back_button')));
      await tester.pumpAndSettle();
      expect(find.byType(SettingScreen), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('setting_language_option')),
        150,
        scrollable: find.descendant(
          of: find.byType(SettingScreen),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.ensureVisible(
        find.byKey(const Key('setting_language_option')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('setting_language_option')));
      await tester.pumpAndSettle();
      expect(find.byType(LanguageScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('language_back_button')));
      await tester.pumpAndSettle();
      expect(find.byType(SettingScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('setting_back_button')));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      // Home -> Lessons -> Category tap -> Lesson tap -> Download & Practice -> Back
      await tester.tap(find.byKey(const Key('home_lessons_button')));
      await tester.pumpAndSettle();
      expect(find.byType(LessonsScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('lesson_filter_beginner')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lesson_item_60')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(LessonPracticeScreen), findsOneWidget);

      // Zero ad preloads and zero ad shows across the entire app
      expect(fakeAds.preloadedAll, isFalse);
      expect(fakeAds.preloadedSlots, isEmpty);
      expect(fakeAds.preloadedInterstitialSlots, isEmpty);
      expect(fakeAds.shownInterstitialSlots, isEmpty);
      expect(fakeAds.preloadedRewardedSlots, isEmpty);
      expect(fakeAds.shownRewardedSlots, isEmpty);
    },
  );

  testWidgets(
    'Remote Config ad_show=true keeps Home, Settings, and Lessons interstitial/rewarded/native ads active',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1624, 750);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      await AppPreferences().clear();
      await AppPreferences().setBool(AppPreferences.onboarding, true);
      await AppPreferences().setBool(AppPreferences.isLanguageSelected, true);
      await AppLocalization.instance.setLanguage(AppLanguage.en, persist: false);

      final fakeAds = _FakeTablaAdService();
      final fakeFirebase = _FakeTablaFirebaseService(
        adEnabled: true,
        onboardingAdEnabled: true,
      );
      final sampleLesson = LessonItem.fromJson(
        {
          'id': 60,
          'name': '01. Beginner',
          'difficulty': 1,
          'genre': '#beginner#null#null',
          'bpm': 60,
          'notes': [
            {'note': 3, 'time': 0},
          ],
        },
        assetPath: 'assets/lessons/beginner_01.json',
      );

      final router = AppRouter.createRouter(
        splashDuration: Duration.zero,
        adService: fakeAds,
        firebaseService: fakeFirebase,
        homeAudioService: _FakeTablaAudioService(),
        lessonAudioService: _FakeTablaAudioService(),
        homeRecordingService: _FakeTablaRecordingService(),
        lessonRepository: _FakeLessonRepository([sampleLesson]),
        lessonDownloadTickDuration: const Duration(milliseconds: 20),
        lessonListenCueDuration: const Duration(milliseconds: 50),
        lessonStartCueDuration: const Duration(milliseconds: 50),
      );

      await tester.pumpWidget(
        TablaApp(
          router: router,
          adService: fakeAds,
          firebaseService: fakeFirebase,
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(fakeAds.preloadedSlots, contains(NativeAdSlot.homeTop));

      await tester.tap(find.byKey(const Key('home_lessons_button')));
      await tester.pumpAndSettle();
      expect(find.byType(LessonsScreen), findsOneWidget);
      expect(fakeAds.preloadedSlots, contains(NativeAdSlot.lessonsTop));
      expect(
        fakeAds.preloadedRewardedSlots,
        contains(RewardedAdSlot.lessonUnlock),
      );

      await tester.tap(find.byKey(const Key('lesson_filter_beginner')));
      await tester.pumpAndSettle();
      expect(
        fakeAds.shownInterstitialSlots,
        contains(InterstitialAdSlot.lessonCategory),
      );

      await tester.tap(find.byKey(const Key('lesson_item_60')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        fakeAds.shownRewardedSlots,
        contains(RewardedAdSlot.lessonUnlock),
      );
    },
  );

  test(
    'AppAdIds uses test IDs in debug mode and Remote Config live_ad IDs in release mode',
    () {
      addTearDown(() {
        AppAdIds.debugModeOverrideForTest = null;
        AppAdIds.updateLiveAdIds(const <String, String>{});
      });

      final parsed = FirebaseTelemetryService.parseLiveAdJson(
        jsonEncode({
          'onboarding_page_1_native_id': 'ca-app-pub-111/native1',
          'onboarding_page_2_native_id': '',
          'home_top_native_id': '  ca-app-pub-111/home  ',
          'splash_interstitial_id': 'ca-app-pub-111/splash',
          'lesson_unlock_rewarded_id': 'ca-app-pub-111/rewarded',
        }),
      );

      expect(parsed, hasLength(4));
      expect(parsed['home_top_native_id'], 'ca-app-pub-111/home');
      expect(parsed.containsKey('onboarding_page_2_native_id'), isFalse);

      AppAdIds.updateLiveAdIds(parsed);

      // Debug mode: always returns official Google test ad IDs
      AppAdIds.debugModeOverrideForTest = true;
      expect(
        AppAdIds.adUnitIdFor(NativeAdSlot.onboardingPage1),
        'ca-app-pub-3940256099942544/2247696110',
      );
      expect(
        AppAdIds.adUnitIdFor(NativeAdSlot.homeTop),
        'ca-app-pub-3940256099942544/2247696110',
      );
      expect(
        AppAdIds.interstitialAdUnitIdFor(InterstitialAdSlot.splash),
        'ca-app-pub-3940256099942544/1033173712',
      );
      expect(
        AppAdIds.rewardedAdUnitIdFor(RewardedAdSlot.lessonUnlock),
        'ca-app-pub-3940256099942544/5224354917',
      );

      // Release mode: returns live_ad Remote Config IDs (empty if unconfigured)
      AppAdIds.debugModeOverrideForTest = false;
      expect(
        AppAdIds.adUnitIdFor(NativeAdSlot.onboardingPage1),
        'ca-app-pub-111/native1',
      );
      expect(AppAdIds.adUnitIdFor(NativeAdSlot.onboardingPage2), isEmpty);
      expect(
        AppAdIds.adUnitIdFor(NativeAdSlot.homeTop),
        'ca-app-pub-111/home',
      );
      expect(
        AppAdIds.interstitialAdUnitIdFor(InterstitialAdSlot.splash),
        'ca-app-pub-111/splash',
      );
      expect(
        AppAdIds.rewardedAdUnitIdFor(RewardedAdSlot.lessonUnlock),
        'ca-app-pub-111/rewarded',
      );
    },
  );
}
