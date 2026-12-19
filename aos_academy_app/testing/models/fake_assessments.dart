// AOS26: pretend assessments and question bank mixes for tests (#16 onward).

import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/domain/models/level.dart';

class FakeAssessment {
  FakeAssessment({
    required this.id,
    required this.academyId,
    required this.name,
    this.status = AssessmentStatus.draft,
    this.timeLimitMinutes = 10,
    this.endsAt,
    List<int>? studentIds,
    Map<int, QuestionCounts>? countsByLevel,
    this.tookCount = 0,
  })  : studentIds = studentIds ?? [],
        countsByLevel = countsByLevel ?? {};

  final int id;
  final int academyId;
  String name;
  AssessmentStatus status;
  int timeLimitMinutes;
  DateTime? endsAt;
  List<int> studentIds;
  Map<int, QuestionCounts> countsByLevel;
  int tookCount;

  /// Results by student id (#18): marks out of the level's paper, and seconds.
  /// A picked student with none hasn't taken it yet.
  Map<int, ({int score, int outOf, int seconds})> results = {};

  /// Students taking it now (#19), by id: when they started and the marks
  /// they will have when their minutes are up and it is handed in for them.
  Map<int, ({DateTime at, int score, int outOf})> started = {};

  /// The levels it has questions for (#20). Fixed at Send, like the server's
  /// copied papers, so removing a level's last student doesn't drop it.
  Set<int>? paperLevels;

  String get statusWords => switch (status) {
        AssessmentStatus.draft => 'Draft',
        AssessmentStatus.sent => 'Running',
        AssessmentStatus.closed => 'Closed',
      };
}

/// Each level's bank: Pre-level and Level 1 to 4 have add/sub only; Level 5
/// on also multiply and divide.
List<LevelMix> fakeLevelMixes() => [
      for (final l in allLevels)
        l < 5
            ? LevelMix(
                level: l,
                levelName: levelNameOf(l),
                types: const [QuestionTypes.addSub],
                usualMix: const QuestionCounts(addSub: 100),
              )
            : LevelMix(
                level: l,
                levelName: levelNameOf(l),
                types: const [QuestionTypes.addSub, QuestionTypes.multiply, QuestionTypes.divide],
                usualMix: const QuestionCounts(addSub: 60, multiply: 20, divide: 20),
              ),
    ];

List<FakeAssessment> defaultFakeAssessments() => [
      FakeAssessment(
        id: 9,
        academyId: 1,
        name: 'Weekly 12',
        status: AssessmentStatus.closed,
        studentIds: [11, 13],
        tookCount: 2,
        endsAt: DateTime.utc(2026, 12, 10, 14, 30),
      ),
      FakeAssessment(
        id: 10,
        academyId: 1,
        name: 'Weekly 13',
        status: AssessmentStatus.sent,
        studentIds: [11, 13],
        tookCount: 1,
        endsAt: DateTime.utc(2027, 1, 18, 14, 30),
      )..results = {11: (score: 46, outOf: 50, seconds: 492)},
      FakeAssessment(id: 30, academyId: 2, name: 'Theirs', studentIds: [21]),
    ];
