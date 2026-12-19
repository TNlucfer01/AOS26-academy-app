// AOS26: assessments as the Academy app sees them (ticket #16 onward). The
// academy never sees questions (D-46): only names, counts and results.

import 'student.dart';

/// How many of each type one level's paper has.
class QuestionCounts {
  const QuestionCounts({this.addSub = 0, this.multiply = 0, this.divide = 0});

  final int addSub;
  final int multiply;
  final int divide;

  int get total => addSub + multiply + divide;

  QuestionCounts copyWith({int? addSub, int? multiply, int? divide}) => QuestionCounts(
        addSub: addSub ?? this.addSub,
        multiply: multiply ?? this.multiply,
        divide: divide ?? this.divide,
      );

  Map<String, int> toJson() => {'addSub': addSub, 'multiply': multiply, 'divide': divide};

  factory QuestionCounts.fromJson(Map<String, dynamic> json) => QuestionCounts(
        addSub: (json['addSub'] as num?)?.toInt() ?? 0,
        multiply: (json['multiply'] as num?)?.toInt() ?? 0,
        divide: (json['divide'] as num?)?.toInt() ?? 0,
      );

  @override
  bool operator ==(Object other) =>
      other is QuestionCounts && other.addSub == addSub && other.multiply == multiply && other.divide == divide;

  @override
  int get hashCode => Object.hash(addSub, multiply, divide);
}

/// The question types, as the server names them.
abstract final class QuestionTypes {
  static const addSub = 'addSub';
  static const multiply = 'multiply';
  static const divide = 'divide';

  static const words = {addSub: 'Add / subtract', multiply: 'Multiply', divide: 'Divide'};
}

/// One level's usual mix and the types its bank has (AD-11).
class LevelMix {
  const LevelMix({required this.level, required this.levelName, required this.types, required this.usualMix});

  final int level;
  final String levelName;

  /// Types this level offers; boxes for the others are hidden.
  final List<String> types;
  final QuestionCounts usualMix;

  factory LevelMix.fromJson(Map<String, dynamic> json) => LevelMix(
        level: (json['level'] as num).toInt(),
        levelName: json['levelName'] as String,
        types: (json['types'] as List<dynamic>).cast<String>(),
        usualMix: QuestionCounts.fromJson(json['usualMix'] as Map<String, dynamic>),
      );
}

/// An active student the assessment can go to.
class AssessmentStudent {
  const AssessmentStudent({required this.id, required this.name, required this.level, required this.levelName});

  final int id;
  final String name;
  final int level;
  final String levelName;

  factory AssessmentStudent.fromJson(Map<String, dynamic> json) => AssessmentStudent(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String,
        level: (json['level'] as num).toInt(),
        levelName: json['levelName'] as String,
      );
}

/// What New assessment starts from.
class AssessmentForm {
  const AssessmentForm({
    required this.creditsLeft,
    required this.students,
    required this.levels,
    this.defaultTimeLimitMinutes = 10,
    this.maxTimeLimitMinutes = 120,
    this.levelChoices = const [],
  });

  final int creditsLeft;
  final List<AssessmentStudent> students;
  final List<LevelMix> levels;
  final int defaultTimeLimitMinutes;
  final int maxTimeLimitMinutes;
  final List<LevelChoice> levelChoices;

  LevelMix? mixOf(int level) => levels.where((l) => l.level == level).firstOrNull;

