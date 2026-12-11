part of 'splash_bloc.dart';

enum SplashStatus {
  initial,
  loading,
  navigateToOnboarding,
  navigateToLanguage,
  navigateToHome,
}

class SplashState {
  final SplashStatus status;
  final bool onboardingAdEnabled;
  final String? errorMessage;

  const SplashState({
    this.status = SplashStatus.initial,
    this.onboardingAdEnabled = false,
    this.errorMessage,
  });

  const SplashState.initial() : this(status: SplashStatus.initial);

  SplashState copyWith({
    SplashStatus? status,
    bool? onboardingAdEnabled,
    String? errorMessage,
  }) {
    return SplashState(
      status: status ?? this.status,
      onboardingAdEnabled: onboardingAdEnabled ?? this.onboardingAdEnabled,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
