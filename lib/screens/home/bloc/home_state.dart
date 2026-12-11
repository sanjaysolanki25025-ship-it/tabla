part of 'home_bloc.dart';

enum HomeStatus {
  initial,
  loading,
  ready,
  error,
}

class HomeState {
  const HomeState({
    this.status = HomeStatus.initial,
    this.leftDrumHitCount = 0,
    this.rightDrumHitCount = 0,
    this.padHitCounts = const {},
    this.lastPlayedZone,
    this.lastHitSequence = 0,
    this.activeBackground,
    this.backgroundVolume = 0.55,
    this.isRecording = false,
    this.isSavingRecording = false,
    this.recordingElapsedMs = 0,
    this.hasRecordings = false,
    this.pressSensitivity = 0.75,
    this.recordWithBackgroundMusic = true,
    this.masterVolume = 1.0,
    this.feedbackMessage,
    this.feedbackType = CommonSnackBarType.info,
    this.feedbackShowRecordingsAction = false,
    this.feedbackSequence = 0,
    this.errorMessage,
  });

  const HomeState.initial() : this(status: HomeStatus.initial);

  final HomeStatus status;
  final int leftDrumHitCount;
  final int rightDrumHitCount;
  final Map<TablaPadSlot, int> padHitCounts;
  final TablaSoundZone? lastPlayedZone;
  final int lastHitSequence;

  final BackgroundSoundTrack? activeBackground;
  final double backgroundVolume;

  final bool isRecording;
  final bool isSavingRecording;
  final int recordingElapsedMs;
  final bool hasRecordings;
  final double pressSensitivity;
  final bool recordWithBackgroundMusic;
  final double masterVolume;

  final String? feedbackMessage;
  final CommonSnackBarType feedbackType;
  final bool feedbackShowRecordingsAction;
  final int feedbackSequence;
  final String? errorMessage;

  int padHitCount(TablaPadSlot slot) => padHitCounts[slot] ?? 0;

  String get formattedRecordingTime {
    final totalSeconds = recordingElapsedMs ~/ 1000;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  HomeState copyWith({
    HomeStatus? status,
    int? leftDrumHitCount,
    int? rightDrumHitCount,
    Map<TablaPadSlot, int>? padHitCounts,
    TablaSoundZone? lastPlayedZone,
    int? lastHitSequence,
    BackgroundSoundTrack? activeBackground,
    bool clearActiveBackground = false,
    double? backgroundVolume,
    bool? isRecording,
    bool? isSavingRecording,
    int? recordingElapsedMs,
    bool? hasRecordings,
    double? pressSensitivity,
    bool? recordWithBackgroundMusic,
    double? masterVolume,
    String? feedbackMessage,
    CommonSnackBarType? feedbackType,
    bool? feedbackShowRecordingsAction,
    int? feedbackSequence,
    String? errorMessage,
  }) {
    return HomeState(
      status: status ?? this.status,
      leftDrumHitCount: leftDrumHitCount ?? this.leftDrumHitCount,
      rightDrumHitCount: rightDrumHitCount ?? this.rightDrumHitCount,
      padHitCounts: padHitCounts ?? this.padHitCounts,
      lastPlayedZone: lastPlayedZone ?? this.lastPlayedZone,
      lastHitSequence: lastHitSequence ?? this.lastHitSequence,
      activeBackground: clearActiveBackground
          ? null
          : (activeBackground ?? this.activeBackground),
      backgroundVolume: backgroundVolume ?? this.backgroundVolume,
      isRecording: isRecording ?? this.isRecording,
      isSavingRecording: isSavingRecording ?? this.isSavingRecording,
      recordingElapsedMs: recordingElapsedMs ?? this.recordingElapsedMs,
      hasRecordings: hasRecordings ?? this.hasRecordings,
      pressSensitivity: pressSensitivity ?? this.pressSensitivity,
      recordWithBackgroundMusic:
          recordWithBackgroundMusic ?? this.recordWithBackgroundMusic,
      masterVolume: masterVolume ?? this.masterVolume,
      feedbackMessage: feedbackMessage ?? this.feedbackMessage,
      feedbackType: feedbackType ?? this.feedbackType,
      feedbackShowRecordingsAction:
          feedbackShowRecordingsAction ?? this.feedbackShowRecordingsAction,
      feedbackSequence: feedbackSequence ?? this.feedbackSequence,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
