import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/helpers/firebase_helper.dart';
import '../../../data/helpers/preferences_helper.dart';
import '../model/onboarding_page_model.dart';

part 'onboarding_event.dart';
part 'onboarding_state.dart';

class OnboardingBloc extends Bloc<OnboardingEvent, OnboardingState> {
  OnboardingBloc({
    AppPreferences? preferences,
    TablaFirebaseService? firebaseService,
  })  : _preferences = preferences ?? AppPreferences(),
        _firebaseService = firebaseService ?? FirebaseTelemetryService.instance,
        super(OnboardingState.initial()) {
    on<OnboardingPageChangedEvent>(_onPageChanged);
    on<CompleteOnboardingEvent>(_onCompleteOnboarding);
  }

  final AppPreferences _preferences;
  final TablaFirebaseService _firebaseService;

  void _onPageChanged(
    OnboardingPageChangedEvent event,
    Emitter<OnboardingState> emit,
  ) {
    final maxIndex = OnboardingPageModel.pages.length - 1;
    final clampedIndex = event.pageIndex.clamp(0, maxIndex);
    if (clampedIndex != state.currentPage) {
      unawaited(
        _firebaseService.logEvent(
          'onboarding_page_viewed',
          parameters: {'page_index': clampedIndex},
        ),
      );
      emit(state.copyWith(currentPage: clampedIndex));
    }
  }

  Future<void> _onCompleteOnboarding(
    CompleteOnboardingEvent event,
    Emitter<OnboardingState> emit,
  ) async {
    if (state.status == OnboardingStatus.completing ||
        state.status == OnboardingStatus.completedToLanguage ||
        state.status == OnboardingStatus.completedToHome) {
      return;
    }
    emit(state.copyWith(status: OnboardingStatus.completing));
    await _preferences.setBool(AppPreferences.onboarding, true);
    final hasSelectedLanguage = _preferences.getBool(
      AppPreferences.isLanguageSelected,
      defaultValue: false,
    );
    unawaited(
      _firebaseService.logEvent(
        'onboarding_completed',
        parameters: {
          'next_route': hasSelectedLanguage ? 'home' : 'language',
        },
      ),
    );
    if (!isClosed) {
      emit(
        state.copyWith(
          status: hasSelectedLanguage
              ? OnboardingStatus.completedToHome
              : OnboardingStatus.completedToLanguage,
        ),
      );
    }
  }
}
