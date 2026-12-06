// lib/features/games/services/level_unlock_service.dart

import 'package:toddl_ar/features/games/data/game_levels_data.dart';
import 'package:toddl_ar/features/games/engine/mastery_manager.dart';
import 'package:toddl_ar/features/games/models/game_level.dart';
import 'package:toddl_ar/features/games/services/game_progress_service.dart';
import 'package:toddl_ar/features/learning/progress/models/learning_progress.dart';

/// Decides which Alphabet Adventure levels are unlocked for a child.
///
/// ## Data source
/// Progress is read from [GameProgressService], whose methods return
/// [LearningProgress] records scoped to `LearningActivityType.alphabet`.
/// Only records of that activity type are considered here — progress rows
/// from other learning activities can never unlock Alphabet Adventure
/// levels.
///
/// ## Business rules
/// * **Level 1 (`level_01`) is unlocked by default** for any non-empty
///   child. It has no prerequisite and requires no progress.
/// * **Every other level** requires the immediately preceding level (by
///   `levelNumber`) to be **completed and mastered** at the project-wide
///   threshold ([MasteryManager.masteryThresholdPercentage], 80%).
/// * **A score below 80% does not unlock the next level.** Exactly 80%
///   qualifies (the comparison is `>=`).
/// * **Attempts alone never unlock a level.** Progress must be loaded and
///   validated before the rule is applied.
/// * **The final level** has no next level; [nextLevelToUnlock] returns
///   `null` for it.
/// * **Unknown level IDs** are handled safely: every public method returns a
///   locked/empty result rather than throwing.
///
/// ## Architecture
/// * Reads level metadata from [GameLevelsData] — the single source of truth
///   for the level sequence.
/// * Uses [MasteryManager] (through `isLearningProgressMastered`) to decide
///   whether a completed level reached the mastery threshold. This service
///   never computes `score / maxScore * 100` itself.
/// * Uses [GameProgressService] to load a child's game progress; this service
///   does **not** touch Firestore directly.
///
/// The service is stateless: every method takes a `childId` (plus, where
/// relevant, a `levelId`) and returns a value. This keeps it trivially
/// unit-testable — inject a fake [GameProgressService] and no Firebase
/// initialization is required.
class LevelUnlockService {
  /// Creates the service.
  ///
  /// [progressService] is the existing [GameProgressService] used to load
  /// per-child progress. Supply a fake implementation in tests.
  /// [masteryManager] is optional and defaults to a stateless
  /// `const MasteryManager()` — this exists only for explicit dependency
  /// injection if a future version needs a customized manager.
  LevelUnlockService({
    required this.progressService,
    MasteryManager? masteryManager,
  }) : _masteryManager = masteryManager ?? const MasteryManager();

  /// Public so callers (and tests) can wire the service into higher-level
  /// code without an intermediate accessor. Matches the named constructor
  /// argument `progressService:`.
  final GameProgressService progressService;
  final MasteryManager _masteryManager;

  // ---------------------------------------------------------------------------
  // Single-level queries
  // ---------------------------------------------------------------------------

  /// Returns `true` when [levelId] is unlocked for [childId].
  ///
  /// Rules:
  /// * Unknown level IDs → `false` (safe default-deny).
  /// * Level 1 → `true` for any non-empty [childId]. It has no prerequisite.
  /// * Other levels → `true` iff the immediately preceding level is
  ///   completed and mastered per [MasteryManager].
  ///
  /// Missing progress and invalid progress resolve to `false`. Repository
  /// errors from [GameProgressService] are **not** swallowed: a
  /// `GameProgressException` or a `FirebaseException` from that service
  /// propagates unchanged, so callers can distinguish "locked" from
  /// "couldn't determine."
  Future<bool> isLevelUnlocked({
    required String childId,
    required String levelId,
  }) async {
    if (childId.trim().isEmpty) return false;

    final level = GameLevelsData.levelById(levelId);
    if (level == null) return false;

    // Level 1 has no prerequisite — unlocked by default.
    if (level.levelNumber == 1) return true;

    final prerequisite = _resolvePrerequisite(level);
    if (prerequisite == null) {
      // A non-first level whose predecessor cannot be resolved is treated as
      // locked rather than silently unlocked.
      return false;
    }

    final progress = await _loadProgressById(
      childId: childId,
      levelId: prerequisite.id,
    );
    if (progress == null) return false;

    return _isMasterySatisfied(progress);
  }

