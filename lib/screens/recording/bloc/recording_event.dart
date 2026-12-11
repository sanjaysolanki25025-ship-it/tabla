part of 'recording_bloc.dart';

abstract class RecordingEvent {}

class LoadRecordingsEvent extends RecordingEvent {}

class TogglePlayRecordingEvent extends RecordingEvent {
  TogglePlayRecordingEvent(this.recording);

  final TablaRecordingItem recording;
}

class _RecordingPlaybackCompletedEvent extends RecordingEvent {}

class DeleteRecordingEvent extends RecordingEvent {
  DeleteRecordingEvent(this.recordingId);

  final String recordingId;
}
