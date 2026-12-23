// AOS26: who can be promoted and who scored high, for the screens that pick
// students outside the Promote tab (#136). The Promote tab trusts the
// server's own `canPromote`.

import 'assessment.dart';
import 'level.dart';
import 'promote.dart';

/// Level 8 is the top: students there have nowhere to move up to.
const topLevel = 8;

/// The share of the paper that counts as a high score.
const _highShare = 0.8;

/// A student from a list that shows id, name and level. Only an active
/// student below the top level can be promoted.
PromoteStudent promotionCandidate({
  required int id,
  required String name,
  required int level,
  required bool active,
  String? levelName,
}) =>
    PromoteStudent(
      id: id,
      name: name,
      level: level,
      levelName: levelName ?? levelNameOf(level),
      tests: 0,
      canPromote: active && level < topLevel,
    );

/// Who Promote offers from an assessment's results.
class ResultCandidates {
  const ResultCandidates._({required this.scoredHigh, required this.offered, required this.offersHighScorers});

  factory ResultCandidates.of(AssessmentResults results) {
    final all = <PromoteStudent>[];
    final high = <PromoteStudent>[];
    var scoredHigh = 0;
    for (final level in results.levels) {
      for (final row in level.rows) {
        final student = promotionCandidate(
          id: row.studentId,
          name: row.name,
          level: level.level,
          levelName: level.levelName,
          active: !row.archived,
        );
        if (student.canPromote) all.add(student);
        if (_isHigh(row)) {
          scoredHigh++;
          if (student.canPromote) high.add(student);
        }
      }
    }
    return ResultCandidates._(
      scoredHigh: scoredHigh,
      offered: high.isEmpty ? all : high,
      offersHighScorers: high.isNotEmpty,
    );
  }

  /// How many scored 80% or more, whether or not they can move up.
  final int scoredHigh;

  /// The high scorers who can be promoted, or everyone who can when there
  /// are none.
  final List<PromoteStudent> offered;
  final bool offersHighScorers;

  static bool _isHigh(ResultRow row) {
    final score = row.score;
    final outOf = row.outOf;
    return score != null && outOf != null && outOf > 0 && score / outOf >= _highShare;
  }
}