  /// Returns `true` when the prerequisite of [levelId] (if any) has been
  /// completed and mastered for [childId].
  ///
  /// Level 1 has no prerequisite → this returns `true` (a first level has no
  /// gate to satisfy). Unknown level IDs → `false`.
  ///
  /// Repository errors from [GameProgressService] propagate unchanged
  /// (`GameProgressException` / `FirebaseException`) — see [isLevelUnlocked].
  Future<bool> isPrerequisiteSatisfied({
    required String childId,
    required String levelId,
  }) async {
    if (childId.trim().isEmpty) return false;

    final level = GameLevelsData.levelById(levelId);
    if (level == null) return false;

    if (level.levelNumber == 1) return true;

    final prerequisite = _resolvePrerequisite(level);
    if (prerequisite == null) return false;

    final progress = await _loadProgressById(
      childId: childId,
      levelId: prerequisite.id,
    );
    if (progress == null) return false;

    return _isMasterySatisfied(progress);
  }

  // ---------------------------------------------------------------------------
  // Bulk queries
  // ---------------------------------------------------------------------------

  /// Returns the IDs of every level currently unlocked for [childId],
  /// in ascending `levelNumber` order.
  ///
  /// Loads progress **once** per child via
  /// [GameProgressService.getGameProgressForChild] and evaluates all ten
  /// levels against the resulting data, so N levels cost one read, not N.
  ///
  /// Returns an empty list when [childId] is empty. When the child has no
  /// alphabet progress at all, only `level_01` is returned (Level 1 is
  /// unlocked by default).
  ///
  /// Repository failures surface as [GameProgressException] (from
  /// [GameProgressService]); `FirebaseException` propagates unchanged.
  Future<List<String>> getUnlockedLevelIds(String childId) async {
    final unlocked = <String>[];
    if (childId.trim().isEmpty) return unlocked;

    final progressByLevelId = await _loadProgressByLevelId(childId);

    for (final level in GameLevelsData.allLevels) {
      if (_isLevelUnlockedWithProgress(level, progressByLevelId)) {
        unlocked.add(level.id);
      }
    }
    return unlocked;
  }

  /// Returns every level currently unlocked for [childId], in ascending
  /// `levelNumber` order.
  ///
  /// Same underlying logic as [getUnlockedLevelIds], but returns the full
  /// [GameLevel] objects for UI convenience.
  Future<List<GameLevel>> getUnlockedLevels(String childId) async {
    final unlocked = <GameLevel>[];
    if (childId.trim().isEmpty) return unlocked;

    final progressByLevelId = await _loadProgressByLevelId(childId);

    for (final level in GameLevelsData.allLevels) {
      if (_isLevelUnlockedWithProgress(level, progressByLevelId)) {
        unlocked.add(level);
      }
    }
    return unlocked;
  }

  // ---------------------------------------------------------------------------
  // Next-level resolution
  // ---------------------------------------------------------------------------

  /// Returns the level that follows [levelId] for [childId] once [levelId]
  /// has been completed and mastered, or `null` when no such result is
  /// possible.
  ///
  /// Preconditions for a non-null return:
  /// * [childId] is non-empty.
  /// * [levelId] is a real level in [GameLevelsData].
  /// * [levelId] has alphabet progress that satisfies the completion +
  ///   mastery rule.
  /// * [levelId] has a following level (i.e. it is not the final level).
  ///
  /// When all preconditions hold, the immediately following [GameLevel] is
  /// returned. This answers "what did completing [levelId] just unlock?"
  /// [levelId] being mastered already implies the next level is unlocked,
  /// so returning its metadata is always correct in that situation — this
  /// method deliberately does **not** re-test whether the next level was
  /// already unlocked.
  ///
  /// Repository errors from [GameProgressService] propagate unchanged (see
  /// [isLevelUnlocked]).
  Future<GameLevel?> nextLevelToUnlock({
    required String childId,
    required String levelId,
  }) async {
    if (childId.trim().isEmpty) return null;

    final level = GameLevelsData.levelById(levelId);
    if (level == null) return null;

    final progressByLevelId = await _loadProgressByLevelId(childId);

    // The current level must itself be completed and mastered before it can
    // unlock the next.
    final currentProgress = progressByLevelId[level.id];
    if (currentProgress == null) return null;
    if (!_isMasterySatisfied(currentProgress)) return null;

    // The final level has no next level.
    final next = GameLevelsData.nextLevel(level.id);
    if (next == null) return null;

    return next;
  }

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  /// Resolves the prerequisite [GameLevel] of [level] using the numeric
  /// level sequence in [GameLevelsData].
  ///
  /// The numeric predecessor is used rather than `level.prerequisiteLevelId`
  /// as the source of truth, because the data file's configuration
  /// guarantees a strict `1..N` chain and the numeric form is the safest
  /// input to [MasteryManager]. The two are kept consistent by
  /// `GameLevelsData.validateConfiguration()`.
  GameLevel? _resolvePrerequisite(GameLevel level) {
    if (level.levelNumber <= 1) return null;
    return GameLevelsData.levelByNumber(level.levelNumber - 1);
  }

