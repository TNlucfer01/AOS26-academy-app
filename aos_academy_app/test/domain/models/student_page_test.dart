// AOS26: the Student page's averages.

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

StudentPage _page({List<StudentResult> results = const []}) =>
    StudentPage(
      detail: const StudentDetail(
        student: Student(id: 1, name: 'Asha', level: 2, status: StudentStatus.active, statusWords: 'Active'),
      ),
      results: results,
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
}
