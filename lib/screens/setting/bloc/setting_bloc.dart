import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../common/constants/app_strings.dart';
import '../../../data/helpers/firebase_helper.dart';
import '../../../data/helpers/preferences_helper.dart';

part 'setting_event.dart';
part 'setting_state.dart';

class SettingBloc extends Bloc<SettingEvent, SettingState> {
  SettingBloc({
    AppPreferences? preferences,
    TablaFirebaseService? firebaseService,
  }) : _preferences = preferences ?? AppPreferences(),
       _firebaseService = firebaseService ?? FirebaseTelemetryService.instance,
       super(const SettingState.initial()) {
    on<LoadSettingEvent>(_onLoadSetting);
    on<RefreshSettingEvent>(_onRefreshSetting);
    on<ToggleRecordWithBackgroundEvent>(_onToggleRecordWithBackground);
    on<ChangeMasterVolumeEvent>(_onChangeMasterVolume);
  }

  final AppPreferences _preferences;
  final TablaFirebaseService _firebaseService;

  Future<void> _onLoadSetting(
    LoadSettingEvent event,
    Emitter<SettingState> emit,
  ) async {
    emit(state.copyWith(status: SettingStatus.loading));
    await _preferences.init();
    final savedSensitivity = _preferences
        .getDouble(AppPreferences.tablaPressSensitivity, defaultValue: 0.75)
        .clamp(0.2, 1.0);
    final recordWithBg = _preferences.getBool(
      AppPreferences.recordWithBackgroundMusic,
      defaultValue: true,
    );
    final savedVolume = _preferences
        .getDouble(AppPreferences.masterVolume, defaultValue: 1.0)
        .clamp(0.0, 1.0);

    if (!isClosed) {
      emit(
        state.copyWith(
          status: SettingStatus.ready,
          sensitivity: savedSensitivity,
          recordWithBackgroundMusic: recordWithBg,
          masterVolume: savedVolume,
        ),
      );
    }
  }

  Future<void> _onRefreshSetting(
    RefreshSettingEvent event,
    Emitter<SettingState> emit,
  ) async {
    await _preferences.init();
    final savedSensitivity = _preferences
        .getDouble(AppPreferences.tablaPressSensitivity, defaultValue: 0.75)
        .clamp(0.2, 1.0);
    final recordWithBg = _preferences.getBool(
      AppPreferences.recordWithBackgroundMusic,
      defaultValue: true,
    );
    final savedVolume = _preferences
        .getDouble(AppPreferences.masterVolume, defaultValue: 1.0)
        .clamp(0.0, 1.0);

    if (!isClosed) {
      emit(
        state.copyWith(
          sensitivity: savedSensitivity,
          recordWithBackgroundMusic: recordWithBg,
          masterVolume: savedVolume,
        ),
      );
    }
  }

  Future<void> _onToggleRecordWithBackground(
    ToggleRecordWithBackgroundEvent event,
    Emitter<SettingState> emit,
  ) async {
    emit(state.copyWith(recordWithBackgroundMusic: event.enabled));
    await _preferences.setBool(
      AppPreferences.recordWithBackgroundMusic,
      event.enabled,
    );
    unawaited(
      _firebaseService.logEvent(
        'setting_record_bg_toggled',
        parameters: {'enabled': event.enabled ? 1 : 0},
      ),
    );
  }

  Future<void> _onChangeMasterVolume(
    ChangeMasterVolumeEvent event,
    Emitter<SettingState> emit,
  ) async {
    final clamped = event.volume.clamp(0.0, 1.0);
    emit(state.copyWith(masterVolume: clamped));
    await _preferences.setDouble(AppPreferences.masterVolume, clamped);
    unawaited(
      _firebaseService.setCustomKey(
        'master_volume_percent',
        (clamped * 100).round(),
      ),
    );
  }
}
