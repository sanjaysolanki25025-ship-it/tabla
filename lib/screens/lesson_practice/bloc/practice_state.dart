part of 'practice_bloc.dart';

enum LessonPracticePhase {
  loading,
  listenCue,
  listening,
  startCue,
  practicing,
  completed,
}

class LessonPracticeState {
  const LessonPracticeState({
    required this.lesson,
    required this.phase,
    required this.listenStepIndex,
    required this.practiceStepIndex,
    required this.highlightedZones,
    required this.leftDrumHitCount,
    required this.rightDrumHitCount,
    required this.padHitCounts,
    required this.pressSensitivity,
    required this.masterVolume,
    required this.correctHits,
    required this.wrongHits,
    required this.currentStreak,
    required this.bestStreak,
    required this.earnedStars,
  });

  LessonPracticeState.initial(LessonItem lesson)
      : this(
          lesson: lesson,
          phase: LessonPracticePhase.loading,
          listenStepIndex: -1,
          practiceStepIndex: 0,
          highlightedZones: const {},
          leftDrumHitCount: 0,
          rightDrumHitCount: 0,
          padHitCounts: const {},
          pressSensitivity: 0.75,
          masterVolume: 1.0,
          correctHits: 0,
          wrongHits: 0,
          currentStreak: 0,
          bestStreak: 0,
          earnedStars: 0,
        );

  final LessonItem lesson;
  final LessonPracticePhase phase;
  final int listenStepIndex;
  final int practiceStepIndex;
  final Set<TablaSoundZone> highlightedZones;
  final int leftDrumHitCount;
  final int rightDrumHitCount;
  final Map<TablaPadSlot, int> padHitCounts;
  final double pressSensitivity;
  final double masterVolume;
  final int correctHits;
  final int wrongHits;
  final int currentStreak;
  final int bestStreak;
  final int earnedStars;

  int get totalNotes => lesson.totalNotes;

  int get score => (correctHits * 100) + (bestStreak * 25);

  int get accuracyPercent {
    final attempts = correctHits + wrongHits;
    if (attempts == 0) return 100;
    return ((correctHits / attempts) * 100).round().clamp(0, 100);
  }

  int padHitCount(TablaPadSlot slot) => padHitCounts[slot] ?? 0;

  LessonPracticeState copyWith({
    LessonPracticePhase? phase,
    int? listenStepIndex,
    int? practiceStepIndex,
    Set<TablaSoundZone>? highlightedZones,
    int? leftDrumHitCount,
    int? rightDrumHitCount,
    Map<TablaPadSlot, int>? padHitCounts,
    double? pressSensitivity,
    double? masterVolume,
    int? correctHits,
    int? wrongHits,
    int? currentStreak,
    int? bestStreak,
    int? earnedStars,
  }) {
    return LessonPracticeState(
      lesson: lesson,
      phase: phase ?? this.phase,
      listenStepIndex: listenStepIndex ?? this.listenStepIndex,
      practiceStepIndex: practiceStepIndex ?? this.practiceStepIndex,
      highlightedZones: highlightedZones ?? this.highlightedZones,
      leftDrumHitCount: leftDrumHitCount ?? this.leftDrumHitCount,
      rightDrumHitCount: rightDrumHitCount ?? this.rightDrumHitCount,
      padHitCounts: padHitCounts ?? this.padHitCounts,
      pressSensitivity: pressSensitivity ?? this.pressSensitivity,
      masterVolume: masterVolume ?? this.masterVolume,
      correctHits: correctHits ?? this.correctHits,
      wrongHits: wrongHits ?? this.wrongHits,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      earnedStars: earnedStars ?? this.earnedStars,
    );
  }
}
