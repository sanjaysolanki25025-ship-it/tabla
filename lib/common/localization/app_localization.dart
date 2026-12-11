import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../data/helpers/preferences_helper.dart';
import 'app_language.dart';

class AppLocalization extends ChangeNotifier {
  AppLocalization._internal();

  static final AppLocalization instance = AppLocalization._internal();

  factory AppLocalization() => instance;

  static const String _langAssetsDir = 'assets/lang';

  final Map<String, Map<String, String>> _cache = {};
  AppLanguage _currentLanguage = AppLanguage.en;
  Map<String, String> _localizedStrings = const {};
  Map<String, String> _fallbackStrings = const {};

  AppLanguage get currentLanguage => _currentLanguage;
  Locale get locale => _currentLanguage.locale;

  static AppLanguage watch(BuildContext context) {
    final provider = context
        .dependOnInheritedWidgetOfExactType<AppLocalizationProvider>();
    return provider?.notifier?.currentLanguage ?? instance.currentLanguage;
  }

  Future<void> init({AppPreferences? preferences}) async {
    final prefs = preferences ?? AppPreferences();
    await prefs.init();

    final savedCode = prefs.getString(
      AppPreferences.appLanguage,
      defaultValue: AppLanguage.en.code,
    );
    final language = AppLanguage.fromCode(savedCode);

    _fallbackStrings = await _loadLanguageMap(AppLanguage.en.code);
    _localizedStrings = await _loadLanguageMap(language.code);
    _currentLanguage = language;
    notifyListeners();
  }

  Future<void> setLanguage(
    AppLanguage language, {
    AppPreferences? preferences,
    bool persist = true,
  }) async {
    if (_fallbackStrings.isEmpty) {
      _fallbackStrings = await _loadLanguageMap(AppLanguage.en.code);
    }

    final map = await _loadLanguageMap(language.code);
    _currentLanguage = language;
    _localizedStrings = map;

    if (persist) {
      final prefs = preferences ?? AppPreferences();
      await prefs.setString(AppPreferences.appLanguage, language.code);
    }

    notifyListeners();
  }

  Future<Map<String, String>> _loadLanguageMap(String code) async {
    final cached = _cache[code];
    if (cached != null) return cached;

    try {
      final rawJson = await rootBundle.loadString('$_langAssetsDir/$code.json');
      final decoded = jsonDecode(rawJson);
      if (decoded is Map<String, dynamic>) {
        final mapped = decoded.map(
          (key, value) => MapEntry(key, value?.toString() ?? ''),
        );
        _cache[code] = mapped;
        return mapped;
      }
    } catch (_) {
      // Fallback safely to cached/inline default strings in unit tests or missing asset cases.
    }
    return const {};
  }

  String tr(String key, {String? fallback}) {
    final value = _localizedStrings[key];
    if (value != null && value.isNotEmpty) return value;

    final enValue = _fallbackStrings[key];
    if (enValue != null && enValue.isNotEmpty) return enValue;

    return fallback ?? key;
  }
}

class AppLocalizationProvider extends InheritedNotifier<AppLocalization> {
  const AppLocalizationProvider({
    super.key,
    required AppLocalization localization,
    required super.child,
  }) : super(notifier: localization);
}
