import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../data/helpers/ad_helper.dart';
import '../../data/helpers/audio_helper.dart';
import '../../data/helpers/firebase_helper.dart';
import '../../data/helpers/lessons_repository.dart';
import '../../data/helpers/preferences_helper.dart';
import '../../data/helpers/recording_helper.dart';
import '../../screens/home/bloc/home_bloc.dart';
import '../../screens/home/view/home_screen.dart';
import '../../screens/language/bloc/language_bloc.dart';
import '../../screens/language/view/language_screen.dart';
import '../../screens/lesson_practice/bloc/practice_bloc.dart';
import '../../screens/lesson_practice/view/practice_screen.dart';
import '../../screens/lessons/bloc/lesson_list_bloc.dart';
import '../../screens/lessons/model/lesson_model.dart';
import '../../screens/lessons/view/lesson_list_screen.dart';
import '../../screens/onboarding/bloc/onboarding_bloc.dart';
import '../../screens/onboarding/view/onboarding_screen.dart';
import '../../screens/recording/bloc/recording_bloc.dart';
import '../../screens/recording/view/recording_screen.dart';
import '../../screens/sensitivity/bloc/sensitivity_bloc.dart';
import '../../screens/sensitivity/view/sensitivity_screen.dart';
import '../../screens/setting/bloc/setting_bloc.dart';
import '../../screens/setting/view/setting_screen.dart';
import '../../screens/splash/bloc/splash_bloc.dart';
import '../../screens/splash/view/splash_screen.dart';
import 'app_routes.dart';

abstract final class AppRouter {
  static GoRouter createRouter({
    Duration splashDuration = const Duration(seconds: 6),
    TablaAudioService? homeAudioService,
    TablaAudioService? recordingAudioService,
    TablaAudioService? settingAudioService,
    TablaAudioService? lessonAudioService,
    TablaRecordingService? homeRecordingService,
    AppPreferences? preferences,
    LessonRepository? lessonRepository,
    TablaAdService? adService,
    TablaFirebaseService? firebaseService,
    Duration lessonDownloadTickDuration = const Duration(milliseconds: 90),
    Duration lessonListenCueDuration = const Duration(milliseconds: 950),
    Duration lessonStartCueDuration = const Duration(milliseconds: 900),
  }) {
    final telemetry = firebaseService ?? FirebaseTelemetryService.instance;
    final observer = telemetry.navigatorObserver;

    return GoRouter(
      initialLocation: AppRoutes.splash,
      observers: [
        ?observer,
      ],
      routes: [
        GoRoute(
          path: AppRoutes.splash,
          name: AppRoutes.splashName,
          builder: (context, state) {
            return BlocProvider(
              create: (_) => SplashBloc(
                splashDuration: splashDuration,
                preferences: preferences,
                adService: adService,
                firebaseService: telemetry,
              )..add(InitializeSplashEvent()),
              child: const SplashScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.onboarding,
          name: AppRoutes.onboardingName,
          builder: (context, state) {
            return BlocProvider(
              create: (_) => OnboardingBloc(
                preferences: preferences,
                firebaseService: telemetry,
              ),
              child: const OnboardingScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.language,
          name: AppRoutes.languageName,
          builder: (context, state) {
            final isFromSettings = state.extra is bool
                ? state.extra! as bool
                : false;
            return BlocProvider(
              create: (_) => LanguageBloc(
                isFromSettings: isFromSettings,
                preferences: preferences,
                firebaseService: telemetry,
              )..add(LoadLanguageEvent()),
              child: const LanguageScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.home,
          name: AppRoutes.homeName,
          builder: (context, state) {
            return BlocProvider(
              create: (_) => HomeBloc(
                audioService: homeAudioService,
                recordingService: homeRecordingService,
                preferences: preferences,
                firebaseService: telemetry,
              )..add(InitializeHomeEvent()),
              child: const HomeScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.recording,
          name: AppRoutes.recordingName,
          builder: (context, state) {
            return BlocProvider(
              create: (_) => RecordingBloc(
                audioService: recordingAudioService,
                recordingService: homeRecordingService,
                preferences: preferences,
                firebaseService: telemetry,
              )..add(LoadRecordingsEvent()),
              child: const RecordingScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.setting,
          name: AppRoutes.settingName,
          builder: (context, state) {
            return BlocProvider(
              create: (_) => SettingBloc(
                preferences: preferences,
                firebaseService: telemetry,
              )..add(LoadSettingEvent()),
              child: const SettingScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.sensitivity,
          name: AppRoutes.sensitivityName,
          builder: (context, state) {
            return BlocProvider(
              create: (_) => SensitivityBloc(
                audioService: settingAudioService,
                preferences: preferences,
                firebaseService: telemetry,
              )..add(LoadSensitivityEvent()),
              child: const SensitivityScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.lessons,
          name: AppRoutes.lessonsName,
          builder: (context, state) {
            return BlocProvider(
              create: (_) => LessonsBloc(
                lessonRepository: lessonRepository,
                preferences: preferences,
                firebaseService: telemetry,
                downloadTickDuration: lessonDownloadTickDuration,
              )..add(LoadLessonsEvent()),
              child: const LessonsScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.lessonPractice,
          name: AppRoutes.lessonPracticeName,
          builder: (context, state) {
            final lesson = state.extra as LessonItem;
            return BlocProvider(
              create: (_) => LessonPracticeBloc(
                lesson: lesson,
                audioService: lessonAudioService,
                preferences: preferences,
                firebaseService: telemetry,
                listenCueDuration: lessonListenCueDuration,
                startCueDuration: lessonStartCueDuration,
              )..add(StartLessonPracticeEvent()),
              child: const LessonPracticeScreen(),
            );
          },
        ),
      ],
    );
  }

  static final GoRouter router = createRouter();
}
