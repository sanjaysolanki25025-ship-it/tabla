part of 'lesson_list_bloc.dart';

abstract class LessonsEvent {}

class LoadLessonsEvent extends LessonsEvent {}

class SelectLessonFilterEvent extends LessonsEvent {
  SelectLessonFilterEvent(this.filter);

  final LessonDifficultyFilter filter;
}

class ToggleLessonSearchEvent extends LessonsEvent {}

class UpdateLessonSearchQueryEvent extends LessonsEvent {
  UpdateLessonSearchQueryEvent(this.query);

  final String query;
}

class StartDownloadLessonEvent extends LessonsEvent {
  StartDownloadLessonEvent(this.lesson);

  final LessonItem lesson;
}

class _DownloadTickEvent extends LessonsEvent {
  _DownloadTickEvent(this.progress);

  final double progress;
}

class CancelDownloadLessonEvent extends LessonsEvent {}

class ClearReadyLessonEvent extends LessonsEvent {}

class RefreshLessonsProgressEvent extends LessonsEvent {}
