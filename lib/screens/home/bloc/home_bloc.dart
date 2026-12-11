import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../common/constants/app_strings.dart';
import '../../../common/widgets/common_snackbar.dart';
import '../../../data/helpers/audio_helper.dart';
import '../../../data/helpers/firebase_helper.dart';
import '../../../data/helpers/preferences_helper.dart';
import '../../../data/helpers/recording_helper.dart';
import '../model/tabla_instrument.dart';
import '../model/tabla_recording.dart';

part 'home_event.dart';
part 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc({
    TablaAudioService? audioService,
    TablaRecordingService? recordingService,
    AppPreferences? preferences,
    TablaFirebaseService? firebaseService,
  }) : _audioService = audioService ?? AudioplayersTablaAudioService(),
       _recordingService = recordingService ?? AndroidTablaRecordingService(),
       _preferences = preferences ?? AppPreferences(),
       _firebaseService = firebaseService ?? FirebaseTelemetryService.instance,
       super(const HomeState.initial()) {
    on<InitializeHomeEvent>(_onInitializeHome);
    on<TriggerSoundZoneEvent>(_onTriggerSoundZone);
    on<CycleNextBackgroundSoundEvent>(_onCycleNextBackgroundSound);
    on<SelectBackgroundSoundEvent>(_onSelectBackgroundSound);
    on<UpdateBackgroundVolumeEvent>(_onUpdateBackgroundVolume);
    on<ToggleRecordingEvent>(_onToggleRecording);
    on<_RecordingTickEvent>(_onRecordingTick);
    on<RefreshRecordingsIndicatorEvent>(_onRefreshRecordingsIndicator);
    on<RefreshSettingsEvent>(_onRefreshSettings);
  }

  final TablaAudioService _audioService;
  final TablaRecordingService _recordingService;
  final AppPreferences _preferences;
  final TablaFirebaseService _firebaseService;

  final Stopwatch _recordingStopwatch = Stopwatch();
  Timer? _recordingTimer;
  final List<RecordedHitEvent> _recordedHits = [];
  final List<RecordedBgSegment> _recordedBgSegments = [];
  final Set<String> _usedBackgroundLabels = {};
  BackgroundSoundTrack? _recordingBgTrack;
  int _recordingBgSegmentStartMs = 0;

  Future<void> _onInitializeHome(
    InitializeHomeEvent event,
    Emitter<HomeState> emit,
  ) async {
    emit(state.copyWith(status: HomeStatus.loading));
    try {
      final results = await Future.wait([
        _audioService.preload(),
        _recordingService.loadRecordings(),
        _preferences.init(),
      ]);
      final recordings = results[1] as List<TablaRecordingItem>;
      final sensitivity = _preferences
          .getDouble(AppPreferences.tablaPressSensitivity, defaultValue: 0.75)
          .clamp(0.2, 1.0);
      final recordWithBg = _preferences.getBool(
        AppPreferences.recordWithBackgroundMusic,
        defaultValue: true,
      );
      final masterVolume = _preferences
          .getDouble(AppPreferences.masterVolume, defaultValue: 1.0)
          .clamp(0.0, 1.0);
      if (!isClosed) {
        emit(
          state.copyWith(
            status: HomeStatus.ready,
            hasRecordings: recordings.isNotEmpty,
            pressSensitivity: sensitivity,
            recordWithBackgroundMusic: recordWithBg,
            masterVolume: masterVolume,
          ),
        );
      }
    } catch (e, stack) {
      unawaited(
        _firebaseService.recordError(
          e,
          stack,
          reason: 'Home initialization failed',
        ),
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            status: HomeStatus.ready,
            errorMessage: e.toString(),
          ),
        );
      }
    }
  }

  void _onTriggerSoundZone(
    TriggerSoundZoneEvent event,
    Emitter<HomeState> emit,
  ) {
    final zone = event.zone;
    final sensitivity = state.pressSensitivity;
    final playbackVolume = (sensitivity * state.masterVolume).clamp(0.0, 1.0);
    unawaited(_audioService.play(zone.soundAsset, volume: playbackVolume));

    if (state.isRecording) {
      _recordedHits.add(
        RecordedHitEvent(
          soundAsset: zone.soundAsset,
          offsetMs: _recordingStopwatch.elapsedMilliseconds,
          volume: sensitivity,
        ),
      );
    }

    final nextSequence = state.lastHitSequence + 1;

    switch (zone.drumSide) {
      case TablaDrumSide.left:
        emit(
          state.copyWith(
            leftDrumHitCount: state.leftDrumHitCount + 1,
            lastPlayedZone: zone,
            lastHitSequence: nextSequence,
          ),
        );
      case TablaDrumSide.right:
        emit(
          state.copyWith(
            rightDrumHitCount: state.rightDrumHitCount + 1,
            lastPlayedZone: zone,
            lastHitSequence: nextSequence,
          ),
        );
      case null:
        final padSlot = zone.padSlot;
        if (padSlot == null) return;
        final updatedPads = Map<TablaPadSlot, int>.from(state.padHitCounts);
        updatedPads[padSlot] = (updatedPads[padSlot] ?? 0) + 1;
        emit(
          state.copyWith(
            padHitCounts: updatedPads,
            lastPlayedZone: zone,
            lastHitSequence: nextSequence,
          ),
        );
    }
  }

  Future<void> _onCycleNextBackgroundSound(
    CycleNextBackgroundSoundEvent event,
    Emitter<HomeState> emit,
  ) async {
    final current = state.activeBackground;
    const tracks = BackgroundSoundTrack.values;

    final BackgroundSoundTrack? nextTrack;
    if (current == null) {
      nextTrack = tracks.first;
    } else {
      final nextIndex = tracks.indexOf(current) + 1;
      nextTrack = nextIndex < tracks.length ? tracks[nextIndex] : null;
    }

    await _applyBackgroundTrack(nextTrack, emit);
  }

  Future<void> _onSelectBackgroundSound(
    SelectBackgroundSoundEvent event,
    Emitter<HomeState> emit,
  ) async {
    await _applyBackgroundTrack(event.track, emit);
  }

  Future<void> _applyBackgroundTrack(
    BackgroundSoundTrack? track,
    Emitter<HomeState> emit,
  ) async {
    if (track == state.activeBackground) return;

    if (state.isRecording && state.recordWithBackgroundMusic) {
      _closeCurrentBgSegment(_recordingStopwatch.elapsedMilliseconds);
      if (track != null) {
        _openBgSegment(track, _recordingStopwatch.elapsedMilliseconds);
      }
    }

    if (track == null) {
      await _audioService.stopBackground();
      unawaited(
        _firebaseService.logEvent(
          'background_sound_changed',
          parameters: {'sound': 'off'},
        ),
      );
      emit(state.copyWith(clearActiveBackground: true));
    } else {
      await _audioService.startBackground(
        track.soundAsset,
        volume: (state.backgroundVolume * state.masterVolume).clamp(0.0, 1.0),
      );
      unawaited(
        _firebaseService.logEvent(
          'background_sound_changed',
          parameters: {'sound': track.name},
        ),
      );
      emit(state.copyWith(activeBackground: track));
    }
  }

  Future<void> _onUpdateBackgroundVolume(
    UpdateBackgroundVolumeEvent event,
    Emitter<HomeState> emit,
  ) async {
    final clamped = event.volume.clamp(0.1, 1.0);
    if (state.isRecording &&
        state.recordWithBackgroundMusic &&
        _recordingBgTrack != null) {
      final nowMs = _recordingStopwatch.elapsedMilliseconds;
      _closeCurrentBgSegment(nowMs);
      _openBgSegment(_recordingBgTrack!, nowMs);
    }
    await _audioService.setBackgroundVolume(
      (clamped * state.masterVolume).clamp(0.0, 1.0),
    );
    emit(state.copyWith(backgroundVolume: clamped));
  }

  Future<void> _onToggleRecording(
    ToggleRecordingEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.isSavingRecording) return;

    if (!state.isRecording) {
      _recordedHits.clear();
      _recordedBgSegments.clear();
      _usedBackgroundLabels.clear();
      _recordingBgTrack = null;

      _recordingStopwatch
        ..reset()
        ..start();

      if (state.recordWithBackgroundMusic && state.activeBackground != null) {
        _openBgSegment(state.activeBackground!, 0);
      }

      _recordingTimer?.cancel();
      _recordingTimer = Timer.periodic(
        const Duration(milliseconds: 250),
        (_) {
          if (!isClosed && state.isRecording) {
            add(_RecordingTickEvent(_recordingStopwatch.elapsedMilliseconds));
          }
        },
      );

      unawaited(
        _firebaseService.logEvent(
          'tabla_recording_started',
          parameters: {
            'record_with_bg': state.recordWithBackgroundMusic ? 1 : 0,
          },
        ),
      );
      emit(
        state.copyWith(
          isRecording: true,
          recordingElapsedMs: 0,
          feedbackMessage: state.recordWithBackgroundMusic
              ? AppStrings.recordingStartedMsg
              : AppStrings.recordingTablaOnlyStartedMsg,
          feedbackType: CommonSnackBarType.info,
          feedbackShowRecordingsAction: false,
          feedbackSequence: state.feedbackSequence + 1,
        ),
      );
      return;
    }

    // Stopping recording
    _recordingTimer?.cancel();
    _recordingTimer = null;
    _recordingStopwatch.stop();
    final elapsedMs = _recordingStopwatch.elapsedMilliseconds;
    _closeCurrentBgSegment(elapsedMs);

    final hitsSnapshot = List<RecordedHitEvent>.from(_recordedHits);
    final bgSnapshot = List<RecordedBgSegment>.from(_recordedBgSegments);
    final bgLabel = _usedBackgroundLabels.isEmpty
        ? null
        : _usedBackgroundLabels.join(', ');

    if (hitsSnapshot.isEmpty && bgSnapshot.isEmpty) {
      emit(
        state.copyWith(
          isRecording: false,
          recordingElapsedMs: 0,
          feedbackMessage: AppStrings.recordingEmptyMsg,
          feedbackType: CommonSnackBarType.info,
          feedbackShowRecordingsAction: false,
          feedbackSequence: state.feedbackSequence + 1,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isRecording: false,
        isSavingRecording: true,
        recordingElapsedMs: 0,
      ),
    );

    try {
      await _recordingService.saveMixedRecording(
        durationMs: elapsedMs > 0 ? elapsedMs : 300,
        hits: hitsSnapshot,
        bgSegments: bgSnapshot,
        backgroundTrackLabel: bgLabel,
      );

      unawaited(
        _firebaseService.logEvent(
          'tabla_recording_saved',
          parameters: {
            'duration_ms': elapsedMs > 0 ? elapsedMs : 300,
            'hit_count': hitsSnapshot.length,
            'has_background': bgSnapshot.isNotEmpty ? 1 : 0,
          },
        ),
      );

      if (!isClosed) {
        emit(
          state.copyWith(
            isSavingRecording: false,
            hasRecordings: true,
            feedbackMessage: AppStrings.recordingSavedMsg,
            feedbackType: CommonSnackBarType.success,
            feedbackShowRecordingsAction: true,
            feedbackSequence: state.feedbackSequence + 1,
          ),
        );
      }
    } catch (e, stack) {
      unawaited(
        _firebaseService.recordError(
          e,
          stack,
          reason: 'Failed to save mixed recording',
        ),
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isSavingRecording: false,
            feedbackMessage: AppStrings.recordingSaveErrorMsg,
            feedbackType: CommonSnackBarType.error,
            feedbackShowRecordingsAction: false,
            feedbackSequence: state.feedbackSequence + 1,
          ),
        );
      }
    }
  }

  void _onRecordingTick(
    _RecordingTickEvent event,
    Emitter<HomeState> emit,
  ) {
    if (state.isRecording) {
      emit(state.copyWith(recordingElapsedMs: event.elapsedMs));
    }
  }

  Future<void> _onRefreshRecordingsIndicator(
    RefreshRecordingsIndicatorEvent event,
    Emitter<HomeState> emit,
  ) async {
    try {
      final recordings = await _recordingService.loadRecordings();
      if (!isClosed) {
        emit(state.copyWith(hasRecordings: recordings.isNotEmpty));
      }
    } catch (_) {
      // Ignore refresh errors on indicator check.
    }
  }

  Future<void> _onRefreshSettings(
    RefreshSettingsEvent event,
    Emitter<HomeState> emit,
  ) async {
    await _preferences.init();
    final sensitivity = _preferences
        .getDouble(AppPreferences.tablaPressSensitivity, defaultValue: 0.75)
        .clamp(0.2, 1.0);
    final recordWithBg = _preferences.getBool(
      AppPreferences.recordWithBackgroundMusic,
      defaultValue: true,
    );
    final masterVolume = _preferences
        .getDouble(AppPreferences.masterVolume, defaultValue: 1.0)
        .clamp(0.0, 1.0);
    if (state.activeBackground != null) {
      await _audioService.setBackgroundVolume(
        (state.backgroundVolume * masterVolume).clamp(0.0, 1.0),
      );
    }
    if (!isClosed) {
      emit(
        state.copyWith(
          pressSensitivity: sensitivity,
          recordWithBackgroundMusic: recordWithBg,
          masterVolume: masterVolume,
        ),
      );
    }
  }

  void _openBgSegment(BackgroundSoundTrack track, int startMs) {
    _recordingBgTrack = track;
    _recordingBgSegmentStartMs = startMs;
    _usedBackgroundLabels.add(track.label);
  }

  void _closeCurrentBgSegment(int endMs) {
    final track = _recordingBgTrack;
    if (track == null) return;
    if (endMs > _recordingBgSegmentStartMs) {
      _recordedBgSegments.add(
        RecordedBgSegment(
          soundAsset: track.soundAsset,
          startMs: _recordingBgSegmentStartMs,
          endMs: endMs,
          volume: state.backgroundVolume,
        ),
      );
    }
    _recordingBgTrack = null;
  }

  @override
  Future<void> close() async {
    _recordingTimer?.cancel();
    _recordingStopwatch.stop();
    await _audioService.dispose();
    return super.close();
  }
}
