part of 'practice_bloc.dart';

abstract class LessonPracticeEvent {}

class StartLessonPracticeEvent extends LessonPracticeEvent {}

class SkipListenPhaseEvent extends LessonPracticeEvent {}

class RestartLessonPracticeEvent extends LessonPracticeEvent {}

class PracticeTapZoneEvent extends LessonPracticeEvent {
  PracticeTapZoneEvent(this.zone);

  final TablaSoundZone zone;
}

class _PlayListenStepEvent extends LessonPracticeEvent {
  _PlayListenStepEvent(this.index);

  final int index;
}

class _FinishListenCueEvent extends LessonPracticeEvent {}

class _FinishListenPlaybackEvent extends LessonPracticeEvent {}

class _EnterPracticeModeEvent extends LessonPracticeEvent {}
