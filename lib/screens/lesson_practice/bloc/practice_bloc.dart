import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/helpers/audio_helper.dart';
import '../../../data/helpers/firebase_helper.dart';
import '../../../data/helpers/preferences_helper.dart';
import '../../home/model/tabla_instrument.dart';
import '../../lessons/model/lesson_model.dart';

part 'practice_event.dart';
part 'practice_state.dart';

class LessonPracticeBloc
    extends Bloc<LessonPracticeEvent, LessonPracticeState> {
  LessonPracticeBloc({
    required LessonItem lesson,
    TablaAudioService? audioService,
    AppPreferences? preferences,
    TablaFirebaseService? firebaseService,
    this.listenCueDuration = const Duration(milliseconds: 950),
    this.startCueDuration = const Duration(milliseconds: 900),
  }) : _audioService = audioService ?? AudioplayersTablaAudioService(),
       _preferences = preferences ?? AppPreferences(),
       _firebaseService = firebaseService ?? FirebaseTelemetryService.instance,
       super(LessonPracticeState.initial(lesson)) {
    on<StartLessonPracticeEvent>(_onStart);
    on<SkipListenPhaseEvent>(_onSkipListen);
    on<RestartLessonPracticeEvent>(_onRestart);
    on<PracticeTapZoneEvent>(_onPracticeTapZone);
    on<_FinishListenCueEvent>(_onFinishListenCue);
    on<_PlayListenStepEvent>(_onPlayListenStep);
    on<_FinishListenPlaybackEvent>(_onFinishListenPlayback);
    on<_EnterPracticeModeEvent>(_onEnterPracticeMode);
  }

  final TablaAudioService _audioService;
  final AppPreferences _preferences;
  final TablaFirebaseService _firebaseService;
  final Duration listenCueDuration;
  final Duration startCueDuration;

  final List<Timer> _scheduledTimers = [];

  Future<void> _onStart(
    StartLessonPracticeEvent event,
    Emitter<LessonPracticeState> emit,
  ) async {
    await Future.wait([
      _audioService.preload(),
      _preferences.init(),
    ]);

    final sensitivity = _preferences
        .getDouble(AppPreferences.tablaPressSensitivity, defaultValue: 0.75)
        .clamp(0.2, 1.0);
    final masterVolume = _preferences
        .getDouble(AppPreferences.masterVolume, defaultValue: 1.0)
        .clamp(0.0, 1.0);

    if (isClosed) return;

    emit(
      state.copyWith(
        pressSensitivity: sensitivity,
        masterVolume: masterVolume,
      ),
    );

    unawaited(
      _firebaseService.setCustomKey('active_lesson_id', state.lesson.id),
    );
    unawaited(
      _firebaseService.logEvent(
        'lesson_practice_started',
        parameters: {
          'lesson_id': state.lesson.id,
          'lesson_name': state.lesson.name,
        },
      ),
    );

    _beginListenCuePhase(emit);
  }

  void _onSkipListen(
    SkipListenPhaseEvent event,
    Emitter<LessonPracticeState> emit,
  ) {
    if (state.phase != LessonPracticePhase.listenCue &&
        state.phase != LessonPracticePhase.listening) {
      return;
    }
    unawaited(
      _firebaseService.logEvent(
        'lesson_practice_skipped_listen',
        parameters: {'lesson_id': state.lesson.id},
      ),
    );
    _cancelScheduledTimers();
    _beginStartCuePhase(emit);
  }

  void _onRestart(
    RestartLessonPracticeEvent event,
    Emitter<LessonPracticeState> emit,
  ) {
    unawaited(
      _firebaseService.logEvent(
        'lesson_practice_restarted',
        parameters: {'lesson_id': state.lesson.id},
      ),
    );
    _cancelScheduledTimers();
    _beginListenCuePhase(emit);
  }

  void _beginListenCuePhase(Emitter<LessonPracticeState> emit) {
    _cancelScheduledTimers();
    emit(
      state.copyWith(
        phase: LessonPracticePhase.listenCue,
        listenStepIndex: -1,
        practiceStepIndex: 0,
        highlightedZones: const {},
        correctHits: 0,
        wrongHits: 0,
        currentStreak: 0,
        bestStreak: 0,
        earnedStars: 0,
      ),
    );

    _scheduledTimers.add(
      Timer(listenCueDuration, () {
        if (!isClosed) {
          add(_FinishListenCueEvent());
        }
      }),
    );
  }

  void _onFinishListenCue(
    _FinishListenCueEvent event,
    Emitter<LessonPracticeState> emit,
  ) {
    if (state.phase != LessonPracticePhase.listenCue) return;
    _beginListeningPlayback(emit);
  }

  void _beginListeningPlayback(Emitter<LessonPracticeState> emit) {
    final notes = state.lesson.notes;
    if (notes.isEmpty) {
      _beginStartCuePhase(emit);
      return;
    }

    emit(
      state.copyWith(
        phase: LessonPracticePhase.listening,
        listenStepIndex: 0,
        highlightedZones: const {},
      ),
    );

    final baseTimeMs = notes.first.timeMs;
    const initialLeadDelayMs = 80;
    for (int i = 0; i < notes.length; i++) {
      final delayMs =
          initialLeadDelayMs + (notes[i].timeMs - baseTimeMs).clamp(0, 600000);
      _scheduledTimers.add(
        Timer(Duration(milliseconds: delayMs), () {
          if (!isClosed) {
            add(_PlayListenStepEvent(i));
          }
        }),
      );
    }

    final totalSpanMs = initialLeadDelayMs + (notes.last.timeMs - baseTimeMs);
    _scheduledTimers.add(
      Timer(Duration(milliseconds: totalSpanMs + 750), () {
        if (!isClosed) {
          add(_FinishListenPlaybackEvent());
        }
      }),
    );
  }

  void _onPlayListenStep(
    _PlayListenStepEvent event,
    Emitter<LessonPracticeState> emit,
  ) {
    if (state.phase != LessonPracticePhase.listening) return;
    final notes = state.lesson.notes;
    if (event.index < 0 || event.index >= notes.length) return;

    final note = notes[event.index];
    final zone = note.zone;
    final simultaneousZones = <TablaSoundZone>{
      for (final n in notes)
        if (n.timeMs == note.timeMs) n.zone,
    };

    final volume = (state.pressSensitivity * state.masterVolume).clamp(
      0.0,
      1.0,
    );
    unawaited(_audioService.play(zone.soundAsset, volume: volume));

    final updatedState = _incrementHitCount(state, zone);
    emit(
      updatedState.copyWith(
        listenStepIndex: event.index,
        highlightedZones: simultaneousZones,
      ),
    );
  }

  void _onFinishListenPlayback(
    _FinishListenPlaybackEvent event,
    Emitter<LessonPracticeState> emit,
  ) {
    if (state.phase != LessonPracticePhase.listening) return;
    _beginStartCuePhase(emit);
  }

  void _beginStartCuePhase(Emitter<LessonPracticeState> emit) {
    _cancelScheduledTimers();
    emit(
      state.copyWith(
        phase: LessonPracticePhase.startCue,
        highlightedZones: const {},
      ),
    );

    _scheduledTimers.add(
      Timer(startCueDuration, () {
        if (!isClosed) {
          add(_EnterPracticeModeEvent());
        }
      }),
    );
  }

  void _onEnterPracticeMode(
    _EnterPracticeModeEvent event,
    Emitter<LessonPracticeState> emit,
  ) {
    final notes = state.lesson.notes;
    if (notes.isEmpty) {
      emit(
        state.copyWith(
          phase: LessonPracticePhase.completed,
          highlightedZones: const {},
          earnedStars: 5,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        phase: LessonPracticePhase.practicing,
        practiceStepIndex: 0,
        highlightedZones: {notes.first.zone},
      ),
    );
  }

  Future<void> _onPracticeTapZone(
    PracticeTapZoneEvent event,
    Emitter<LessonPracticeState> emit,
  ) async {
    final tappedZone = event.zone;
    final volume = (state.pressSensitivity * state.masterVolume).clamp(
      0.0,
      1.0,
    );
    unawaited(_audioService.play(tappedZone.soundAsset, volume: volume));

    final hitUpdated = _incrementHitCount(state, tappedZone);

    if (state.phase != LessonPracticePhase.practicing) {
      emit(hitUpdated);
      return;
    }

    final notes = state.lesson.notes;
    if (state.practiceStepIndex >= notes.length) {
      emit(hitUpdated);
      return;
    }

    final expectedNote = notes[state.practiceStepIndex];
    if (tappedZone == expectedNote.zone) {
      final nextIndex = state.practiceStepIndex + 1;
      final newCorrect = state.correctHits + 1;
      final newStreak = state.currentStreak + 1;
      final newBestStreak =
          newStreak > state.bestStreak ? newStreak : state.bestStreak;

      if (nextIndex >= notes.length) {
        final totalAttempts = newCorrect + state.wrongHits;
        final accuracy = totalAttempts == 0 ? 1.0 : newCorrect / totalAttempts;
        final stars = _computeStars(accuracy);
        final finalScore = (newCorrect * 100) + (newBestStreak * 25);

        await _persistLessonResult(
          lessonId: state.lesson.id,
          stars: stars,
          score: finalScore,
        );

        unawaited(
          _firebaseService.logEvent(
            'lesson_practice_completed',
            parameters: {
              'lesson_id': state.lesson.id,
              'stars': stars,
              'correct_hits': newCorrect,
              'wrong_hits': state.wrongHits,
              'best_streak': newBestStreak,
            },
          ),
        );

        if (!isClosed) {
          emit(
            hitUpdated.copyWith(
              phase: LessonPracticePhase.completed,
              practiceStepIndex: notes.length,
              highlightedZones: const {},
              correctHits: newCorrect,
              currentStreak: newStreak,
              bestStreak: newBestStreak,
              earnedStars: stars,
            ),
          );
        }
        return;
      }

      emit(
        hitUpdated.copyWith(
          practiceStepIndex: nextIndex,
          highlightedZones: {notes[nextIndex].zone},
          correctHits: newCorrect,
          currentStreak: newStreak,
          bestStreak: newBestStreak,
        ),
      );
    } else {
      emit(
        hitUpdated.copyWith(
          wrongHits: state.wrongHits + 1,
          currentStreak: 0,
        ),
      );
    }
  }

  LessonPracticeState _incrementHitCount(
    LessonPracticeState base,
    TablaSoundZone zone,
  ) {
    switch (zone.drumSide) {
      case TablaDrumSide.left:
        return base.copyWith(leftDrumHitCount: base.leftDrumHitCount + 1);
      case TablaDrumSide.right:
        return base.copyWith(rightDrumHitCount: base.rightDrumHitCount + 1);
      case null:
        final slot = zone.padSlot;
        if (slot == null) return base;
        final updatedPads = Map<TablaPadSlot, int>.from(base.padHitCounts);
        updatedPads[slot] = (updatedPads[slot] ?? 0) + 1;
        return base.copyWith(padHitCounts: updatedPads);
    }
  }

  int _computeStars(double accuracy) {
    if (accuracy >= 0.95) return 5;
    if (accuracy >= 0.85) return 4;
    if (accuracy >= 0.70) return 3;
    if (accuracy >= 0.50) return 2;
    return 1;
  }

  Future<void> _persistLessonResult({
    required int lessonId,
    required int stars,
    required int score,
  }) async {
    await _preferences.init();
    final starsKey = '${AppPreferences.lessonStarsPrefix}$lessonId';
    final scoreKey = '${AppPreferences.lessonBestScorePrefix}$lessonId';

    final prevStars = _preferences.getInt(starsKey);
    if (stars > prevStars) {
      await _preferences.setInt(starsKey, stars);
    }
    final prevScore = _preferences.getInt(scoreKey);
    if (score > prevScore) {
      await _preferences.setInt(scoreKey, score);
    }
  }

  void _cancelScheduledTimers() {
    for (final timer in _scheduledTimers) {
      timer.cancel();
    }
    _scheduledTimers.clear();
  }

  @override
  Future<void> close() async {
    _cancelScheduledTimers();
    await _audioService.dispose();
    return super.close();
  }
}
