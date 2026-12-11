import '../localization/app_localization.dart';
import 'app_images.dart';
import 'app_sounds.dart';

abstract final class AppStrings {
  static String get appName =>
      AppLocalization.instance.tr('app_name', fallback: 'Tabla');
  static String get splashTagline => AppLocalization.instance.tr(
    'splash_tagline',
    fallback: "India's Mystical Drum",
  );
  static String get splashLoading => AppLocalization.instance.tr(
    'splash_loading',
    fallback: 'Preparing instruments...',
  );
  static String get homeTitle =>
      AppLocalization.instance.tr('home_title', fallback: 'Tabla');

  // Usable Home Asset Strings
  static const String backgroundImageAsset = AppImages.background;
  static const String headerBackgroundImageAsset = AppImages.headerBackground;
  static const String logoImageAsset = AppImages.logo;
  static const String listenImageAsset = AppImages.listen;
  static const String recordIconAsset = AppImages.btRecord;
  static const String stopIconAsset = AppImages.btStop;
  static const String playIconAsset = AppImages.btPlay;
  static const String pauseIconAsset = AppImages.btPause;
  static const String trashIconAsset = AppImages.btTrash;

  static const String tablaLeftOuterImageAsset = AppImages.tablaLeftMain;
  static const String tablaLeftSkinImageAsset = AppImages.tablaLeftMid;
  static const String tablaLeftCenterImageAsset = AppImages.tablaLeftInner;
  static const String tablaRightOuterImageAsset = AppImages.tablaRightMain;
  static const String tablaRightSkinImageAsset = AppImages.tablaRightMid;
  static const String tablaRightCenterImageAsset = AppImages.tablaRightInner;

  static const String padTopLeftImageAsset = AppImages.padTopLeft;
  static const String padTopLeftBrightImageAsset = AppImages.padTopLeftBright;
  static const String padTopCenterImageAsset = AppImages.padTopCenter;
  static const String padTopCenterBrightImageAsset =
      AppImages.padTopCenterBright;
  static const String padTopRightImageAsset = AppImages.padTopRight;
  static const String padTopRightBrightImageAsset = AppImages.padTopRightBright;
  static const String padBottomLeftImageAsset = AppImages.padBottomLeft;
  static const String padBottomLeftBrightImageAsset =
      AppImages.padBottomLeftBright;
  static const String padBottomCenterImageAsset = AppImages.padBottomCenter;
  static const String padBottomCenterBrightImageAsset =
      AppImages.padBottomCenterBright;
  static const String padBottomRightImageAsset = AppImages.padBottomRight;
  static const String padBottomRightBrightImageAsset =
      AppImages.padBottomRightBright;

  // Usable Home Sound Asset Strings
  static const String tablaLeftOuterSoundAsset = AppSounds.tablaLeftOuter;
  static const String tablaLeftSkinSoundAsset = AppSounds.tablaLeftSkin;
  static const String tablaLeftCenterSoundAsset = AppSounds.tablaLeftCenter;
  static const String tablaRightOuterSoundAsset = AppSounds.tablaRightOuter;
  static const String tablaRightSkinSoundAsset = AppSounds.tablaRightSkin;
  static const String tablaRightCenterSoundAsset = AppSounds.tablaRightCenter;

  static const String gongSoundAsset = AppSounds.gong;
  static const String crashSoundAsset = AppSounds.crash;
  static const String fillSoundAsset = AppSounds.fill;
  static const String chimesSoundAsset = AppSounds.chimes;
  static const String bellSoundAsset = AppSounds.bell;
  static const String gungruSoundAsset = AppSounds.gungru;

  // Background Sound Asset Strings
  static const String tanpuraSoundAsset = AppSounds.tanpura;
  static const String wavesSoundAsset = AppSounds.waves;
  static const String windSoundAsset = AppSounds.wind;
  static const String riverSoundAsset = AppSounds.river;
  static const String fireSoundAsset = AppSounds.fire;
  static const String forestSoundAsset = AppSounds.forest;
  static const String nightSoundAsset = AppSounds.night;
  static const String spaceSoundAsset = AppSounds.space;
  static const String rainSoundAsset = AppSounds.rain;

