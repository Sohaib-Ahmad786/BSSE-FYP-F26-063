
import 'package:toddl_ar/features/games/models/level_progress.dart';
import 'package:toddl_ar/features/learning/progress/models/learning_progress.dart';

/// Centralized mastery calculation for Alphabet Adventure levels.
///
/// Supports both LevelProgress and LearningProgress.
class MasteryManager {
  /// Project-wide mastery threshold (80%).
  static const double masteryThresholdPercentage = 80.0;

  const MasteryManager();

  /// Returns the project-wide mastery threshold.
  double getMasteryThresholdPercentage() =>
      masteryThresholdPercentage;

  // ---------------------------------------------------------------------------
  // LevelProgress
  // ---------------------------------------------------------------------------

  /// Calculates mastery percentage using correctAnswers / totalQuestions.
  double calculateMasteryPercentage(LevelProgress progress) {
    return _percentageFor(
      score: progress.correctAnswers,
      maxScore: progress.totalQuestions,
    );
  }

  /// Checks whether a LevelProgress record has reached 80%.
  bool isLevelMastered(LevelProgress? progress) {
    if (progress == null) return false;

    return calculateMasteryPercentage(progress) >=
        masteryThresholdPercentage;
  }

  // ---------------------------------------------------------------------------
  // LearningProgress
  // ---------------------------------------------------------------------------

  /// Calculates mastery percentage using score / maxScore.
  ///
  /// Formula: score / maxScore * 100.
  double calculateLearningProgressMasteryPercentage(
      LearningProgress progress,
      ) {
    return _percentageFor(
      score: progress.score,
      maxScore: progress.maxScore,
    );
  }

  /// Checks whether a LearningProgress record is completed
  /// and has reached the 80% mastery threshold.
  bool isLearningProgressMastered(LearningProgress? progress) {
    if (progress == null) return false;

    // Incomplete attempts must never unlock the next level.
    if (!progress.isCompleted) return false;

    return calculateLearningProgressMasteryPercentage(progress) >=
        masteryThresholdPercentage;
  }

  // ---------------------------------------------------------------------------
  // Shared calculation
  // ---------------------------------------------------------------------------

  /// Validates and calculates a percentage for both progress models.
  ///
  /// Invalid values return 0.0.
  double _percentageFor({
    required int score,
    required int maxScore,
  }) {
    if (maxScore <= 0) return 0.0;
    if (score < 0 || score > maxScore) return 0.0;

    final percentage = (score / maxScore) * 100.0;

    if (!percentage.isFinite) return 0.0;

    return percentage.clamp(0.0, 100.0).toDouble();
  }
}
