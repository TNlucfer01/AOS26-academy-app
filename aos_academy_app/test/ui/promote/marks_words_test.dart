// AOS26: how the Promote list words a student's marks (A-13).

import 'package:aos_academy_app/domain/models/promote.dart';
import 'package:aos_academy_app/ui/promote/widgets/promote_screen.dart';
import 'package:flutter_test/flutter_test.dart';

PromoteStudent _student({double? accuracy, double? score, double? outOf, int tests = 2}) => PromoteStudent(
      id: 1,
      name: 'Asha',
      level: 2,
      levelName: 'Level 2',
      tests: tests,
      canPromote: true,
      averageAccuracy: accuracy,
      averageScore: score,
      averageOutOf: outOf,
    );

void main() {
  test('marks out of the paper, as the prototype shows them', () {
    expect(marksWords(_student(accuracy: 92, score: 46, outOf: 50)), 'Average 46/50 over 2 tests');
    expect(marksWords(_student(accuracy: 85, score: 42.5, outOf: 50)), 'Average 42.5/50 over 2 tests');
    expect(marksWords(_student(accuracy: 90, score: 45, outOf: 50, tests: 1)), 'Average 45/50 over 1 test');
  });

  test('falls back to the % when the papers are not known', () {
    expect(marksWords(_student(accuracy: 80)), '80% average over 2 tests');
    expect(marksWords(_student(accuracy: 80, score: 4, outOf: 0)), '80% average over 2 tests');
  });

  test('a % is rounded down: 99.97 is not 100', () {
    expect(marksWords(_student(accuracy: 99.97)), '99.9% average over 2 tests');
    expect(marksWords(_student(accuracy: 64.1)), '64.1% average over 2 tests');
  });

  test('no tests yet', () {
    expect(marksWords(_student(tests: 0)), 'No tests yet');
  });
}
