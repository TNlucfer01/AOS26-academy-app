// AOS26: the lower part of Home (A-05, ticket #7): Needs you, the last
// test's results, the top student per level and recent assessments.

import 'level.dart';

class WaitingStudent {
  const WaitingStudent({required this.id, required this.name, required this.level, String? levelName})
      : _levelName = levelName;

  final int id;
  final String name;
  final int level;
  final String? _levelName;

  /// The server's name for the level ("Pre-level", "Level 2").
  String get levelName => _levelName ?? levelNameOf(level);
}

class UnpaidEntries {
  const UnpaidEntries({
    required this.competitionId,
    required this.competitionName,
    required this.entries,
    required this.amountPaise,
  });

  final int competitionId;
  final String competitionName;
  final int entries;
  final int amountPaise;
}

class LevelResult {
  const LevelResult({required this.level, required this.took, this.averageAccuracy, String? levelName})
      : _levelName = levelName;

  final int level;
  final String? _levelName;
  String get levelName => _levelName ?? levelNameOf(level);
  final int took;

  /// 0 to 100, or null when nobody finished.
  final double? averageAccuracy;
}

class LastTest {
  const LastTest({required this.id, required this.name, required this.levels, this.sentAt});

  final int id;
  final String name;
  final DateTime? sentAt;
  final List<LevelResult> levels;
}

class TopStudent {
  const TopStudent({
    required this.level,
    required this.studentId,
    required this.name,
    required this.tests,
    this.averageAccuracy,
    String? levelName,
  }) : _levelName = levelName;

  final int level;
  final String? _levelName;
  String get levelName => _levelName ?? levelNameOf(level);
  final int studentId;
  final String name;
  final double? averageAccuracy;
  final int tests;
}

class RecentAssessment {
  const RecentAssessment({
    required this.id,
    required this.name,
    required this.statusWords,
    required this.running,
    required this.assigned,
    required this.took,
    this.averageScore,
  });

  final int id;
  final String name;

  /// The server's words for the status ("Running", "Closed").
  final String statusWords;
  final bool running;
  final int assigned;
  final int took;
  final double? averageScore;
}

class HomeActivity {
  const HomeActivity({
    this.waitingApproval = const [],
    this.unpaidEntries = const [],
    this.lastTest,
    this.topStudents = const [],
    this.recentAssessments = const [],
  });

  final List<WaitingStudent> waitingApproval;
  final List<UnpaidEntries> unpaidEntries;
  final LastTest? lastTest;
  final List<TopStudent> topStudents;
  final List<RecentAssessment> recentAssessments;

  bool get needsYou => waitingApproval.isNotEmpty || unpaidEntries.isNotEmpty;

  factory HomeActivity.fromJson(Map<String, dynamic> json) {
    final a = json['activity'] as Map<String, dynamic>;
    final needs = a['needsYou'] as Map<String, dynamic>? ?? const {};
    int n(Object? v) => (v as num?)?.toInt() ?? 0;
    double? d(Object? v) => (v as num?)?.toDouble();
    List<Map<String, dynamic>> list(Object? v) => ((v as List?) ?? const []).cast<Map<String, dynamic>>();
    final last = a['lastTest'] as Map<String, dynamic>?;
    return HomeActivity(
      waitingApproval: [
        for (final s in list(needs['waitingApproval']))
          WaitingStudent(
            id: n(s['id']),
            name: s['name'] as String,
            level: n(s['level']),
            levelName: s['levelName'] as String?,
          ),
      ],
      unpaidEntries: [
        for (final c in list(needs['unpaidEntries']))
          UnpaidEntries(
            competitionId: n(c['competitionId']),
            competitionName: c['competitionName'] as String,
            entries: n(c['entries']),
            amountPaise: n(c['amountPaise']),
          ),
      ],
      lastTest: last == null
          ? null
          : LastTest(
              id: n(last['id']),
              name: last['name'] as String,
              sentAt: last['sentAt'] == null ? null : DateTime.parse(last['sentAt'] as String),
              levels: [
                for (final l in list(last['levels']))
                  LevelResult(
                    level: n(l['level']),
                    levelName: l['levelName'] as String?,
                    took: n(l['took']),
                    averageAccuracy: d(l['averageAccuracy']),
                  ),
              ],
            ),
      topStudents: [
        for (final s in list(a['topStudents']))
          TopStudent(
            level: n(s['level']),
            levelName: s['levelName'] as String?,
            studentId: n(s['studentId']),
            name: s['name'] as String,
            averageAccuracy: d(s['averageAccuracy']),
            tests: n(s['tests']),
          ),
      ],
      recentAssessments: [
        for (final t in list(a['recentAssessments']))
          RecentAssessment(
            id: n(t['id']),
            name: t['name'] as String,
            statusWords: t['statusWords'] as String? ?? '',
            running: t['running'] as bool? ?? false,
            assigned: n(t['assigned']),
            took: n(t['took']),
            averageScore: d(t['averageScore']),
          ),
      ],
    );
  }
}
