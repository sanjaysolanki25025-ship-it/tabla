part of 'sensitivity_bloc.dart';

enum SensitivityStatus {
  initial,
  loading,
  ready,
}

class SensitivityState {
  const SensitivityState({
    this.status = SensitivityStatus.initial,
    this.sensitivity = 0.75,
    this.masterVolume = 1.0,
    this.testHitCount = 0,
    this.lastTestedZone,
  });

  const SensitivityState.initial() : this(status: SensitivityStatus.initial);

  final SensitivityStatus status;
  final double sensitivity;
  final double masterVolume;
  final int testHitCount;
  final TablaSoundZone? lastTestedZone;

  int get sensitivityPercent => (sensitivity * 100).round();

  String get sensitivityLevelLabel {
    if (sensitivity < 0.45) return AppStrings.sensitivitySoft;
    if (sensitivity < 0.70) return AppStrings.sensitivityNormal;
    if (sensitivity < 0.90) return AppStrings.sensitivityPunchy;
    return AppStrings.sensitivityMax;
  }

  SensitivityState copyWith({
    SensitivityStatus? status,
    double? sensitivity,
    double? masterVolume,
    int? testHitCount,
    TablaSoundZone? lastTestedZone,
  }) {
    return SensitivityState(
      status: status ?? this.status,
      sensitivity: sensitivity ?? this.sensitivity,
      masterVolume: masterVolume ?? this.masterVolume,
      testHitCount: testHitCount ?? this.testHitCount,
      lastTestedZone: lastTestedZone ?? this.lastTestedZone,
    );
  }
}
