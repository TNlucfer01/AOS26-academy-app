// AOS26: Attempt review (AD-22, #82): one handed-in assessment attempt
// question by question, with totals by type. Matches the backend's
// GET /api/academy/attempts/:id. The server decides right / wrong / skipped;
// the app only words the sum and picks the slowest 3 (a view choice).

/// Right, wrong or skipped, as the server decided it.
enum AttemptQuestionResult {
  right('right'),
  wrong('wrong'),
  skipped('skipped');

  const AttemptQuestionResult(this.wire);
  final String wire;

  /// Anything else is shown as skipped, never as right.
  static AttemptQuestionResult fromWire(String? raw) => switch (raw) {
        'right' => AttemptQuestionResult.right,
        'wrong' => AttemptQuestionResult.wrong,
        _ => AttemptQuestionResult.skipped,
      };
}

/// "49", "0.75", "-8": whole numbers without ".0".
String formatAnswerNumber(num n) => n == n.truncate() ? n.truncate().toString() : n.toString();

/// Formats a question's [numbers] according to [type] ("45 + 12 - 8", "34 × 7", "96 ÷ 8").
String formatQuestionSum(String type, List<num> numbers) {
  if (numbers.isEmpty) return '';
  if (type == 'multiply' || type == 'divide') {
    final sign = type == 'multiply' ? '×' : '÷';
    return numbers.map(formatAnswerNumber).join(' $sign ');
  }
  final out = StringBuffer(formatAnswerNumber(numbers.first));
  for (final n in numbers.skip(1)) {
    out.write(n < 0 ? ' - ${formatAnswerNumber(-n)}' : ' + ${formatAnswerNumber(n)}');
  }
  return out.toString();
}

/// Right out of total for one question type, with the server's words.
class AttemptTypeSummary {
  const AttemptTypeSummary({
    required this.type,
    required this.typeWords,
    required this.right,
    required this.total,
  });

  final String type;
  final String typeWords;
  final int right;
  final int total;

  factory AttemptTypeSummary.fromJson(Map<String, dynamic> json) => AttemptTypeSummary(
        type: json['type'] as String,
        typeWords: json['typeWords'] as String? ?? json['type'] as String,
        right: (json['right'] as num).toInt(),
        total: (json['total'] as num).toInt(),
      );
}

class AttemptQuestion {
  const AttemptQuestion({
    required this.position,
    required this.type,
    required this.numbers,
    required this.rightAnswer,
    required this.result,
    this.answerGiven,
    this.timeTakenMs,
  });

  final int position;
  final String type;
  final List<num> numbers;
  final num rightAnswer;

  /// Null when the student gave no answer.
  final num? answerGiven;
  final AttemptQuestionResult result;

  /// Null when there is no answer row (the student never reached it).
  final int? timeTakenMs;

  /// The sum as the student saw it: add/sub numbers are signed, so
  /// [45, 12, -8] reads "45 + 12 - 8"; multiply "34 × 7"; divide "96 ÷ 8".
  String get sum => formatQuestionSum(type, numbers);

  factory AttemptQuestion.fromJson(Map<String, dynamic> json) => AttemptQuestion(
        position: (json['position'] as num).toInt(),
        type: json['type'] as String,
        numbers: [for (final n in (json['numbers'] as List<dynamic>?) ?? const []) n as num],
        rightAnswer: json['rightAnswer'] as num,
        answerGiven: json['answerGiven'] as num?,
        result: AttemptQuestionResult.fromWire(json['result'] as String?),
        timeTakenMs: (json['timeTakenMs'] as num?)?.toInt(),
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
    required this.outOf,
    required this.byType,
    required this.questions,
    this.score,
    this.accuracyPercent,
    this.timeTakenSeconds,
    this.rank,
    this.rankWords,
    this.autoSubmitted = false,
  });

  final int attemptId;
  final int assessmentId;
  final String assessmentName;
  final int studentId;
  final String studentName;
  final int level;
  final String levelName;
  final int? score;
  final int outOf;
  final double? accuracyPercent;
  final int? timeTakenSeconds;
  final int? rank;

  /// "Rank 1 in Level 2", from the server; null when not ranked.
  final String? rankWords;
  final bool autoSubmitted;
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
      score: (attempt['score'] as num?)?.toInt(),
      outOf: (attempt['outOf'] as num).toInt(),
      accuracyPercent: (attempt['accuracyPercent'] as num?)?.toDouble(),
      timeTakenSeconds: (attempt['timeTakenSeconds'] as num?)?.toInt(),
      rank: (attempt['rank'] as num?)?.toInt(),
      rankWords: attempt['rankWords'] as String?,
      autoSubmitted: attempt['autoSubmitted'] as bool? ?? false,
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
