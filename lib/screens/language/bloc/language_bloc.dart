import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../common/localization/app_language.dart';
import '../../../common/localization/app_localization.dart';
import '../../../data/helpers/firebase_helper.dart';
import '../../../data/helpers/preferences_helper.dart';

part 'language_event.dart';
part 'language_state.dart';

class LanguageBloc extends Bloc<LanguageEvent, LanguageState> {
  LanguageBloc({
    bool isFromSettings = false,
    AppPreferences? preferences,
    AppLocalization? localization,
    TablaFirebaseService? firebaseService,
  })  : _preferences = preferences ?? AppPreferences(),
        _localization = localization ?? AppLocalization.instance,
        _firebaseService = firebaseService ?? FirebaseTelemetryService.instance,
        super(LanguageState.initial(isFromSettings: isFromSettings)) {
    on<LoadLanguageEvent>(_onLoadLanguage);
    on<SelectLanguageEvent>(_onSelectLanguage);
    on<ConfirmLanguageEvent>(_onConfirmLanguage);
    on<CancelLanguageSelectionEvent>(_onCancelLanguageSelection);
  }

  final AppPreferences _preferences;
  final AppLocalization _localization;
  final TablaFirebaseService _firebaseService;

  Future<void> _onLoadLanguage(
    LoadLanguageEvent event,
    Emitter<LanguageState> emit,
  ) async {
    await _localization.init(preferences: _preferences);
    final current = _localization.currentLanguage;
    if (!isClosed) {
      emit(
        state.copyWith(
          initialLanguage: current,
          selectedLanguage: current,
          status: LanguageStatus.ready,
        ),
      );
    }
  }

  Future<void> _onSelectLanguage(
    SelectLanguageEvent event,
    Emitter<LanguageState> emit,
  ) async {
    emit(state.copyWith(selectedLanguage: event.language));
    await _localization.setLanguage(
      event.language,
      preferences: _preferences,
      persist: false,
    );
  }

  Future<void> _onConfirmLanguage(
    ConfirmLanguageEvent event,
    Emitter<LanguageState> emit,
  ) async {
    if (state.status == LanguageStatus.saving ||
        state.status == LanguageStatus.saved) {
      return;
    }
    emit(state.copyWith(status: LanguageStatus.saving));
    await _localization.setLanguage(
      state.selectedLanguage,
      preferences: _preferences,
      persist: true,
    );
    await _preferences.setBool(AppPreferences.isLanguageSelected, true);
    final langCode = state.selectedLanguage.code;
    unawaited(
      _firebaseService.setUserProperty(name: 'app_language', value: langCode),
    );
    unawaited(_firebaseService.setCustomKey('app_language', langCode));
    unawaited(
      _firebaseService.logEvent(
        'language_selected',
        parameters: {
          'language_code': langCode,
          'from_settings': state.isFromSettings ? 1 : 0,
        },
      ),
    );
    if (!isClosed) {
      emit(state.copyWith(status: LanguageStatus.saved));
    }
  }

  Future<void> _onCancelLanguageSelection(
    CancelLanguageSelectionEvent event,
    Emitter<LanguageState> emit,
  ) async {
    if (state.status == LanguageStatus.saved) return;
    if (state.selectedLanguage != state.initialLanguage) {
      await _localization.setLanguage(
        state.initialLanguage,
        preferences: _preferences,
        persist: false,
      );
    }
  }
}
