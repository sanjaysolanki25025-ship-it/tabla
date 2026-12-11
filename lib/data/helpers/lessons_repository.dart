import 'dart:convert';
import 'package:flutter/services.dart';
import '../../common/constants/app_strings.dart';
import '../../screens/lessons/model/lesson_model.dart';

abstract class LessonRepository {
  Future<List<LessonItem>> loadLessons();
}

class AssetLessonRepository implements LessonRepository {
  const AssetLessonRepository();

  @override
  Future<List<LessonItem>> loadLessons() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final lessonKeys = manifest
        .listAssets()
        .where(
          (key) =>
              key.startsWith(AppStrings.lessonsAssetsPrefix) &&
              key.endsWith('.json'),
        )
        .toList();

    final loaded = <LessonItem>[];
    for (final key in lessonKeys) {
      try {
        final rawJson = await rootBundle.loadString(key);
        final decoded = jsonDecode(rawJson);
        if (decoded is! Map<String, dynamic>) continue;
        final item = LessonItem.fromJson(decoded, assetPath: key);
        if (item.notes.isNotEmpty) {
          loaded.add(item);
        }
      } catch (_) {
        // Skip unreadable or malformed lesson files safely.
      }
    }

    loaded.sort((a, b) {
      final categoryOrder = _categoryRank(a.category).compareTo(
        _categoryRank(b.category),
      );
      if (categoryOrder != 0) return categoryOrder;
      final diffOrder = a.difficulty.compareTo(b.difficulty);
      if (diffOrder != 0) return diffOrder;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return loaded;
  }

  static int _categoryRank(LessonDifficultyFilter filter) {
    switch (filter) {
      case LessonDifficultyFilter.beginner:
        return 0;
      case LessonDifficultyFilter.easy:
        return 1;
      case LessonDifficultyFilter.medium:
        return 2;
      case LessonDifficultyFilter.hard:
        return 3;
      case LessonDifficultyFilter.all:
        return 4;
    }
  }
}
