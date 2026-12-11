import '../../../common/constants/app_strings.dart';
import '../../home/model/tabla_instrument.dart';

enum LessonDifficultyFilter {
  all,
  beginner,
  easy,
  medium,
  hard;

  String get label => switch (this) {
    all => AppStrings.lessonFilterAll,
    beginner => AppStrings.lessonFilterBeginner,
    easy => AppStrings.lessonFilterEasy,
    medium => AppStrings.lessonFilterMedium,
    hard => AppStrings.lessonFilterHard,
  };
}

class LessonNote {
  const LessonNote({
    required this.noteId,
    required this.timeMs,
    required this.zone,
  });

  final int noteId;
  final int timeMs;
  final TablaSoundZone zone;
}

class LessonItem {
  const LessonItem({
    required this.id,
    required this.name,
    required this.difficulty,
    required this.bpm,
    required this.category,
    required this.notes,
    required this.assetPath,
    this.urlThumbnail = '',
  });

  final int id;
  final String name;
  final int difficulty;
  final int bpm;
  final LessonDifficultyFilter category;
  final List<LessonNote> notes;
  final String assetPath;
  final String urlThumbnail;

  int get totalNotes => notes.length;

  int get totalDurationMs => notes.isEmpty ? 0 : notes.last.timeMs;

  factory LessonItem.fromJson(
    Map<String, dynamic> json, {
    required String assetPath,
  }) {
    final id = (json['id'] as num?)?.toInt() ?? 0;
    final name = (json['name'] as String?)?.trim() ?? 'Lesson $id';
    final difficulty = ((json['difficulty'] as num?)?.toInt() ?? 1).clamp(1, 5);
    final bpm = ((json['bpm'] as num?)?.toInt() ?? 60).clamp(30, 240);
    final genre = ((json['genre'] as String?) ?? '').toLowerCase();
    final genreOne = ((json['genreOne'] as String?) ?? '').toLowerCase();
    final urlThumbnail = (json['url_thumbnail'] as String?) ?? '';

    final category = _resolveCategory(
      genre: genre,
      genreOne: genreOne,
      difficulty: difficulty,
      assetPath: assetPath,
    );

    final rawNotes = (json['notes'] as List<dynamic>?) ?? const [];
    final parsedNotes = <LessonNote>[];
    for (final raw in rawNotes) {
      if (raw is! Map<String, dynamic>) continue;
      final noteId = (raw['note'] as num?)?.toInt() ?? 0;
      if (noteId <= 0) continue;
      final zone = TablaSoundZone.fromLessonNote(noteId);
      if (zone == null) continue;
      final timeMs = ((raw['time'] as num?)?.toInt() ?? 0).clamp(0, 600000);
      parsedNotes.add(
        LessonNote(
          noteId: noteId,
          timeMs: timeMs,
          zone: zone,
        ),
      );
    }

    parsedNotes.sort((a, b) => a.timeMs.compareTo(b.timeMs));

    return LessonItem(
      id: id,
      name: name,
      difficulty: difficulty,
      bpm: bpm,
      category: category,
      notes: List.unmodifiable(parsedNotes),
      assetPath: assetPath,
      urlThumbnail: urlThumbnail,
    );
  }

  static LessonDifficultyFilter _resolveCategory({
    required String genre,
    required String genreOne,
    required int difficulty,
    required String assetPath,
  }) {
    final combined = '$genre $genreOne $assetPath'.toLowerCase();
    if (combined.contains('beginner') || combined.contains('_basic_')) {
      return LessonDifficultyFilter.beginner;
    }
    if (combined.contains('easy')) {
      return LessonDifficultyFilter.easy;
    }
    if (combined.contains('medium')) {
      return LessonDifficultyFilter.medium;
    }
    if (combined.contains('hard')) {
      return LessonDifficultyFilter.hard;
    }
    if (difficulty <= 1) return LessonDifficultyFilter.beginner;
    if (difficulty == 2) return LessonDifficultyFilter.easy;
    if (difficulty <= 4) return LessonDifficultyFilter.medium;
    return LessonDifficultyFilter.hard;
  }
}

class LessonProgress {
  const LessonProgress({
    this.isDownloaded = false,
    this.stars = 0,
    this.bestScore = 0,
  });

  final bool isDownloaded;
  final int stars;
  final int bestScore;

  LessonProgress copyWith({
    bool? isDownloaded,
    int? stars,
    int? bestScore,
  }) {
    return LessonProgress(
      isDownloaded: isDownloaded ?? this.isDownloaded,
      stars: stars ?? this.stars,
      bestScore: bestScore ?? this.bestScore,
    );
  }
}
