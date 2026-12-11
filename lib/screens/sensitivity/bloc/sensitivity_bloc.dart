import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../common/constants/app_strings.dart';
import '../../../data/helpers/audio_helper.dart';
import '../../../data/helpers/firebase_helper.dart';
import '../../../data/helpers/preferences_helper.dart';
import '../../home/model/tabla_instrument.dart';

part 'sensitivity_event.dart';
part 'sensitivity_state.dart';

class SensitivityBloc extends Bloc<SensitivityEvent, SensitivityState> {
  SensitivityBloc({
    TablaAudioService? audioService,
    AppPreferences? preferences,
    TablaFirebaseService? firebaseService,
  }) : _audioService = audioService ?? AudioplayersTablaAudioService(),
       _preferences = preferences ?? AppPreferences(),
       _firebaseService = firebaseService ?? FirebaseTelemetryService.instance,
       super(const SensitivityState.initial()) {
    on<LoadSensitivityEvent>(_onLoadSensitivity);
    on<ChangeSensitivityEvent>(_onChangeSensitivity);
    on<TestTablaTapEvent>(_onTestTablaTap);
  }

  final TablaAudioService _audioService;
  final AppPreferences _preferences;
  final TablaFirebaseService _firebaseService;

  Future<void> _onLoadSensitivity(
    LoadSensitivityEvent event,
    Emitter<SensitivityState> emit,
  ) async {
    emit(state.copyWith(status: SensitivityStatus.loading));
    await _preferences.init();
    final savedSensitivity = _preferences
        .getDouble(AppPreferences.tablaPressSensitivity, defaultValue: 0.75)
        .clamp(0.2, 1.0);
    final savedVolume = _preferences
        .getDouble(AppPreferences.masterVolume, defaultValue: 1.0)
        .clamp(0.0, 1.0);

    unawaited(_audioService.preload());

    if (!isClosed) {
      emit(
        state.copyWith(
          status: SensitivityStatus.ready,
          sensitivity: savedSensitivity,
          masterVolume: savedVolume,
        ),
      );
    }
  }

  Future<void> _onChangeSensitivity(
    ChangeSensitivityEvent event,
    Emitter<SensitivityState> emit,
  ) async {
    final clamped = event.sensitivity.clamp(0.2, 1.0);
    emit(state.copyWith(sensitivity: clamped));
    await _preferences.setDouble(AppPreferences.tablaPressSensitivity, clamped);
    unawaited(
      _firebaseService.setCustomKey(
        'sensitivity_percent',
        (clamped * 100).round(),
      ),
    );
  }

  void _onTestTablaTap(
    TestTablaTapEvent event,
    Emitter<SensitivityState> emit,
  ) {
    final zone = event.zone;
    final effectiveVolume = (state.sensitivity * state.masterVolume).clamp(
      0.0,
      1.0,
    );
    unawaited(_audioService.play(zone.soundAsset, volume: effectiveVolume));
    emit(
      state.copyWith(
        testHitCount: state.testHitCount + 1,
        lastTestedZone: zone,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _audioService.dispose();
    return super.close();
  }
}
