// AOS26: Attempt review (AD-22, #82): one assessment attempt question by
// question, with totals by type and the slowest 3 marked.

enum AttemptQuestionStatus {
  right('right'),
  wrong('wrong'),
  skipped('skipped');

  const AttemptQuestionStatus(this.wire);
  final String wire;

  static AttemptQuestionStatus fromWire(String? raw) => switch (raw) {
        'right' => AttemptQuestionStatus.right,
        'wrong' => AttemptQuestionStatus.wrong,
        _ => AttemptQuestionStatus.skipped,
      };
}

class AttemptTypeSummary {
  const AttemptTypeSummary({
    required this.type,
    required this.label,
    required this.right,
    required this.total,
  });

  final String type;
  final String label;
  final int right;
  final int total;

  factory AttemptTypeSummary.fromJson(Map<String, dynamic> json) => AttemptTypeSummary(
        type: json['type'] as String,
        label: json['label'] as String,
        right: (json['right'] as num).toInt(),
        total: (json['total'] as num).toInt(),
      );
}

class AttemptQuestion {
  const AttemptQuestion({
    required this.id,
    required this.position,
    required this.type,
    required this.sum,
    required this.rightAnswer,
    required this.status,
    required this.timeTakenMs,
    required this.slow,
    this.answerGiven,
  });

  final int id;
  final int position;
  final String type;
  final String sum;
  final String rightAnswer;
  final String? answerGiven;
  final AttemptQuestionStatus status;
  final int timeTakenMs;
  final bool slow;

  factory AttemptQuestion.fromJson(Map<String, dynamic> json) => AttemptQuestion(
        id: (json['id'] as num).toInt(),
        position: (json['position'] as num).toInt(),
        type: json['type'] as String,
        sum: json['sum'] as String,
        rightAnswer: json['rightAnswer'] as String,
        answerGiven: json['answerGiven'] as String?,
        status: AttemptQuestionStatus.fromWire(json['status'] as String?),
        timeTakenMs: (json['timeTakenMs'] as num?)?.toInt() ?? 0,
        slow: json['slow'] as bool? ?? false,
      );
}

class AttemptReview {
  const AttemptReview({
    required this.attemptId,
    required this.assessmentId,
    required this.assessmentName,
    required this.studentId,
    required this.studentName,
    required this.level,
    required this.levelName,
    required this.score,
    required this.outOf,
    required this.rank,
    required this.rankWords,
    required this.byType,
    required this.questions,
    this.accuracyPercent,
    this.timeTakenSeconds,
  });

  final int attemptId;
  final int assessmentId;
  final String assessmentName;
  final int studentId;
  final String studentName;
  final int level;
  final String levelName;
  final int score;
  final int outOf;
  final double? accuracyPercent;
  final int? timeTakenSeconds;
  final int rank;
  final String rankWords;
  final List<AttemptTypeSummary> byType;
  final List<AttemptQuestion> questions;

  factory AttemptReview.fromJson(Map<String, dynamic> json) {
    final attempt = json['attempt'] as Map<String, dynamic>;
    return AttemptReview(
      attemptId: (attempt['id'] as num).toInt(),
      assessmentId: (attempt['assessmentId'] as num).toInt(),
      assessmentName: attempt['assessmentName'] as String,
      studentId: (attempt['studentId'] as num).toInt(),
      studentName: attempt['studentName'] as String,
      level: (attempt['level'] as num).toInt(),
      levelName: attempt['levelName'] as String,
      score: (attempt['score'] as num).toInt(),
      outOf: (attempt['outOf'] as num).toInt(),
      accuracyPercent: (attempt['accuracyPercent'] as num?)?.toDouble(),
      timeTakenSeconds: (attempt['timeTakenSeconds'] as num?)?.toInt(),
      rank: (attempt['rank'] as num).toInt(),
      rankWords: attempt['rankWords'] as String,
      byType: [
        for (final t in (json['byType'] as List<dynamic>?) ?? const [])
          AttemptTypeSummary.fromJson(t as Map<String, dynamic>),
      ],
      questions: [
        for (final q in (json['questions'] as List<dynamic>?) ?? const [])
          AttemptQuestion.fromJson(q as Map<String, dynamic>),
      ],
    );
  }
}
