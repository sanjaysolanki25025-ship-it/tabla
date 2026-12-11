import 'package:material_ui/material_ui.dart';

enum AppLanguage {
  en(
    code: 'en',
    nativeName: 'English',
    englishName: 'English',
    badgeCode: 'EN',
  ),
  hi(
    code: 'hi',
    nativeName: 'हिन्दी',
    englishName: 'Hindi',
    badgeCode: 'HI',
  ),
  ar(
    code: 'ar',
    nativeName: 'العربية',
    englishName: 'Arabic',
    badgeCode: 'AR',
    isRtl: true,
  ),
  pt(
    code: 'pt',
    nativeName: 'Português',
    englishName: 'Portuguese',
    badgeCode: 'PT',
  ),
  es(
    code: 'es',
    nativeName: 'Español',
    englishName: 'Spanish',
    badgeCode: 'ES',
  ),
  fr(
    code: 'fr',
    nativeName: 'Français',
    englishName: 'French',
    badgeCode: 'FR',
  ),
  de(
    code: 'de',
    nativeName: 'Deutsch',
    englishName: 'German',
    badgeCode: 'DE',
  ),
  it(
    code: 'it',
    nativeName: 'Italiano',
    englishName: 'Italian',
    badgeCode: 'IT',
  ),
  ja(
    code: 'ja',
    nativeName: '日本語',
    englishName: 'Japanese',
    badgeCode: 'JA',
  ),
  ko(
    code: 'ko',
    nativeName: '한국어',
    englishName: 'Korean',
    badgeCode: 'KO',
  ),
  zh(
    code: 'zh',
    nativeName: '中文',
    englishName: 'Chinese',
    badgeCode: 'ZH',
  ),
  ru(
    code: 'ru',
    nativeName: 'Русский',
    englishName: 'Russian',
    badgeCode: 'RU',
  ),
  tr(
    code: 'tr',
    nativeName: 'Türkçe',
    englishName: 'Turkish',
    badgeCode: 'TR',
  );

  const AppLanguage({
    required this.code,
    required this.nativeName,
    required this.englishName,
    required this.badgeCode,
    this.isRtl = false,
  });

  final String code;
  final String nativeName;
  final String englishName;
  final String badgeCode;
  final bool isRtl;

  Locale get locale => Locale(code);

  static List<Locale> get supportedLocales =>
      values.map((language) => language.locale).toList(growable: false);

  static AppLanguage fromCode(String? code) {
    if (code == null || code.isEmpty) return AppLanguage.en;
    final normalized = code.toLowerCase();
    for (final language in values) {
      if (language.code == normalized) return language;
    }
    return AppLanguage.en;
  }
}
