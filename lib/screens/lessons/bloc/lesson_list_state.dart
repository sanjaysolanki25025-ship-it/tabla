part of 'lesson_list_bloc.dart';

enum LessonsStatus {
  loading,
  ready,
  error,
}

class LessonsState {
  const LessonsState({
    required this.status,
    required this.allLessons,
    required this.selectedFilter,
    required this.isSearchOpen,
    required this.searchQuery,
    required this.progressMap,
    this.downloadingLesson,
    required this.downloadProgress,
    this.readyLesson,
    required this.readyLessonSequence,
    this.errorMessage,
  });

  const LessonsState.initial()
      : status = LessonsStatus.loading,
        allLessons = const [],
        selectedFilter = LessonDifficultyFilter.all,
        isSearchOpen = false,
        searchQuery = '',
        progressMap = const {},
        downloadingLesson = null,
        downloadProgress = 0.0,
        readyLesson = null,
        readyLessonSequence = 0,
        errorMessage = null;

  final LessonsStatus status;
  final List<LessonItem> allLessons;
  final LessonDifficultyFilter selectedFilter;
  final bool isSearchOpen;
  final String searchQuery;
  final Map<int, LessonProgress> progressMap;
  final LessonItem? downloadingLesson;
  final double downloadProgress;
  final LessonItem? readyLesson;
  final int readyLessonSequence;
  final String? errorMessage;

  bool get isDownloading => downloadingLesson != null;

  int get downloadPercent => (downloadProgress * 100).round().clamp(0, 100);

  List<LessonItem> get filteredLessons {
    final normalizedQuery = searchQuery.trim().toLowerCase();
    return allLessons.where((lesson) {
      if (selectedFilter != LessonDifficultyFilter.all &&
          lesson.category != selectedFilter) {
        return false;
      }
      if (normalizedQuery.isNotEmpty &&
          !lesson.name.toLowerCase().contains(normalizedQuery)) {
        return false;
      }
      return true;
    }).toList();
  }

  LessonProgress progressFor(int lessonId) =>
      progressMap[lessonId] ?? const LessonProgress();

  LessonsState copyWith({
    LessonsStatus? status,
    List<LessonItem>? allLessons,
    LessonDifficultyFilter? selectedFilter,
    bool? isSearchOpen,
    String? searchQuery,
    Map<int, LessonProgress>? progressMap,
    LessonItem? downloadingLesson,
    bool clearDownloadingLesson = false,
    double? downloadProgress,
    LessonItem? readyLesson,
    bool clearReadyLesson = false,
    int? readyLessonSequence,
    String? errorMessage,
  }) {
    return LessonsState(
      status: status ?? this.status,
      allLessons: allLessons ?? this.allLessons,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      isSearchOpen: isSearchOpen ?? this.isSearchOpen,
      searchQuery: searchQuery ?? this.searchQuery,
      progressMap: progressMap ?? this.progressMap,
      downloadingLesson: clearDownloadingLesson
          ? null
          : (downloadingLesson ?? this.downloadingLesson),
      downloadProgress: downloadProgress ?? this.downloadProgress,
      readyLesson: clearReadyLesson ? null : (readyLesson ?? this.readyLesson),
      readyLessonSequence: readyLessonSequence ?? this.readyLessonSequence,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
