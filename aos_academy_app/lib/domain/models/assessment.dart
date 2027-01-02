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
  const AssessmentStudent({
    required this.id,
    required this.name,
    required this.level,
    required this.levelName,
    this.rollNo,
  });

  final int id;
  final String name;
  final String? rollNo;
  final int level;
  final String levelName;

  factory AssessmentStudent.fromJson(Map<String, dynamic> json) => AssessmentStudent(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String,
        rollNo: json['rollNo'] as String?,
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
    this.suggestedName,
  });

  final int creditsLeft;
  final List<AssessmentStudent> students;
  final List<LevelMix> levels;
  final int defaultTimeLimitMinutes;
  final int maxTimeLimitMinutes;
  final List<LevelChoice> levelChoices;

  /// A name for the next test ("Test 15"), or null on an older server.
  final String? suggestedName;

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
      levelChoices: LevelChoice.listFromJson(json['levelChoices']),
      suggestedName: json['suggestedName'] as String?,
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

/// Lifecycle state of an assessment as reported by the backend.
enum AssessmentStatus {
  draft('draft'),
  sent('sent'),
  closed('closed'),

  /// One that a newer server knows and this app doesn't: its words are shown,
  /// and nothing is offered for it.
  unknown('');

  const AssessmentStatus(this.wire);
  final String wire;

  static AssessmentStatus fromWire(String value) => switch (value) {
        'draft' => AssessmentStatus.draft,
        'sent' => AssessmentStatus.sent,
        'closed' => AssessmentStatus.closed,
        _ => AssessmentStatus.unknown,
      };
}

/// Who Add students can offer (#20), and the credits left to hold.
typedef AddChoices = ({int creditsLeft, List<AssessmentStudent> students});

/// When an assessment ends or ended. One closed early ended when it was
/// closed, not at the time it was set to end.
DateTime? _endFrom(Map<String, dynamic> assessment) {
  final end = (assessment['closedAt'] ?? assessment['endsAt']) as String?;
  return end == null ? null : DateTime.parse(end);
}

/// One assessment in the list, or opened.
class Assessment {
  const Assessment({
    required this.id,
    required this.name,
    required this.status,
    required this.statusWords,
    required this.timeLimitMinutes,
    this.levels = const [],
    this.levelNames = const [],
    this.endsAt,
    this.studentCount = 0,
    this.tookCount = 0,
    this.countsByLevel = const {},
    this.students = const [],
  });

  final int id;
  final String name;

  final AssessmentStatus status;

  /// The server's words: "Draft", "Running", "Ended".
  final String statusWords;
  final int timeLimitMinutes;

  /// The levels it has a paper for, once sent (#20: only these can be added).
  final List<int> levels;
  final List<String> levelNames;

  /// When it ends, or ended.
  final DateTime? endsAt;
  final int studentCount;
  final int tookCount;

  /// Filled when one assessment is opened.
  final Map<int, QuestionCounts> countsByLevel;
  final List<AssessmentStudent> students;

  bool get draft => status == AssessmentStatus.draft;
  bool get running => status == AssessmentStatus.sent;
  bool get closed => status == AssessmentStatus.closed;

  /// Whether [student] can be added to this sent assessment: it has a paper
  /// for their level and they are not already in it.
  bool canAddStudent(AssessmentStudent student) =>
      levels.contains(student.level) && !students.any((s) => s.id == student.id);

  /// Filters [candidates] to students eligible to be added to this assessment.
  List<AssessmentStudent> addableStudents(Iterable<AssessmentStudent> candidates) => [
        for (final s in candidates)
          if (canAddStudent(s)) s,
      ];

  factory Assessment.fromJson(Map<String, dynamic> json) => Assessment(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String,
        status: AssessmentStatus.fromWire(json['status'] as String),
        statusWords: json['statusWords'] as String,
        timeLimitMinutes: (json['timeLimitMinutes'] as num).toInt(),
        levels: [for (final l in (json['levels'] as List?) ?? const []) (l as num).toInt()],
        levelNames: ((json['levelNames'] as List?) ?? const []).cast<String>(),
        endsAt: _endFrom(json),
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

  /// Student app messages to families that went (#98).
  final int messagesSent;

  factory SendResult.fromJson(Map<String, dynamic> json) => SendResult(
        assessment: Assessment.fromJson(json['assessment'] as Map<String, dynamic>),
        creditsHeld: (json['creditsHeld'] as num).toInt(),
        messagesSent: ((json['messages'] as Map<String, dynamic>?)?['sent'] as num?)?.toInt() ?? 0,
      );
}

/// What Close early did (#19).
class CloseResult {
  const CloseResult({required this.assessment, required this.creditsReturned});

  final Assessment assessment;

  /// Held credits of students who never started, back in the pool.
  final int creditsReturned;

  factory CloseResult.fromJson(Map<String, dynamic> json) => CloseResult(
        assessment: Assessment.fromJson(json['assessment'] as Map<String, dynamic>),
        creditsReturned: (json['creditsReturned'] as num).toInt(),
      );
}

/// One student's result in a level (#18).
class ResultRow {
  const ResultRow({
    required this.rank,
    required this.attemptId,
    required this.studentId,
    required this.name,
    required this.marksWords,
    this.rollNo,
    this.timeTakenSeconds,
  });