  factory AssessmentForm.fromJson(Map<String, dynamic> json) {
    final defaults = (json['defaults'] as Map<String, dynamic>?) ?? const {};
    return AssessmentForm(
      creditsLeft: (json['creditsLeft'] as num).toInt(),
      students: [
        for (final s in json['students'] as List<dynamic>) AssessmentStudent.fromJson(s as Map<String, dynamic>),
      ],
      levels: [for (final l in json['levels'] as List<dynamic>) LevelMix.fromJson(l as Map<String, dynamic>)],
      defaultTimeLimitMinutes: (defaults['timeLimitMinutes'] as num?)?.toInt() ?? 10,
      maxTimeLimitMinutes: (defaults['maxTimeLimitMinutes'] as num?)?.toInt() ?? 120,
      levelChoices: [
        for (final c in ((json['levelChoices'] as List?) ?? const []).cast<Map<String, dynamic>>())
          LevelChoice(value: (c['value'] as num).toInt(), words: c['words'] as String),
      ],
    );
  }
}

/// What Save as draft sends.
class AssessmentDraft {
  const AssessmentDraft({
    required this.name,
    required this.timeLimitMinutes,
    required this.endsAt,
    required this.studentIds,
    required this.countsByLevel,
  });

  final String name;
  final int timeLimitMinutes;
  final DateTime endsAt;
  final List<int> studentIds;
  final Map<int, QuestionCounts> countsByLevel;

  Map<String, dynamic> toJson() => {
        'name': name,
        'timeLimitMinutes': timeLimitMinutes,
        'endsAt': endsAt.toUtc().toIso8601String(),
        'studentIds': studentIds,
        'countsByLevel': {for (final e in countsByLevel.entries) '${e.key}': e.value.toJson()},
      };
}

/// One assessment in the list, or opened.
class Assessment {
  const Assessment({
    required this.id,
    required this.name,
    required this.status,
    required this.statusWords,
    required this.timeLimitMinutes,
    this.levelNames = const [],
    this.endsAt,
    this.studentCount = 0,
    this.tookCount = 0,
    this.countsByLevel = const {},
    this.students = const [],
  });

  final int id;
  final String name;

  /// draft | sent | closed
  final String status;

  /// The server's words: "Draft", "Running", "Closed".
  final String statusWords;
  final int timeLimitMinutes;
  final List<String> levelNames;
  final DateTime? endsAt;
  final int studentCount;
  final int tookCount;

  /// Filled when one assessment is opened.
  final Map<int, QuestionCounts> countsByLevel;
  final List<AssessmentStudent> students;

  bool get draft => status == 'draft';
  bool get running => status == 'sent';

  factory Assessment.fromJson(Map<String, dynamic> json) => Assessment(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String,
        status: json['status'] as String,
        statusWords: json['statusWords'] as String,
        timeLimitMinutes: (json['timeLimitMinutes'] as num).toInt(),
        levelNames: ((json['levelNames'] as List?) ?? const []).cast<String>(),
        endsAt: json['endsAt'] == null ? null : DateTime.parse(json['endsAt'] as String),
        studentCount: (json['studentCount'] as num?)?.toInt() ?? 0,
        tookCount: (json['tookCount'] as num?)?.toInt() ?? 0,
        countsByLevel: {
          for (final e in ((json['countsByLevel'] as Map<String, dynamic>?) ?? const {}).entries)
            int.parse(e.key): QuestionCounts.fromJson(e.value as Map<String, dynamic>),
        },
        students: [
          for (final s in (json['students'] as List<dynamic>?) ?? const [])
            AssessmentStudent.fromJson(s as Map<String, dynamic>),
        ],
      );
}

/// What Send did (#17).
class SendResult {
  const SendResult({required this.assessment, required this.creditsHeld, this.messagesSent = 0});

  final Assessment assessment;

  /// One credit per student, held until each takes it or it closes.
  final int creditsHeld;

  /// Messages to parents that went (WhatsApp and email).
  final int messagesSent;

  factory SendResult.fromJson(Map<String, dynamic> json) => SendResult(
        assessment: Assessment.fromJson(json['assessment'] as Map<String, dynamic>),
        creditsHeld: (json['creditsHeld'] as num).toInt(),
        messagesSent: ((json['messages'] as Map<String, dynamic>?)?['sent'] as num?)?.toInt() ?? 0,
      );
}