  // Semantic Instrument & Pad Labels
  static String get leftDrumOuterLabel => AppLocalization.instance.tr(
    'left_drum_outer_label',
    fallback: 'Left tabla outer rim',
  );
  static String get leftDrumSkinLabel => AppLocalization.instance.tr(
    'left_drum_skin_label',
    fallback: 'Left tabla skin',
  );
  static String get leftDrumCenterLabel => AppLocalization.instance.tr(
    'left_drum_center_label',
    fallback: 'Left tabla black center',
  );
  static String get rightDrumOuterLabel => AppLocalization.instance.tr(
    'right_drum_outer_label',
    fallback: 'Right tabla outer rim',
  );
  static String get rightDrumSkinLabel => AppLocalization.instance.tr(
    'right_drum_skin_label',
    fallback: 'Right tabla skin',
  );
  static String get rightDrumCenterLabel => AppLocalization.instance.tr(
    'right_drum_center_label',
    fallback: 'Right tabla black center',
  );

  static String get gongPadLabel =>
      AppLocalization.instance.tr('gong_pad_label', fallback: 'Gong pad');
  static String get crashPadLabel =>
      AppLocalization.instance.tr('crash_pad_label', fallback: 'Crash pad');
  static String get fillPadLabel =>
      AppLocalization.instance.tr('fill_pad_label', fallback: 'Fill pad');
  static String get chimesPadLabel =>
      AppLocalization.instance.tr('chimes_pad_label', fallback: 'Chimes pad');
  static String get bellPadLabel =>
      AppLocalization.instance.tr('bell_pad_label', fallback: 'Bell pad');
  static String get gungruPadLabel =>
      AppLocalization.instance.tr('gungru_pad_label', fallback: 'Gungru pad');

  // Top Bar, Background & Recording Labels
  static String get recordLabel =>
      AppLocalization.instance.tr('record_label', fallback: 'Record');
  static String get stopLabel =>
      AppLocalization.instance.tr('stop_label', fallback: 'Stop');
  static String get savingLabel =>
      AppLocalization.instance.tr('saving_label', fallback: 'Saving...');
  static String get recordingsLabel =>
      AppLocalization.instance.tr('recordings_label', fallback: 'Recordings');
  static String get backgroundSoundPrefix => AppLocalization.instance.tr(
    'background_sound_prefix',
    fallback: 'BG',
  );
  static String get backgroundOffLabel =>
      AppLocalization.instance.tr('background_off_label', fallback: 'Off');
  static String get backgroundSoundTitle => AppLocalization.instance.tr(
    'background_sound_title',
    fallback: 'Background Sound',
  );
  static String get backgroundSoundSubtitle => AppLocalization.instance.tr(
    'background_sound_subtitle',
    fallback: 'Selected sound plays in a loop and is recorded with your tabla.',
  );
  static String get backgroundVolumeLabel => AppLocalization.instance.tr(
    'background_volume_label',
    fallback: 'Volume',
  );

  static String get bgTanpura =>
      AppLocalization.instance.tr('bg_tanpura', fallback: 'Tanpura');
  static String get bgWaves =>
      AppLocalization.instance.tr('bg_waves', fallback: 'Waves');
  static String get bgWind =>
      AppLocalization.instance.tr('bg_wind', fallback: 'Wind');
  static String get bgRiver =>
      AppLocalization.instance.tr('bg_river', fallback: 'River');
  static String get bgFire =>
      AppLocalization.instance.tr('bg_fire', fallback: 'Fire');
  static String get bgForest =>
      AppLocalization.instance.tr('bg_forest', fallback: 'Forest');
  static String get bgNight =>
      AppLocalization.instance.tr('bg_night', fallback: 'Night');
  static String get bgSpace =>
      AppLocalization.instance.tr('bg_space', fallback: 'Space');
  static String get bgRain =>
      AppLocalization.instance.tr('bg_rain', fallback: 'Rain');

  static String get noRecordingsTitle => AppLocalization.instance.tr(
    'no_recordings_title',
    fallback: 'No recordings yet',
  );
  static String get noRecordingsSubtitle => AppLocalization.instance.tr(
    'no_recordings_subtitle',
    fallback: 'Tap Record in the top bar and play the tabla or background sound.',
  );
  static String get recordingNamePrefix => AppLocalization.instance.tr(
    'recording_name_prefix',
    fallback: 'Tabla Session',
  );
  static String get hitsSuffix =>
      AppLocalization.instance.tr('hits_suffix', fallback: 'hits');
  static String get withBgLabel =>
      AppLocalization.instance.tr('with_bg_label', fallback: 'with');
  static String get closeLabel =>
      AppLocalization.instance.tr('close_label', fallback: 'Close');
  static String get viewLabel =>
      AppLocalization.instance.tr('view_label', fallback: 'View');
  static String get backLabel =>
      AppLocalization.instance.tr('back_label', fallback: 'Back');
  static String get deleteLabel =>
      AppLocalization.instance.tr('delete_label', fallback: 'Delete');
  static String get recordingsFolderTooltip => AppLocalization.instance.tr(
    'recordings_folder_tooltip',
    fallback: 'Recordings folder',
  );

