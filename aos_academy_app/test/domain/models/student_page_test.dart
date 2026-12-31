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

StudentDetail _detail({String? father, String? mother, String? phone, String? whatsapp}) => StudentDetail(
      student: const Student(id: 1, name: 'Asha', level: 2, status: StudentStatus.active, statusWords: 'Active'),
      fatherName: father,
      motherName: mother,
      parentPhone: phone,
      whatsapp: whatsapp,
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

  test("the average is the server's, and never more than the real one", () {
    Map<String, dynamic> result(double percent) => {
          'attemptId': 1,
          'assessmentId': 1,
          'name': 'Weekly',
          'takenAt': '2026-12-01T05:00:00.000Z',
          'levelName': 'Level 2',
          'outOf': 50,
          'accuracyPercent': percent,
        };
    Map<String, dynamic> json(List<double> percents) => {
          'student': {'id': 1, 'name': 'Asha', 'level': 2, 'status': 'active', 'statusWords': 'Active'},
          'results': [for (final p in percents) result(p)],
          'canDelete': {'ok': true},
          'canArchive': {'ok': true},
        };
    final page = StudentPage.fromJson({...json([79.5, 80]), 'averageAccuracyPercent': 79.7});
    expect(page.averageAccuracy, 79.7);
    // An older server sends no average: ours is rounded down too.
    expect(StudentPage.fromJson(json([79.5, 80])).averageAccuracy, 79.7);
    expect(StudentPage.fromJson(json([64.1, 64.1])).averageAccuracy, 64.1);
  });

  test('parent is the father, else the mother; empty counts as missing', () {
    expect(_detail(father: 'Kumar', mother: 'Devi').parent, 'Kumar');
    expect(_detail(father: '', mother: 'Devi').parent, 'Devi');
    expect(_detail(mother: 'Devi').parent, 'Devi');
    expect(_detail(father: '', mother: '').parent, isNull);
  });

  test('phone and WhatsApp each fall back to the other number', () {
    final both = _detail(phone: '111', whatsapp: '222');
    expect((both.phone, both.whatsappNumber), ('111', '222'));
    final onlyPhone = _detail(phone: '111', whatsapp: '');
    expect((onlyPhone.phone, onlyPhone.whatsappNumber), ('111', '111'));
    final onlyWhatsApp = _detail(phone: '', whatsapp: '222');
    expect((onlyWhatsApp.phone, onlyWhatsApp.whatsappNumber), ('222', '222'));
    final none = _detail(phone: '');
    expect((none.phone, none.whatsappNumber), (null, null));
  });

  test('accuracy bands change at 75 and 50', () {
    expect(_result(accuracy: 75).accuracyBand, AccuracyBand.good);
    expect(_result(accuracy: 74.9).accuracyBand, AccuracyBand.warning);
    expect(_result(accuracy: 50).accuracyBand, AccuracyBand.warning);
    expect(_result(accuracy: 49.9).accuracyBand, AccuracyBand.danger);
    expect(_result().accuracyBand, isNull);
  });
}
