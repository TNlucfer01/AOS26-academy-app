// AOS26: a student of the logged-in academy, as the Students list shows it
// (A-06, ticket #8).

import 'level.dart';

class Student {
  const Student({
    required this.id,
    required this.name,
    required this.level,
    required this.status,
    required this.statusWords,
    this.rollNo,
    String? levelName,
  }) : _levelName = levelName;

  final int id;
  final String name;

  /// 0 is Pre-level, then 1 to 8.
  final int level;
  final String? _levelName;

  /// The server's name for the level ("Pre-level", "Level 2").
  String get levelName => _levelName ?? levelNameOf(level);

  /// waiting_approval | active
  final String status;

  /// The server's words for the status (D-74).
  final String statusWords;
  final String? rollNo;

  bool get waitingApproval => status == 'waiting_approval';

  factory Student.fromJson(Map<String, dynamic> json) => Student(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String,
        level: (json['level'] as num).toInt(),
        levelName: json['levelName'] as String?,
        status: json['status'] as String,
        statusWords: json['statusWords'] as String? ?? json['status'] as String,
        rollNo: json['rollNo'] as String?,
      );
}

/// One status chip: the code to filter by and the server's words for it.
class StatusChoice {
  const StatusChoice({required this.value, required this.words});

  final String value;
  final String words;
}

/// One level chip: the level and the server's name for it.
class LevelChoice {
  const LevelChoice({required this.value, required this.words});

  final int value;
  final String words;
}

class StudentList {
  const StudentList({
    required this.students,
    required this.total,
    required this.statusChoices,
    this.levelChoices = const [],
  });

  final List<Student> students;
  final int total;
  final List<StatusChoice> statusChoices;
  final List<LevelChoice> levelChoices;

  factory StudentList.fromJson(Map<String, dynamic> json) => StudentList(
        students: [
          for (final s in (json['students'] as List).cast<Map<String, dynamic>>()) Student.fromJson(s),
        ],
        total: (json['total'] as num?)?.toInt() ?? 0,
        statusChoices: [
          for (final c in ((json['statusChoices'] as List?) ?? const []).cast<Map<String, dynamic>>())
            StatusChoice(value: c['value'] as String, words: c['words'] as String),
        ],
        levelChoices: [
          for (final c in ((json['levelChoices'] as List?) ?? const []).cast<Map<String, dynamic>>())
            LevelChoice(value: (c['value'] as num).toInt(), words: c['words'] as String),
        ],
      );
}

/// What the Students list is narrowed to.
class StudentFilter {
  const StudentFilter({this.search = '', this.level, this.status});

  final String search;
  final int? level;
  final String? status;

  Map<String, String> toQuery() => {
        if (search.trim().isNotEmpty) 'search': search.trim(),
        if (level != null) 'level': '$level',
        if (status != null) 'status': status!,
      };
}
