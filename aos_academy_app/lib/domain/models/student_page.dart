// AOS26: A-08 Student page (ticket #10): every detail, the marks history for
// the growth graph and table, certificates and level changes.

import 'student.dart';

class StudentDetail {
  const StudentDetail({
    required this.student,
    this.fatherName,
    this.motherName,
    this.parentPhone,
    this.whatsapp,
    this.email,
    this.username,
    this.hasLogin = false,
    this.archivedAt,
  });

  final Student student;
  final String? fatherName;
  final String? motherName;
  final String? parentPhone;
  final String? whatsapp;
  final String? email;
  final String? username;
  final bool hasLogin;

  /// When the student was archived (#92); null unless Archived.
  final DateTime? archivedAt;

  factory StudentDetail.fromJson(Map<String, dynamic> json) => StudentDetail(
        student: Student.fromJson(json),
        fatherName: json['fatherName'] as String?,
        motherName: json['motherName'] as String?,
        parentPhone: json['parentPhone'] as String?,
        whatsapp: json['whatsapp'] as String?,
        email: json['email'] as String?,
        username: json['username'] as String?,
        hasLogin: json['hasLogin'] as bool? ?? false,
        archivedAt: switch (json['archivedAt']) {
          final String at => DateTime.parse(at),
          _ => null,
        },
      );
}

/// One finished test (oldest first in the list).
class StudentResult {
  const StudentResult({
    required this.attemptId,
    required this.assessmentId,
    required this.name,
    required this.takenAt,
    required this.levelName,
    required this.outOf,
    this.score,
    this.accuracyPercent,
    this.timeTakenSeconds,
    this.autoSubmitted = false,
  });

  /// Opens Attempt review (#82).
  final int attemptId;
  final int assessmentId;
  final String name;
  final DateTime takenAt;

  /// The level the student was in when they took it.
  final String levelName;
  final int? score;
  final int outOf;
  final double? accuracyPercent;
  final int? timeTakenSeconds;
  final bool autoSubmitted;

  factory StudentResult.fromJson(Map<String, dynamic> json) => StudentResult(
        attemptId: (json['attemptId'] as num).toInt(),
        assessmentId: (json['assessmentId'] as num).toInt(),
        name: json['name'] as String,
        takenAt: DateTime.parse(json['takenAt'] as String),
        levelName: json['levelName'] as String? ?? '',
        score: (json['score'] as num?)?.toInt(),
        outOf: (json['outOf'] as num?)?.toInt() ?? 0,
        accuracyPercent: (json['accuracyPercent'] as num?)?.toDouble(),
        timeTakenSeconds: (json['timeTakenSeconds'] as num?)?.toInt(),
        autoSubmitted: json['autoSubmitted'] as bool? ?? false,
      );
}

class StudentCertificate {
  const StudentCertificate({
    required this.id,
    required this.title,
    required this.levelName,
    required this.createdAt,
    this.rankInLevel,
    this.fileUrl,
  });

  final int id;
  final String title;
  final String levelName;
  final int? rankInLevel;
  final String? fileUrl;
  final DateTime createdAt;

  factory StudentCertificate.fromJson(Map<String, dynamic> json) => StudentCertificate(
        id: (json['id'] as num).toInt(),
        title: json['title'] as String,
        levelName: json['levelName'] as String? ?? '',
        rankInLevel: (json['rankInLevel'] as num?)?.toInt(),
        fileUrl: json['fileUrl'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class LevelChange {
  const LevelChange({required this.fromLevelName, required this.toLevelName, required this.changedAt, this.note});

  final String fromLevelName;
  final String toLevelName;
  final String? note;
  final DateTime changedAt;

  factory LevelChange.fromJson(Map<String, dynamic> json) => LevelChange(
        fromLevelName: json['fromLevelName'] as String,
        toLevelName: json['toLevelName'] as String,
        note: json['note'] as String?,
        changedAt: DateTime.parse(json['changedAt'] as String),
      );
}

/// May the academy delete, archive or unarchive this student, and if not,
/// the server's reason (D-72).
class StudentDecision {
  const StudentDecision({required this.ok, this.reason});

  final bool ok;
  final String? reason;

  static StudentDecision fromJson(Object? raw) => switch (raw) {
        final Map<String, dynamic> d => StudentDecision(ok: d['ok'] as bool? ?? false, reason: d['reason'] as String?),
        _ => const StudentDecision(ok: true),
      };
}

class StudentPage {
  const StudentPage({
    required this.detail,
    this.results = const [],
    this.certificates = const [],
    this.levelHistory = const [],
    this.canDelete = const StudentDecision(ok: true),
    this.canArchive = const StudentDecision(ok: true),
    this.canUnarchive = const StudentDecision(ok: false),
  });

  final StudentDetail detail;
  final StudentDecision canDelete;

  /// Archive / Unarchive (#92, AD-21): the server decides, with a reason.
  final StudentDecision canArchive;
  final StudentDecision canUnarchive;
  final List<StudentResult> results;
  final List<StudentCertificate> certificates;
  final List<LevelChange> levelHistory;

  /// Average marks over the tests that have them, or null with none.
  double? get averageScore => _mean([for (final r in results) if (r.score != null && r.outOf > 0) r.score!]);

  double? get averageAccuracy =>
      _mean([for (final r in results) if (r.accuracyPercent != null) r.accuracyPercent!]);

  static double? _mean(List<num> values) =>
      values.isEmpty ? null : values.reduce((a, b) => a + b) / values.length;

  /// Each level change with the certificate its promotion earned, if any.
  /// The server sends no link between the two, so the certificate's title
  /// ("Promoted to Level 3") is what pairs them. One certificate is used once.
  List<({LevelChange change, StudentCertificate? certificate})> get levelChanges {
    final used = <int>{};
    final rows = <({LevelChange change, StudentCertificate? certificate})>[];
    for (final change in levelHistory) {
      StudentCertificate? match;
      for (final c in certificates) {
        if (!used.contains(c.id) && c.title == 'Promoted to ${change.toLevelName}') {
          match = c;
          used.add(c.id);
          break;
        }
      }
      rows.add((change: change, certificate: match));
    }
    return rows;
  }

  /// The certificates no level change claimed (competitions).
  List<StudentCertificate> get otherCertificates {
    final claimed = {for (final row in levelChanges) row.certificate?.id};
    return [
      for (final c in certificates)
        if (!claimed.contains(c.id)) c,
    ];
  }

  factory StudentPage.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> list(String key) => ((json[key] as List?) ?? const []).cast<Map<String, dynamic>>();
    return StudentPage(
      detail: StudentDetail.fromJson(json['student'] as Map<String, dynamic>),
      results: [for (final r in list('results')) StudentResult.fromJson(r)],
      certificates: [for (final c in list('certificates')) StudentCertificate.fromJson(c)],
      levelHistory: [for (final h in list('levelHistory')) LevelChange.fromJson(h)],
      canDelete: StudentDecision.fromJson(json['canDelete']),
      canArchive: StudentDecision.fromJson(json['canArchive']),
      // An older server sends no canUnarchive: nothing is archived there.
      canUnarchive: json['canUnarchive'] == null
          ? const StudentDecision(ok: false)
          : StudentDecision.fromJson(json['canUnarchive']),
    );
  }
}
