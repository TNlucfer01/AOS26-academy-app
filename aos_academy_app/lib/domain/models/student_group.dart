// AOS26: student groups (AD-39, server D-96), such as "Saturday 4 pm": who is
// in them and how each one is doing. A student is in one group or none.

import '../../utils/format.dart';
import 'student.dart';

int _n(Object? v) => (v as num).toInt();

/// The tests of the last 30 days, against the 30 days before.
class GroupResults {
  const GroupResults({this.averagePercent, this.beforePercent, this.taken = 0, this.missed = 0});

  /// Null without a test taken in those days.
  final double? averagePercent;
  final double? beforePercent;
  final int taken;
  final int missed;

  /// "84% average, up from 78%".
  String get words {
    final (now, before) = (averagePercent, beforePercent);
    if (now == null) return 'No marks in the last 30 days';
    final change = switch (before) {
      null => '',
      final double b when now > b => ', up from ${formatPercent(b)}',
      final double b when now < b => ', down from ${formatPercent(b)}',
      _ => ', the same as before',
    };
    return '${formatPercent(now)} average$change';
  }

  factory GroupResults.fromJson(Map<String, dynamic> json) => GroupResults(
        averagePercent: (json['averagePercent'] as num?)?.toDouble(),
        beforePercent: (json['beforePercent'] as num?)?.toDouble(),
        taken: _n(json['taken']),
        missed: _n(json['missed']),
      );
}

class StudentGroup {
  const StudentGroup({required this.id, required this.name, required this.students, required this.results});

  final int id;
  final String name;

  /// How many are in it.
  final int students;
  final GroupResults results;

  factory StudentGroup.fromJson(Map<String, dynamic> json) => StudentGroup(
        id: _n(json['id']),
        name: json['name'] as String,
        students: _n(json['students']),
        results: GroupResults.fromJson(json),
      );
}

/// Somebody who can be in a group, and the one they are in now.
class GroupCandidate {
  const GroupCandidate({
    required this.id,
    required this.name,
    required this.rollNo,
    required this.level,
    required this.levelName,
    required this.groupId,
  });

  final int id;
  final String name;
  final String rollNo;
  final int level;
  final String levelName;
  final int? groupId;

  factory GroupCandidate.fromJson(Map<String, dynamic> json) => GroupCandidate(
        id: _n(json['id']),
        name: json['name'] as String,
        rollNo: json['rollNo'] as String,
        level: _n(json['level']),
        levelName: json['levelName'] as String,
        groupId: (json['groupId'] as num?)?.toInt(),
      );
}

/// Every group of the academy, and everybody who can be in one.
class GroupList {
  GroupList({required this.groups, required this.students});

  final List<StudentGroup> groups;
  final List<GroupCandidate> students;

  late final Map<int, int?> _groupOf = {for (final s in students) s.id: s.groupId};

  /// False for an inactive student, who can't be in one.
  bool has(int studentId) => _groupOf.containsKey(studentId);

  int? groupIdOf(int studentId) => _groupOf[studentId];

  StudentGroup? group(int? id) => groups.where((g) => g.id == id).firstOrNull;

  /// For the pickers' Group list. One with nobody in it can't be picked.
  List<LevelChoice> get choices => [
        for (final g in groups)
          if (g.students > 0) LevelChoice(value: g.id, words: g.name),
      ];

  factory GroupList.fromJson(Map<String, dynamic> json) => GroupList(
        groups: [
          for (final g in (json['groups'] as List).cast<Map<String, dynamic>>()) StudentGroup.fromJson(g),
        ],
        students: [
          for (final s in (json['students'] as List).cast<Map<String, dynamic>>()) GroupCandidate.fromJson(s),
        ],
      );
}

class GroupMember {
  const GroupMember({required this.id, required this.name, required this.levelName, required this.results});

  final int id;
  final String name;
  final String levelName;
  final GroupResults results;

  factory GroupMember.fromJson(Map<String, dynamic> json) => GroupMember(
        id: _n(json['id']),
        name: json['name'] as String,
        levelName: json['levelName'] as String,
        results: GroupResults.fromJson(json),
      );
}

/// One group's page: how it is doing, and its students, the lowest average first.
class GroupPage {
  const GroupPage({required this.id, required this.name, required this.results, required this.members});

  final int id;
  final String name;
  final GroupResults results;
  final List<GroupMember> members;

  factory GroupPage.fromJson(Map<String, dynamic> json) => GroupPage(
        id: _n(json['id']),
        name: json['name'] as String,
        results: GroupResults.fromJson(json),
        members: [
          for (final s in (json['students'] as List).cast<Map<String, dynamic>>()) GroupMember.fromJson(s),
        ],
      );
}
