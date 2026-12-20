// AOS26: pretend assessments and question bank mixes for tests (#16 onward).

import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/domain/models/attempt_review.dart';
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

  /// Hardest questions per level (#83 / #97), for widget tests.
  Map<int, List<FakeHardestQuestion>> hardestQuestions = {};

  /// The pretend attempt id of a student's result row (#82), so a results
  /// row can open Attempt review. The server sends the real attempts.id.
  int attemptIdFor(int studentId) => id * 1000 + studentId;

  String get statusWords => switch (status) {
        AssessmentStatus.draft => 'Draft',
        AssessmentStatus.sent => 'Running',
        AssessmentStatus.closed => 'Closed',
      };
}

/// One hardest question in a pretend assessment (#83 / #97).
class FakeHardestQuestion {
  const FakeHardestQuestion({
    required this.position,
    required this.type,
    required this.numbers,
    required this.rightAnswer,
    required this.wrongCount,
    required this.outOf,
    this.wrongStudents = const [],
  });

  final int position;
  final String type;
  final List<num> numbers;
  final num rightAnswer;
  final int wrongCount;
  final int outOf;
  final List<({int studentId, String name, String? rollNo, num answerGiven})> wrongStudents;
}

/// One question in a pretend Attempt review (#82): position, type, the
/// numbers, the right answer, the answer given (null = none), the result the
/// server decided, and the time in ms (null = no answer row).
class FakeAttemptQuestion {
  const FakeAttemptQuestion(
    this.position,
    this.type,
    this.numbers,
    this.rightAnswer,
    this.answerGiven,
    this.result,
    this.timeTakenMs,
  );

  final int position;
  final String type;
  final List<num> numbers;
  final num rightAnswer;
  final num? answerGiven;
  final AttemptQuestionResult result;
  final int? timeTakenMs;
}

/// A pretend handed-in attempt for GET /attempts/:id (#82). The fixture
/// works out outOf and the totals by type from the questions, as the server
/// does.
class FakeAttemptReview {
  const FakeAttemptReview({
    required this.id,
    required this.academyId,
    required this.questions,
    this.assessmentId = 10,
    this.assessmentName = 'Weekly 14',
    this.studentId = 11,
    this.studentName = 'Asha K.',
    this.level = 2,
    this.score = 0,
    this.accuracyPercent,
    this.timeTakenSeconds = 492,
    this.rank = 1,
    this.autoSubmitted = false,
  });

  final int id;
  final int academyId;
  final List<FakeAttemptQuestion> questions;
  final int assessmentId;
  final String assessmentName;
  final int studentId;
  final String studentName;
  final int level;
  final int score;
  final num? accuracyPercent;
  final int? timeTakenSeconds;
  final int? rank;
  final bool autoSubmitted;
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
