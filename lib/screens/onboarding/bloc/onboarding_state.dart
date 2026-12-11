part of 'onboarding_bloc.dart';

enum OnboardingStatus {
  initial,
  completing,
  completedToLanguage,
  completedToHome,
}

class OnboardingState {
  const OnboardingState({
    required this.currentPage,
    required this.status,
  });

  factory OnboardingState.initial() => const OnboardingState(
    currentPage: 0,
    status: OnboardingStatus.initial,
  );

  final int currentPage;
  final OnboardingStatus status;

  bool get isLastPage => currentPage >= OnboardingPageModel.pages.length - 1;

  OnboardingState copyWith({
    int? currentPage,
    OnboardingStatus? status,
  }) {
    return OnboardingState(
      currentPage: currentPage ?? this.currentPage,
      status: status ?? this.status,
    );
  }
}