  /// Whether [progress] satisfies the completion + mastery rule.
  ///
  /// Delegates entirely to [MasteryManager.isLearningProgressMastered],
  /// which:
  /// * rejects `null`,
  /// * rejects records where `isCompleted == false`,
  /// * rejects records whose `score / maxScore * 100` is below 80% or
  ///   invalid.
  ///
  /// The 80% formula is never duplicated here.
  bool _isMasterySatisfied(LearningProgress progress) {
    return _masteryManager.isLearningProgressMastered(progress);
  }

  /// Whether [level] is unlocked given a pre-loaded map of
  /// `levelId → LearningProgress` for one child.
  ///
  /// Single source of truth for the unlock rule used by every bulk query.
  bool _isLevelUnlockedWithProgress(
      GameLevel level,
      Map<String, LearningProgress> progressByLevelId,
      ) {
    if (level.levelNumber == 1) return true;

    final prerequisite = _resolvePrerequisite(level);
    if (prerequisite == null) return false;

    final prerequisiteProgress = progressByLevelId[prerequisite.id];
    if (prerequisiteProgress == null) return false;

    return _isMasterySatisfied(prerequisiteProgress);
  }

  /// Loads a single alphabet [LearningProgress] for `(childId, levelId)` or
  /// returns `null` when no matching record exists.
  ///
  /// Delegates to [GameProgressService.getGameProgressForLevel] and picks the
  /// best record by [_bestProgress]. Non-alphabet records returned by the
  /// service (defensive) are filtered out first.
  Future<LearningProgress?> _loadProgressById({
    required String childId,
    required String levelId,
  }) async {
    final forLevel = await progressService.getGameProgressForLevel(
      childId: childId,
      levelId: levelId,
    );
    final alphabetOnly = forLevel
        .where((p) => p.activityType == LearningActivityType.alphabet)
        .toList(growable: false);
    if (alphabetOnly.isEmpty) return null;
    if (alphabetOnly.length == 1) return alphabetOnly.first;
    return _bestProgress(alphabetOnly);
  }

  /// Loads all of a child's alphabet game progress, grouped by `activityId`
  /// (the level ID). Uses a single repository call.
  ///
  /// Non-alphabet records are dropped so other learning activities can never
  /// unlock Alphabet Adventure levels.
  ///
  /// When multiple records exist for one level, the best one is kept (see
  /// [_bestProgress]); a later weaker retry cannot revoke a previously
  /// mastered result from the unlock decision.
  Future<Map<String, LearningProgress>> _loadProgressByLevelId(
      String childId,
      ) async {
    final all = await progressService.getGameProgressForChild(childId);
    final byLevel = <String, LearningProgress>{};
    for (final progress in all) {
      if (progress.activityType != LearningActivityType.alphabet) continue;
      final key = progress.activityId;
      final existing = byLevel[key];
      if (existing == null || _isBetter(progress, existing)) {
        byLevel[key] = progress;
      }
    }
    return byLevel;
  }

  /// Returns the "best" progress record among a same-level set.
  ///
  /// Ranking (highest priority first):
  /// 1. Records that satisfy completion + mastery (via
  ///    [MasteryManager.isLearningProgressMastered]) outrank records that do
  ///    not. This ensures a weaker later retry never revokes an earned
  ///    unlock.
  /// 2. Within the same mastery status, higher `starsEarned`.
  /// 3. Then later `updatedAt`.
  /// 4. Then higher `score`.
  ///
  /// Fully deterministic so tests can rely on the order.
  LearningProgress _bestProgress(List<LearningProgress> records) {
    var best = records.first;
    for (var i = 1; i < records.length; i++) {
      if (_isBetter(records[i], best)) best = records[i];
    }
    return best;
  }

  bool _isBetter(LearningProgress a, LearningProgress b) {
    final aMastered = _isMasterySatisfied(a);
    final bMastered = _isMasterySatisfied(b);
    if (aMastered != bMastered) {
      return aMastered; // mastered records always win
    }
    if (a.starsEarned != b.starsEarned) {
      return a.starsEarned > b.starsEarned;
    }
    if (a.updatedAt != b.updatedAt) {
      return a.updatedAt.isAfter(b.updatedAt);
    }
    return a.score > b.score;
  }
}