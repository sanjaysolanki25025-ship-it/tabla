part of 'language_bloc.dart';

enum LanguageStatus { loading, ready, saving, saved }

class LanguageState {
  const LanguageState({
    required this.initialLanguage,
    required this.selectedLanguage,
    required this.isFromSettings,
    required this.status,
  });

  factory LanguageState.initial({bool isFromSettings = false}) {
    final current = AppLocalization.instance.currentLanguage;
    return LanguageState(
      initialLanguage: current,
      selectedLanguage: current,
      isFromSettings: isFromSettings,
      status: LanguageStatus.loading,
    );
  }

  final AppLanguage initialLanguage;
  final AppLanguage selectedLanguage;
  final bool isFromSettings;
  final LanguageStatus status;

  LanguageState copyWith({
    AppLanguage? initialLanguage,
    AppLanguage? selectedLanguage,
    bool? isFromSettings,
    LanguageStatus? status,
  }) {
    return LanguageState(
      initialLanguage: initialLanguage ?? this.initialLanguage,
      selectedLanguage: selectedLanguage ?? this.selectedLanguage,
      isFromSettings: isFromSettings ?? this.isFromSettings,
      status: status ?? this.status,
    );
  }
}
