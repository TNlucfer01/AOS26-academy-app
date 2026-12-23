// AOS26: who Promote offers from the Students list and from results.

import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/domain/models/promotion_candidate.dart';
import 'package:flutter_test/flutter_test.dart';

ResultRow _row(int id, {required num score, bool archived = false}) => ResultRow(
      rank: id,
      attemptId: id,
      studentId: id,
      name: 'S$id',
      marksWords: '$score/50',
      score: score,
      outOf: 50,
      archived: archived,
    );

AssessmentResults _results(Map<int, List<ResultRow>> levels) => AssessmentResults(
      id: 1,
      name: 'Weekly 14',
      status: AssessmentStatus.sent,
      statusWords: 'Sent',
      took: 1,
      assigned: 1,
      levels: [
        for (final e in levels.entries) LevelResults(level: e.key, levelName: 'Level ${e.key}', rows: e.value),
      ],
    );

List<int> _ids(ResultCandidates c) => [for (final s in c.offered) s.id];

void main() {
  test('only an active student below Level 8 can be promoted', () {
    bool can({required int level, bool active = true}) =>
        promotionCandidate(id: 1, name: 'Asha', level: level, active: active).canPromote;

    expect(can(level: 7), isTrue);
    expect(can(level: 8), isFalse);
    expect(can(level: 2, active: false), isFalse);
  });

  test('offers those at 80% or more', () {
    final c = ResultCandidates.of(_results({
      2: [_row(1, score: 46), _row(2, score: 40), _row(3, score: 39)],
    }));
    expect(c.scoredHigh, 2);
    expect(c.offersHighScorers, isTrue);
    expect(_ids(c), [1, 2]);
  });

  test('archived and top-level students are not offered', () {
    final c = ResultCandidates.of(_results({
      2: [_row(1, score: 46, archived: true), _row(2, score: 45)],
      8: [_row(3, score: 50)],
    }));
    expect(c.scoredHigh, 3);
    expect(_ids(c), [2]);
  });

  test('with no high scorer, offers everyone who can move up', () {
    final c = ResultCandidates.of(_results({
      2: [_row(1, score: 10), _row(2, score: 12, archived: true)],
    }));
    expect(c.scoredHigh, 0);
    expect(c.offersHighScorers, isFalse);
    expect(_ids(c), [1]);
  });
}
