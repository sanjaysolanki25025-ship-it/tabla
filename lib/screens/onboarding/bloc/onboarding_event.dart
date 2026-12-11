part of 'onboarding_bloc.dart';

sealed class OnboardingEvent {}

final class OnboardingPageChangedEvent extends OnboardingEvent {
  OnboardingPageChangedEvent(this.pageIndex);

  final int pageIndex;
}

final class CompleteOnboardingEvent extends OnboardingEvent {}