  // SnackBar Messages
  static String get recordingStartedMsg => AppLocalization.instance.tr(
    'recording_started_msg',
    fallback: 'Recording tabla & background audio (no mic)',
  );
  static String get recordingTablaOnlyStartedMsg => AppLocalization.instance.tr(
    'recording_tabla_only_started_msg',
    fallback: 'Recording tabla audio only (no background music)',
  );
  static String get recordingSavedMsg => AppLocalization.instance.tr(
    'recording_saved_msg',
    fallback: 'Recording saved to app library',
  );
  static String get recordingEmptyMsg => AppLocalization.instance.tr(
    'recording_empty_msg',
    fallback: 'Play a tabla hit or background sound to save a recording',
  );
  static String get recordingDeletedMsg => AppLocalization.instance.tr(
    'recording_deleted_msg',
    fallback: 'Recording deleted',
  );
  static String get recordingSaveErrorMsg => AppLocalization.instance.tr(
    'recording_save_error_msg',
    fallback: 'Could not save recording. Please try again.',
  );
  static String get playbackErrorMsg => AppLocalization.instance.tr(
    'playback_error_msg',
    fallback: 'Unable to play this recording.',
  );
  static String get nextBackgroundTooltip => AppLocalization.instance.tr(
    'next_background_tooltip',
    fallback: 'Switch background sound',
  );

  // Settings Screen
  static String get settingsTitle =>
      AppLocalization.instance.tr('settings_title', fallback: 'Settings');
  static String get settingsTooltip =>
      AppLocalization.instance.tr('settings_tooltip', fallback: 'Settings');
  static String get tablaSensitivityTitle => AppLocalization.instance.tr(
    'tabla_sensitivity_title',
    fallback: 'Tabla Press Sensitivity',
  );
  static String get tablaSensitivitySubtitle => AppLocalization.instance.tr(
    'tabla_sensitivity_subtitle',
    fallback: 'Adjust touch response, punch, and hit volume for tabla drums.',
  );
  static String get sensitivitySoft =>
      AppLocalization.instance.tr('sensitivity_soft', fallback: 'Soft');
  static String get sensitivityNormal =>
      AppLocalization.instance.tr('sensitivity_normal', fallback: 'Normal');
  static String get sensitivityPunchy =>
      AppLocalization.instance.tr('sensitivity_punchy', fallback: 'Punchy');
  static String get sensitivityMax =>
      AppLocalization.instance.tr('sensitivity_max', fallback: 'Max');
  static String get instantTestTitle => AppLocalization.instance.tr(
    'instant_test_title',
    fallback: 'Instant Test',
  );
  static String get instantTestHint => AppLocalization.instance.tr(
    'instant_test_hint',
    fallback: 'Tap the tabla to test sensitivity',
  );
  static String get recordWithBgTitle => AppLocalization.instance.tr(
    'record_with_bg_title',
    fallback: 'Record with Background Music',
  );
  static String get recordWithBgOnSubtitle => AppLocalization.instance.tr(
    'record_with_bg_on_subtitle',
    fallback: 'Include playing background music in saved recordings.',
  );
  static String get recordWithBgOffSubtitle => AppLocalization.instance.tr(
    'record_with_bg_off_subtitle',
    fallback: 'Record tabla & pad hits only without background music.',
  );
  static String get appSoundTitle =>
      AppLocalization.instance.tr('app_sound_title', fallback: 'App Sound');
  static String get appSoundSubtitle => AppLocalization.instance.tr(
    'app_sound_subtitle',
    fallback: 'Control overall app volume for tabla, background music, and recordings.',
  );
  static String get decreaseVolumeTooltip => AppLocalization.instance.tr(
    'decrease_volume_tooltip',
    fallback: 'Decrease sound',
  );
  static String get increaseVolumeTooltip => AppLocalization.instance.tr(
    'increase_volume_tooltip',
    fallback: 'Increase sound',
  );
  static String get appLanguageTitle => AppLocalization.instance.tr(
    'app_language_title',
    fallback: 'App Language',
  );
  static String get appLanguageSubtitle => AppLocalization.instance.tr(
    'app_language_subtitle',
    fallback: 'Choose your preferred display language across the app.',
  );

