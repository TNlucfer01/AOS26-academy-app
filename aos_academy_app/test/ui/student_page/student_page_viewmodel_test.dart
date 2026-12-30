// AOS26: StudentPageViewModel decides whether Archive is refused or confirmed.

import 'package:aos_academy_app/data/repositories/academy_changes.dart';
import 'package:aos_academy_app/data/repositories/students/students_repository.dart';
import 'package:aos_academy_app/domain/models/student.dart';
import 'package:aos_academy_app/domain/models/student_page.dart';
import 'package:aos_academy_app/ui/student_page/view_models/student_page_viewmodel.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/services/fake_api_client.dart';

/// Answers every student page with [canArchive].
class _DecisionFakeApiClient extends FakeApiClient {
  _DecisionFakeApiClient(this.canArchive);

  final StudentDecision canArchive;

  @override
  Future<Result<StudentPage>> getStudent(int id) async => Result.ok(
        StudentPage(
          detail: StudentDetail(
            student: Student(id: id, name: 'Asha', level: 2, status: StudentStatus.active, statusWords: 'Active'),
          ),
          canArchive: canArchive,
        ),
      );
}

Future<String?> _refusalFor(StudentDecision canArchive) async {
  final students = StudentsRepository(apiClient: _DecisionFakeApiClient(canArchive), changes: AcademyChanges());
  addTearDown(students.dispose);
  final vm = StudentPageViewModel(studentsRepository: students, studentId: 13);
  addTearDown(vm.dispose);
  await vm.load.execute(); // Joins the load the view model already started.
  expect(vm.page, isNotNull);
  return vm.archiveRefusal;
}

void main() {
  test('no refusal when the server allows the archive', () async {
    expect(await _refusalFor(const StudentDecision(ok: true)), isNull);
  });

  test("a refusal keeps the server's reason", () async {
    expect(
      await _refusalFor(const StudentDecision(ok: false, reason: 'Asha has a paid place.')),
      'Asha has a paid place.',
    );
  });

  test('a refusal without a reason gets fallback words', () async {
    const fallback = "This student can't be made inactive right now. Please try again later.";
    expect(await _refusalFor(const StudentDecision(ok: false)), fallback);
    expect(await _refusalFor(const StudentDecision(ok: false, reason: '')), fallback);
  });
}
