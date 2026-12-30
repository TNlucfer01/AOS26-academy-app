// AOS26: what Home points at today (AD-36, server D-95): students to check
// on, tests that end today with students who haven't taken them, and today's
// exams. The server decides who and says why; the app only shows it.

import 'level.dart';

/// A student who missed their last tests, or whose accuracy fell.
class StudentToCheck {
  const StudentToCheck({required this.id, required this.name, required this.reasonWords, this.level = 0, this._levelName});

  final int id;
  final String name;
  final int level;
  final String? _levelName;
  String get levelName => _levelName ?? levelNameOf(level);

  /// The server's words: "Missed the last 2 tests".
  final String reasonWords;
}

class ClosingTest {
  const ClosingTest({required this.assessmentId, required this.name, required this.endsAt, required this.notTaken});

  final int assessmentId;
  final String name;
  final DateTime endsAt;

  /// Students who haven't started it.
  final int notTaken;
}

class ExamToday {
  const ExamToday({required this.competitionId, required this.name, required this.slots});

  final int competitionId;
  final String name;

  /// This academy's paid students in each slot that isn't over.
  final List<({String label, int students})> slots;
}

class HomeToday {
  const HomeToday({
    this.studentsToCheck = const [],
    this.studentsToCheckTotal = 0,
    this.closingToday = const [],
    this.examsToday = const [],
  });

  /// The first ones; [studentsToCheckTotal] counts them all.
  final List<StudentToCheck> studentsToCheck;
  final int studentsToCheckTotal;
  final List<ClosingTest> closingToday;
  final List<ExamToday> examsToday;

  factory HomeToday.fromJson(Map<String, dynamic> json) {
    final t = json['today'] as Map<String, dynamic>;
    int n(Object? v) => (v as num).toInt();
    List<Map<String, dynamic>> list(Object? v) => (v as List).cast<Map<String, dynamic>>();
    final check = t['studentsToCheck'] as Map<String, dynamic>;
    return HomeToday(
      studentsToCheckTotal: n(check['total']),
      studentsToCheck: [
        for (final s in list(check['students']))
          StudentToCheck(
            id: n(s['id']),
            name: s['name'] as String,
            level: n(s['level']),
            levelName: s['levelName'] as String?,
            reasonWords: s['reasonWords'] as String,
          ),
      ],
      closingToday: [
        for (final c in list(t['closingToday']))
          ClosingTest(
            assessmentId: n(c['assessmentId']),
            name: c['name'] as String,
            endsAt: DateTime.parse(c['endsAt'] as String),
            notTaken: n(c['notTaken']),
          ),
      ],
      examsToday: [
        for (final e in list(t['examsToday']))
          ExamToday(
            competitionId: n(e['competitionId']),
            name: e['name'] as String,
            slots: [
              for (final s in list(e['slots'])) (label: s['slotLabel'] as String, students: n(s['students'])),
            ],
          ),
      ],
    );
  }
}