  // Lessons & Guided Practice
  static const String startImageAsset = AppImages.start;
  static const String skipIconAsset = AppImages.btSkip;
  static const String restartLessonIconAsset = AppImages.btRestartLesson;
  static const String doneIconAsset = AppImages.btDone;
  static const String guiaIconAsset = AppImages.guiaIcon;
  static const String notePlayIconAsset = AppImages.notePlay;
  static const String lessonsAssetsPrefix = 'assets/lessons/';

  static String get lessonsTooltip =>
      AppLocalization.instance.tr('lessons_tooltip', fallback: 'Lessons');
  static String get lessonsTitle =>
      AppLocalization.instance.tr('lessons_title', fallback: 'Lessons');
  static String get lessonFilterAll =>
      AppLocalization.instance.tr('lesson_filter_all', fallback: 'All');
  static String get lessonFilterBeginner => AppLocalization.instance.tr(
    'lesson_filter_beginner',
    fallback: 'Beginner',
  );
  static String get lessonFilterEasy =>
      AppLocalization.instance.tr('lesson_filter_easy', fallback: 'Easy');
  static String get lessonFilterMedium =>
      AppLocalization.instance.tr('lesson_filter_medium', fallback: 'Medium');
  static String get lessonFilterHard =>
      AppLocalization.instance.tr('lesson_filter_hard', fallback: 'Hard');
  static String get lessonFindLabel =>
      AppLocalization.instance.tr('lesson_find_label', fallback: 'Find');
  static String get lessonSearchHint => AppLocalization.instance.tr(
    'lesson_search_hint',
    fallback: 'Search lessons...',
  );
  static String get noLessonsTitle => AppLocalization.instance.tr(
    'no_lessons_title',
    fallback: 'No lessons found',
  );
  static String get noLessonsSubtitle => AppLocalization.instance.tr(
    'no_lessons_subtitle',
    fallback: 'Try selecting another difficulty or clearing your search.',
  );

  static String get lessonDownloadingTitle => AppLocalization.instance.tr(
    'lesson_downloading_title',
    fallback: 'Downloading Lesson',
  );
  static String get lessonDownloadingSubtitle => AppLocalization.instance.tr(
    'lesson_downloading_subtitle',
    fallback: 'Preparing rhythm guide and drum notes...',
  );
  static const String lessonDownloadPercentSuffix = '%';
  static String get cancelLabel =>
      AppLocalization.instance.tr('cancel_label', fallback: 'Cancel');

  static String get lessonListenLabel =>
      AppLocalization.instance.tr('lesson_listen_label', fallback: 'LISTEN');
  static String get lessonStartLabel =>
      AppLocalization.instance.tr('lesson_start_label', fallback: 'START');
  static String get lessonPracticeLabel => AppLocalization.instance.tr(
    'lesson_practice_label',
    fallback: 'PRACTICE',
  );
  static String get lessonRestartLabel => AppLocalization.instance.tr(
    'lesson_restart_label',
    fallback: 'Restart',
  );
  static String get lessonSkipLabel =>
      AppLocalization.instance.tr('lesson_skip_label', fallback: 'Skip');
  static String get lessonSkipTooltip => AppLocalization.instance.tr(
    'lesson_skip_tooltip',
    fallback: 'Skip listen & start practice',
  );
  static String get lessonStepLabel =>
      AppLocalization.instance.tr('lesson_step_label', fallback: 'Step');
  static String get lessonBpmLabel =>
      AppLocalization.instance.tr('lesson_bpm_label', fallback: 'BPM');
  static String get lessonNotesLabel =>
      AppLocalization.instance.tr('lesson_notes_label', fallback: 'notes');

  static String get lessonCompleteTitle => AppLocalization.instance.tr(
    'lesson_complete_title',
    fallback: 'Lesson Complete!',
  );
  static String get lessonScoreLabel =>
      AppLocalization.instance.tr('lesson_score_label', fallback: 'Score');
  static String get lessonNotesHitLabel => AppLocalization.instance.tr(
    'lesson_notes_hit_label',
    fallback: 'Notes Hit',
  );
  static String get lessonBestStreakLabel => AppLocalization.instance.tr(
    'lesson_best_streak_label',
    fallback: 'Best Streak',
  );
  static String get lessonErrorsLabel =>
      AppLocalization.instance.tr('lesson_errors_label', fallback: 'Errors');
  static String get lessonAccuracyLabel => AppLocalization.instance.tr(
    'lesson_accuracy_label',
    fallback: 'Accuracy',
  );
  static String get lessonReplayLabel =>
      AppLocalization.instance.tr('lesson_replay_label', fallback: 'Replay');

