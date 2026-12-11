part of 'home_bloc.dart';

abstract class HomeEvent {}

class InitializeHomeEvent extends HomeEvent {}

class TriggerSoundZoneEvent extends HomeEvent {
  TriggerSoundZoneEvent(this.zone);

  final TablaSoundZone zone;
}

class CycleNextBackgroundSoundEvent extends HomeEvent {}

class SelectBackgroundSoundEvent extends HomeEvent {
  SelectBackgroundSoundEvent(this.track);

  final BackgroundSoundTrack? track;
}

class UpdateBackgroundVolumeEvent extends HomeEvent {
  UpdateBackgroundVolumeEvent(this.volume);

  final double volume;
}

class ToggleRecordingEvent extends HomeEvent {}

class _RecordingTickEvent extends HomeEvent {
  _RecordingTickEvent(this.elapsedMs);

  final int elapsedMs;
}

class RefreshRecordingsIndicatorEvent extends HomeEvent {}

class RefreshSettingsEvent extends HomeEvent {}
