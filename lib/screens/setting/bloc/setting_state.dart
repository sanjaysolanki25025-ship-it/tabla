part of 'setting_bloc.dart';

enum SettingStatus {
  initial,
  loading,
  ready,
}

class SettingState {
  const SettingState({
    this.status = SettingStatus.initial,
    this.sensitivity = 0.75,
    this.recordWithBackgroundMusic = true,
    this.masterVolume = 1.0,
  });

  const SettingState.initial() : this(status: SettingStatus.initial);

  final SettingStatus status;
  final double sensitivity;
  final bool recordWithBackgroundMusic;
  final double masterVolume;

  int get sensitivityPercent => (sensitivity * 100).round();

  int get masterVolumePercent => (masterVolume * 100).round();

  String get sensitivityLevelLabel {
    if (sensitivity < 0.45) return AppStrings.sensitivitySoft;
    if (sensitivity < 0.70) return AppStrings.sensitivityNormal;
    if (sensitivity < 0.90) return AppStrings.sensitivityPunchy;
    return AppStrings.sensitivityMax;
  }

  SettingState copyWith({
    SettingStatus? status,
    double? sensitivity,
    bool? recordWithBackgroundMusic,
    double? masterVolume,
  }) {
    return SettingState(
      status: status ?? this.status,
      sensitivity: sensitivity ?? this.sensitivity,
      recordWithBackgroundMusic:
          recordWithBackgroundMusic ?? this.recordWithBackgroundMusic,
      masterVolume: masterVolume ?? this.masterVolume,
    );
  }
}