  // Onboarding
  static String get onboardingSkipLabel => AppLocalization.instance.tr(
    'onboarding_skip_label',
    fallback: 'Skip',
  );
  static String get onboardingNextLabel => AppLocalization.instance.tr(
    'onboarding_next_label',
    fallback: 'Next',
  );
  static String get onboardingGetStartedLabel => AppLocalization.instance.tr(
    'onboarding_get_started_label',
    fallback: 'Get Started',
  );
  static String get onboardingBadge1 => AppLocalization.instance.tr(
    'onboarding_badge_1',
    fallback: 'AUTHENTIC STUDIO SOUND',
  );
  static String get onboardingTitle1 => AppLocalization.instance.tr(
    'onboarding_title_1',
    fallback: 'Play Real Bayan & Dayan',
  );
  static String get onboardingSubtitle1 => AppLocalization.instance.tr(
    'onboarding_subtitle_1',
    fallback:
        'Tap distinct drum zones—Syahi, Maidan, and Kinnar—plus 6 expressive percussion pads and 9 ambient drones.',
  );
  static String get onboardingFeature1A => AppLocalization.instance.tr(
    'onboarding_feature_1_a',
    fallback: 'Touch-sensitive velocity response',
  );
  static String get onboardingFeature1B => AppLocalization.instance.tr(
    'onboarding_feature_1_b',
    fallback: 'Tanpura, Rain & 7 looping background tracks',
  );
  static String get onboardingFeature1C => AppLocalization.instance.tr(
    'onboarding_feature_1_c',
    fallback: 'Record & replay your tabla sessions',
  );
  static String get onboardingShowcaseLabel1 => AppLocalization.instance.tr(
    'onboarding_showcase_label_1',
    fallback: '12 Interactive Sound Zones',
  );

  static String get onboardingBadge2 => AppLocalization.instance.tr(
    'onboarding_badge_2',
    fallback: 'GUIDED PRACTICE & TUNING',
  );
  static String get onboardingTitle2 => AppLocalization.instance.tr(
    'onboarding_title_2',
    fallback: 'Learn Taals Step-by-Step',
  );
  static String get onboardingSubtitle2 => AppLocalization.instance.tr(
    'onboarding_subtitle_2',
    fallback:
        'Follow Listen previews and highlighted drum cues, earn accuracy stars, and fine-tune touch sensitivity anytime.',
  );
  static String get onboardingFeature2A => AppLocalization.instance.tr(
    'onboarding_feature_2_a',
    fallback: 'Listen demo & step-by-step drum guides',
  );
  static String get onboardingFeature2B => AppLocalization.instance.tr(
    'onboarding_feature_2_b',
    fallback: 'Beginner, Easy, Medium & Hard lessons',
  );
  static String get onboardingFeature2C => AppLocalization.instance.tr(
    'onboarding_feature_2_c',
    fallback: 'Custom press sensitivity & app volume',
  );
  static String get onboardingShowcaseLabel2 => AppLocalization.instance.tr(
    'onboarding_showcase_label_2',
    fallback: 'Guided Drum Highlights',
  );

  // Language Selection
  static String get languageSelectionTitle => AppLocalization.instance.tr(
    'language_selection_title',
    fallback: 'App Language',
  );
  static String get languageSelectionSubtitle => AppLocalization.instance.tr(
    'language_selection_subtitle',
    fallback:
        'Select your preferred language for menus, lessons, and studio controls.',
  );
  static String get languageContinueLabel => AppLocalization.instance.tr(
    'language_continue_label',
    fallback: 'Continue',
  );
  static String get languageSaveLabel => AppLocalization.instance.tr(
    'language_save_label',
    fallback: 'Save Language',
  );
  static String get languageSelectedBadge => AppLocalization.instance.tr(
    'language_selected_badge',
    fallback: 'Selected',
  );
  static String get languageChangedMsg => AppLocalization.instance.tr(
    'language_changed_msg',
    fallback: 'App language updated',
  );
  static String get rewardedLessonIncompleteMsg => AppLocalization.instance.tr(
    'rewarded_lesson_incomplete_msg',
    fallback: 'Watch the full video ad to unlock this lesson',
  );
}
