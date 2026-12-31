// AOS26: after Delete the student page asks for nothing more (review of
// 31 Dec 2026, card 74): the student is gone, so the answer would be a 404.

import 'package:aos_academy_app/data/repositories/academy_changes.dart';
import 'package:aos_academy_app/data/repositories/auth/auth_repository.dart';
import 'package:aos_academy_app/data/repositories/students/students_repository.dart';
import 'package:aos_academy_app/ui/student_page/view_models/student_page_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/services/fake_api_client.dart';
import '../../../testing/fakes/services/fake_token_storage_service.dart';

void main() {
  test('the page of a deleted student is not asked for again', () async {
    final api = FakeApiClient();
    final auth = AuthRepository(apiClient: api, tokenStorage: FakeTokenStorageService());
    await auth.login(email: 'sri@abacus.test', password: 'right password');
    final students = StudentsRepository(apiClient: api, changes: AcademyChanges());
    final vm = StudentPageViewModel(studentsRepository: students, studentId: 13);
    addTearDown(vm.dispose);
    await vm.load.execute();
    expect(vm.page, isNotNull);

    await vm.delete.execute(vm.page!.detail.student.name);
    expect(vm.delete.completed, isTrue);
    for (var i = 0; i < 10; i += 1) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(vm.loadError, isNull);
    expect(api.lastAnswer?.statusCode, lessThan(400));
  });
}
