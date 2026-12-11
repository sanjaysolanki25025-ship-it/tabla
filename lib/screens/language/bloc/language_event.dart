part of 'language_bloc.dart';

sealed class LanguageEvent {}

final class LoadLanguageEvent extends LanguageEvent {}

final class SelectLanguageEvent extends LanguageEvent {
  SelectLanguageEvent(this.language);

  final AppLanguage language;
}

final class ConfirmLanguageEvent extends LanguageEvent {}

final class CancelLanguageSelectionEvent extends LanguageEvent {}
