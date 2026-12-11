import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../common/constants/app_strings.dart';
import '../../../common/widgets/common_snackbar.dart';
import '../../../data/helpers/audio_helper.dart';
import '../../../data/helpers/firebase_helper.dart';
import '../../../data/helpers/preferences_helper.dart';
import '../../../data/helpers/recording_helper.dart';
import '../../home/model/tabla_recording.dart';

part 'recording_event.dart';
part 'recording_state.dart';

class RecordingBloc extends Bloc<RecordingEvent, RecordingState> {
  RecordingBloc({
    TablaAudioService? audioService,
    TablaRecordingService? recordingService,
    AppPreferences? preferences,
    TablaFirebaseService? firebaseService,
  }) : _audioService = audioService ?? AudioplayersTablaAudioService(),
       _recordingService = recordingService ?? AndroidTablaRecordingService(),
       _preferences = preferences ?? AppPreferences(),
       _firebaseService = firebaseService ?? FirebaseTelemetryService.instance,
       super(const RecordingState.initial()) {
    on<LoadRecordingsEvent>(_onLoadRecordings);
    on<TogglePlayRecordingEvent>(_onTogglePlayRecording);
    on<_RecordingPlaybackCompletedEvent>(_onRecordingPlaybackCompleted);
    on<DeleteRecordingEvent>(_onDeleteRecording);
  }

  final TablaAudioService _audioService;
  final TablaRecordingService _recordingService;
  final AppPreferences _preferences;
  final TablaFirebaseService _firebaseService;

  Future<void> _onLoadRecordings(
    LoadRecordingsEvent event,
    Emitter<RecordingState> emit,
  ) async {
    emit(state.copyWith(status: RecordingStatus.loading));
    try {
      await _preferences.init();
      final recordings = await _recordingService.loadRecordings();
      final masterVolume = _preferences
          .getDouble(AppPreferences.masterVolume, defaultValue: 1.0)
          .clamp(0.0, 1.0);
      if (!isClosed) {
        emit(
          state.copyWith(
            status: RecordingStatus.ready,
            recordings: recordings,
            masterVolume: masterVolume,
          ),
        );
      }
    } catch (e, stack) {
      unawaited(
        _firebaseService.recordError(
          e,
          stack,
          reason: 'Load recordings failed',
        ),
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            status: RecordingStatus.ready,
            errorMessage: e.toString(),
          ),
        );
      }
    }
  }

  Future<void> _onTogglePlayRecording(
    TogglePlayRecordingEvent event,
    Emitter<RecordingState> emit,
  ) async {
    final target = event.recording;
    if (state.playingRecordingId == target.id) {
      await _audioService.stopFile();
      emit(state.copyWith(clearPlayingRecording: true));
      return;
    }

    try {
      emit(state.copyWith(playingRecordingId: target.id));
      unawaited(
        _firebaseService.logEvent(
          'recording_played',
          parameters: {'duration_ms': target.durationMs},
        ),
      );
      await _audioService.playFile(
        target.filePath,
        volume: state.masterVolume,
        onComplete: () {
          if (!isClosed) {
            add(_RecordingPlaybackCompletedEvent());
          }
        },
      );
    } catch (e, stack) {
      unawaited(
        _firebaseService.recordError(
          e,
          stack,
          reason: 'Play recording failed (${target.id})',
        ),
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            clearPlayingRecording: true,
            feedbackMessage: AppStrings.playbackErrorMsg,
            feedbackType: CommonSnackBarType.error,
            feedbackSequence: state.feedbackSequence + 1,
          ),
        );
      }
    }
  }

  void _onRecordingPlaybackCompleted(
    _RecordingPlaybackCompletedEvent event,
    Emitter<RecordingState> emit,
  ) {
    emit(state.copyWith(clearPlayingRecording: true));
  }

  Future<void> _onDeleteRecording(
    DeleteRecordingEvent event,
    Emitter<RecordingState> emit,
  ) async {
    if (state.playingRecordingId == event.recordingId) {
      await _audioService.stopFile();
    }

    await _recordingService.deleteRecording(event.recordingId);
    unawaited(_firebaseService.logEvent('recording_deleted'));
    final updated = state.recordings
        .where((item) => item.id != event.recordingId)
        .toList();

    if (!isClosed) {
      emit(
        state.copyWith(
          recordings: updated,
          clearPlayingRecording: state.playingRecordingId == event.recordingId,
          feedbackMessage: AppStrings.recordingDeletedMsg,
          feedbackType: CommonSnackBarType.info,
          feedbackSequence: state.feedbackSequence + 1,
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _audioService.stopFile();
    await _audioService.dispose();
    return super.close();
  }
}
