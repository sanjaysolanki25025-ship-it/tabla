part of 'recording_bloc.dart';

enum RecordingStatus {
  initial,
  loading,
  ready,
  error,
}

class RecordingState {
  const RecordingState({
    this.status = RecordingStatus.initial,
    this.recordings = const [],
    this.playingRecordingId,
    this.masterVolume = 1.0,
    this.feedbackMessage,
    this.feedbackType = CommonSnackBarType.info,
    this.feedbackSequence = 0,
    this.errorMessage,
  });

  const RecordingState.initial() : this(status: RecordingStatus.initial);

  final RecordingStatus status;
  final List<TablaRecordingItem> recordings;
  final String? playingRecordingId;
  final double masterVolume;
  final String? feedbackMessage;
  final CommonSnackBarType feedbackType;
  final int feedbackSequence;
  final String? errorMessage;

  RecordingState copyWith({
    RecordingStatus? status,
    List<TablaRecordingItem>? recordings,
    String? playingRecordingId,
    bool clearPlayingRecording = false,
    double? masterVolume,
    String? feedbackMessage,
    CommonSnackBarType? feedbackType,
    int? feedbackSequence,
    String? errorMessage,
  }) {
    return RecordingState(
      status: status ?? this.status,
      recordings: recordings ?? this.recordings,
      playingRecordingId: clearPlayingRecording
          ? null
          : (playingRecordingId ?? this.playingRecordingId),
      masterVolume: masterVolume ?? this.masterVolume,
      feedbackMessage: feedbackMessage ?? this.feedbackMessage,
      feedbackType: feedbackType ?? this.feedbackType,
      feedbackSequence: feedbackSequence ?? this.feedbackSequence,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
