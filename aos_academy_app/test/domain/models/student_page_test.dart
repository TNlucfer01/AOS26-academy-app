// AOS26: the Student page's averages and which certificate goes with which
// level change.

import 'package:aos_academy_app/domain/models/student.dart';
import 'package:aos_academy_app/domain/models/student_page.dart';
import 'package:flutter_test/flutter_test.dart';

StudentResult _result({int? score, double? accuracy, int outOf = 50}) => StudentResult(
      attemptId: 1,
      assessmentId: 1,
      name: 'Weekly',
      takenAt: DateTime(2026, 12, 1),
      levelName: 'Level 2',
      outOf: outOf,
      score: score,
      accuracyPercent: accuracy,
    );

StudentCertificate _certificate(int id, String title) =>
    StudentCertificate(id: id, title: title, levelName: 'Level 2', createdAt: DateTime(2026, 12, 1));

LevelChange _change(String to) =>
    LevelChange(fromLevelName: 'Level 1', toLevelName: to, changedAt: DateTime(2026, 12, 1));

StudentPage _page({
  List<StudentResult> results = const [],
  List<StudentCertificate> certificates = const [],
  List<LevelChange> levelHistory = const [],
}) =>
    StudentPage(
      detail: const StudentDetail(
        student: Student(id: 1, name: 'Asha', level: 2, status: StudentStatus.active, statusWords: 'Active'),
      ),
      results: results,
      certificates: certificates,
      levelHistory: levelHistory,
    );

void main() {
  test('averages count only the tests that have the number', () {
    final page = _page(results: [
      _result(score: 40, accuracy: 80),
      _result(score: 45),
      _result(accuracy: 90, outOf: 0),
    ]);
    expect(page.averageScore, 42.5);
    expect(page.averageAccuracy, 85);
    expect(_page().averageScore, isNull);
    expect(_page().averageAccuracy, isNull);
  });

  test('each promotion takes one certificate, and the rest are listed apart', () {
    final page = _page(
      levelHistory: [_change('Level 2'), _change('Level 2'), _change('Level 3')],
      certificates: [_certificate(1, 'Promoted to Level 2'), _certificate(2, 'Winter Cup')],
    );
    expect([for (final row in page.levelChanges) row.certificate?.id], [1, null, null]);
    expect([for (final c in page.otherCertificates) c.id], [2]);
  });
}
