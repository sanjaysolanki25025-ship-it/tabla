import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  AppPreferences._internal();

  static final AppPreferences _instance = AppPreferences._internal();

  factory AppPreferences() => _instance;

  static const String onboarding = 'onboarding';
  static const String isLanguageSelected = 'is_language_selected';
  static const String appLanguage = 'app_language';
  static const String tablaPressSensitivity = 'tabla_press_sensitivity';
  static const String recordWithBackgroundMusic =
      'record_with_background_music';
  static const String masterVolume = 'app_master_volume';
  static const String downloadedLessons = 'downloaded_lessons_ids';
  static const String lessonStarsPrefix = 'lesson_stars_';
  static const String lessonBestScorePrefix = 'lesson_best_score_';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  bool getBool(String key, {bool defaultValue = false}) {
    return _prefs?.getBool(key) ?? defaultValue;
  }

  Future<bool> setBool(String key, bool value) async {
    await init();
    return _prefs?.setBool(key, value) ?? Future.value(false);
  }

  int getInt(String key, {int defaultValue = 0}) {
    return _prefs?.getInt(key) ?? defaultValue;
  }

  Future<bool> setInt(String key, int value) async {
    await init();
    return _prefs?.setInt(key, value) ?? Future.value(false);
  }

  List<String> getStringList(String key) {
    return _prefs?.getStringList(key) ?? const [];
  }

  Future<bool> setStringList(String key, List<String> value) async {
    await init();
    return _prefs?.setStringList(key, value) ?? Future.value(false);
  }

  String getString(String key, {String defaultValue = ''}) {
    return _prefs?.getString(key) ?? defaultValue;
  }

  Future<bool> setString(String key, String value) async {
    await init();
    return _prefs?.setString(key, value) ?? Future.value(false);
  }

  double getDouble(String key, {double defaultValue = 0.0}) {
    return _prefs?.getDouble(key) ?? defaultValue;
  }

  Future<bool> setDouble(String key, double value) async {
    await init();
    return _prefs?.setDouble(key, value) ?? Future.value(false);
  }

  Future<bool> clear() async {
    await init();
    return _prefs?.clear() ?? Future.value(false);
  }
}
