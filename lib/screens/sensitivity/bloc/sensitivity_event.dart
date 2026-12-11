part of 'sensitivity_bloc.dart';

abstract class SensitivityEvent {}

class LoadSensitivityEvent extends SensitivityEvent {}

class ChangeSensitivityEvent extends SensitivityEvent {
  ChangeSensitivityEvent(this.sensitivity);

  final double sensitivity;
}

class TestTablaTapEvent extends SensitivityEvent {
  TestTablaTapEvent(this.zone);

  final TablaSoundZone zone;
}
