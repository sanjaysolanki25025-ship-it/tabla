import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/helpers/firebase_helper.dart';
import '../../../data/helpers/lessons_repository.dart';
import '../../../data/helpers/preferences_helper.dart';
import '../model/lesson_model.dart';

part 'lesson_list_event.dart';
part 'lesson_list_state.dart';

class LessonsBloc extends Bloc<LessonsEvent, LessonsState> {
  LessonsBloc({
    LessonRepository? lessonRepository,
    AppPreferences? preferences,
    TablaFirebaseService? firebaseService,
    this.downloadTickDuration = const Duration(milliseconds: 90),
  }) : _lessonRepository = lessonRepository ?? const AssetLessonRepository(),
       _preferences = preferences ?? AppPreferences(),
       _firebaseService = firebaseService ?? FirebaseTelemetryService.instance,
       super(const LessonsState.initial()) {
    on<LoadLessonsEvent>(_onLoadLessons);
    on<SelectLessonFilterEvent>(_onSelectFilter);
    on<ToggleLessonSearchEvent>(_onToggleSearch);
    on<UpdateLessonSearchQueryEvent>(_onUpdateSearchQuery);
    on<StartDownloadLessonEvent>(_onStartDownloadLesson);
    on<_DownloadTickEvent>(_onDownloadTick);
    on<CancelDownloadLessonEvent>(_onCancelDownload);
    on<ClearReadyLessonEvent>(_onClearReadyLesson);
    on<RefreshLessonsProgressEvent>(_onRefreshProgress);
  }

  final LessonRepository _lessonRepository;
  final AppPreferences _preferences;
  final TablaFirebaseService _firebaseService;
  final Duration downloadTickDuration;

  Timer? _downloadTimer;
  int _downloadStep = 0;
  static const int _totalDownloadSteps = 5;

  Future<void> _onLoadLessons(
    LoadLessonsEvent event,
    Emitter<LessonsState> emit,
  ) async {
    emit(state.copyWith(status: LessonsStatus.loading));
    try {
      await _preferences.init();
      final lessons = await _lessonRepository.loadLessons();
      final progressMap = _readProgressMap(lessons);

      if (!isClosed) {
        emit(
          state.copyWith(
            status: LessonsStatus.ready,
            allLessons: lessons,
            progressMap: progressMap,
          ),
        );
      }
    } catch (e, stack) {
      unawaited(
        _firebaseService.recordError(
          e,
          stack,
          reason: 'Load lessons failed',
        ),
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            status: LessonsStatus.error,
            errorMessage: e.toString(),
          ),
        );
      }
    }
  }

  void _onSelectFilter(
    SelectLessonFilterEvent event,
    Emitter<LessonsState> emit,
  ) {
    unawaited(
      _firebaseService.logEvent(
        'lesson_filter_selected',
        parameters: {'filter': event.filter.name},
      ),
    );
    emit(state.copyWith(selectedFilter: event.filter));
  }

  void _onToggleSearch(
    ToggleLessonSearchEvent event,
    Emitter<LessonsState> emit,
  ) {
    final nextOpen = !state.isSearchOpen;
    emit(
      state.copyWith(
        isSearchOpen: nextOpen,
        searchQuery: nextOpen ? state.searchQuery : '',
      ),
    );
  }

  void _onUpdateSearchQuery(
    UpdateLessonSearchQueryEvent event,
    Emitter<LessonsState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onStartDownloadLesson(
    StartDownloadLessonEvent event,
    Emitter<LessonsState> emit,
  ) {
    _downloadTimer?.cancel();
    _downloadStep = 0;

    emit(
      state.copyWith(
        downloadingLesson: event.lesson,
        downloadProgress: 0.15,
        clearReadyLesson: true,
      ),
    );

    _downloadTimer = Timer.periodic(downloadTickDuration, (timer) {
      if (isClosed || !state.isDownloading) {
        timer.cancel();
        return;
      }
      _downloadStep += 1;
      final progress = (_downloadStep / _totalDownloadSteps).clamp(0.15, 1.0);
      add(_DownloadTickEvent(progress));
      if (_downloadStep >= _totalDownloadSteps) {
        timer.cancel();
      }
    });
  }

  Future<void> _onDownloadTick(
    _DownloadTickEvent event,
    Emitter<LessonsState> emit,
  ) async {
    final lesson = state.downloadingLesson;
    if (lesson == null) return;

    if (event.progress < 1.0) {
      emit(state.copyWith(downloadProgress: event.progress));
      return;
    }

    await _markLessonDownloaded(lesson.id);
    unawaited(
      _firebaseService.logEvent(
        'lesson_download_completed',
        parameters: {
          'lesson_id': lesson.id,
          'lesson_name': lesson.name,
        },
      ),
    );
    final updatedProgress = Map<int, LessonProgress>.from(state.progressMap);
    final existing = updatedProgress[lesson.id] ?? const LessonProgress();
    updatedProgress[lesson.id] = existing.copyWith(isDownloaded: true);

    if (!isClosed) {
      emit(
        state.copyWith(
          downloadProgress: 1.0,
          clearDownloadingLesson: true,
          progressMap: updatedProgress,
          readyLesson: lesson,
          readyLessonSequence: state.readyLessonSequence + 1,
        ),
      );
    }
  }

  void _onCancelDownload(
    CancelDownloadLessonEvent event,
    Emitter<LessonsState> emit,
  ) {
    _downloadTimer?.cancel();
    _downloadTimer = null;
    emit(
      state.copyWith(
        clearDownloadingLesson: true,
        downloadProgress: 0.0,
      ),
    );
  }

  void _onClearReadyLesson(
    ClearReadyLessonEvent event,
    Emitter<LessonsState> emit,
  ) {
    emit(state.copyWith(clearReadyLesson: true));
  }

  Future<void> _onRefreshProgress(
    RefreshLessonsProgressEvent event,
    Emitter<LessonsState> emit,
  ) async {
    await _preferences.init();
    final progressMap = _readProgressMap(state.allLessons);
    if (!isClosed) {
      emit(state.copyWith(progressMap: progressMap));
    }
  }

  Map<int, LessonProgress> _readProgressMap(List<LessonItem> lessons) {
    final downloadedIds = _preferences
        .getStringList(AppPreferences.downloadedLessons)
        .toSet();
    final map = <int, LessonProgress>{};
    for (final lesson in lessons) {
      final isDownloaded = downloadedIds.contains(lesson.id.toString());
      final stars = _preferences.getInt(
        '${AppPreferences.lessonStarsPrefix}${lesson.id}',
      );
      final bestScore = _preferences.getInt(
        '${AppPreferences.lessonBestScorePrefix}${lesson.id}',
      );
      map[lesson.id] = LessonProgress(
        isDownloaded: isDownloaded,
        stars: stars,
        bestScore: bestScore,
      );
    }
    return map;
  }

  Future<void> _markLessonDownloaded(int lessonId) async {
    await _preferences.init();
    final list = List<String>.from(
      _preferences.getStringList(AppPreferences.downloadedLessons),
    );
    final key = lessonId.toString();
    if (!list.contains(key)) {
      list.add(key);
      await _preferences.setStringList(AppPreferences.downloadedLessons, list);
    }
  }

  @override
  Future<void> close() {
    _downloadTimer?.cancel();
    return super.close();
  }
}