  /// Rank in the level, shared on a tie.
  final int? rank;

  /// Opens Attempt review (#82).
  final int attemptId;
  final int studentId;
  final String name;
  final String? rollNo;

  /// "46/50", from the server.
  final String marksWords;

  final int? timeTakenSeconds;

  factory ResultRow.fromJson(Map<String, dynamic> json) => ResultRow(
        rank: (json['rank'] as num?)?.toInt(),
        attemptId: (json['attemptId'] as num).toInt(),
        studentId: (json['studentId'] as num).toInt(),
        name: json['name'] as String,
        rollNo: json['rollNo'] as String?,
        marksWords: json['marksWords'] as String,
        timeTakenSeconds: (json['timeTakenSeconds'] as num?)?.toInt(),
      );
}

class LevelResults {
  const LevelResults({required this.level, required this.levelName, required this.rows});

  final int level;
  final String levelName;
  final List<ResultRow> rows;

  factory LevelResults.fromJson(Map<String, dynamic> json) => LevelResults(
        level: (json['level'] as num).toInt(),
        levelName: json['levelName'] as String,
        rows: [for (final r in json['rows'] as List<dynamic>) ResultRow.fromJson(r as Map<String, dynamic>)],
      );
}

class NotTaken {
  const NotTaken({
    required this.studentId,
    required this.name,
    required this.levelName,
    this.rollNo,
    this.started = false,
  });

  final int studentId;
  final String name;
  final String? rollNo;
  final String levelName;

  /// Taking it now (#20): only those who haven't started can be removed.
  final bool started;

  factory NotTaken.fromJson(Map<String, dynamic> json) => NotTaken(
        studentId: (json['studentId'] as num).toInt(),
        name: json['name'] as String,
        rollNo: json['rollNo'] as String?,
        levelName: json['levelName'] as String,
        started: json['started'] as bool? ?? false,
      );
}

/// A-12 Assessment results (#18, #96): tiles, by level, ranked, and Not taken yet.
class AssessmentResults {
  const AssessmentResults({
    required this.id,
    required this.name,
    required this.status,
    required this.statusWords,
    required this.took,
    required this.assigned,
    this.endsAt,
    this.average,
    this.averageWords,
    this.best,
    this.bestWords,
    this.averageTimeSeconds,
    this.levels = const [],
    this.notTaken = const [],
  });

  final int id;
  final String name;
  final AssessmentStatus status;
  final String statusWords;
  final DateTime? endsAt;
  final int took;
  final int assigned;
  final double? average;
  final String? averageWords;
  final int? best;
  final String? bestWords;
  final int? averageTimeSeconds;
  final List<LevelResults> levels;
  final List<NotTaken> notTaken;

  bool get running => status == AssessmentStatus.sent;
  bool get closed => status == AssessmentStatus.closed;
  bool get canClose => running;
  bool get canMoveEnd => running;
  bool get canAddStudents => running;
  bool get canRemind => running && notTaken.isNotEmpty;
  bool canRemove(NotTaken entry) => running && !entry.started;

  factory AssessmentResults.fromJson(Map<String, dynamic> json) {
    final a = json['assessment'] as Map<String, dynamic>;
    return AssessmentResults(
      id: (a['id'] as num).toInt(),
      name: a['name'] as String,
      status: AssessmentStatus.fromWire(a['status'] as String),
      statusWords: a['statusWords'] as String,
      endsAt: _endFrom(a),
      took: (json['took'] as num).toInt(),
      assigned: (json['assigned'] as num).toInt(),
      average: (json['average'] as num?)?.toDouble(),
      averageWords: json['averageWords'] as String?,
      best: (json['best'] as num?)?.toInt(),
      bestWords: json['bestWords'] as String?,
      averageTimeSeconds: (json['averageTimeSeconds'] as num?)?.toInt(),
      levels: [for (final l in json['levels'] as List<dynamic>) LevelResults.fromJson(l as Map<String, dynamic>)],
      notTaken: [for (final n in json['notTaken'] as List<dynamic>) NotTaken.fromJson(n as Map<String, dynamic>)],
    );
  }
}

/// The Assessments tab: the rows and a chip for each status (#137).
class AssessmentList {
  const AssessmentList({required this.assessments, this.statusChoices = defaultChoices});

  final List<Assessment> assessments;

  /// Running, Drafts and Closed, in that order, with the academy's counts.
  final List<StatusChoice> statusChoices;

  /// An older server sends no chips, so the words stand alone.
  static const defaultChoices = [
    StatusChoice(value: 'sent', words: 'Running'),
    StatusChoice(value: 'draft', words: 'Drafts'),
    StatusChoice(value: 'closed', words: 'Ended'),
  ];

  factory AssessmentList.fromJson(Map<String, dynamic> json) {
    final chips = json['statusChoices'] as List?;
    return AssessmentList(
      assessments: [
        for (final a in json['assessments'] as List<dynamic>) Assessment.fromJson(a as Map<String, dynamic>),
      ],
      statusChoices: chips == null
          ? defaultChoices
          : [
              for (final c in chips.cast<Map<String, dynamic>>())
                StatusChoice(
                  value: c['value'] as String,
                  words: c['words'] as String,
                  count: (c['count'] as num?)?.toInt(),
                ),
            ],
    );
  }
}
