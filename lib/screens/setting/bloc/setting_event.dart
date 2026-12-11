part of 'setting_bloc.dart';

abstract class SettingEvent {}

class LoadSettingEvent extends SettingEvent {}

class RefreshSettingEvent extends SettingEvent {}

class ToggleRecordWithBackgroundEvent extends SettingEvent {
  ToggleRecordWithBackgroundEvent(this.enabled);

  final bool enabled;
}

class ChangeMasterVolumeEvent extends SettingEvent {
  ChangeMasterVolumeEvent(this.volume);

  final double volume;
}
