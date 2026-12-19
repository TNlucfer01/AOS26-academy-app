// AOS26: focused tests for StudentsViewModel search debouncing and disposal.

import 'package:aos_academy_app/data/repositories/auth/auth_repository_remote.dart';
import 'package:aos_academy_app/data/repositories/students/students_repository_remote.dart';
import 'package:aos_academy_app/ui/students/view_models/students_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/services/fake_api_client.dart';
import '../../../testing/fakes/services/fake_token_storage_service.dart';

Future<void> _pumpMicrotasks([int ticks = 5]) async {
  for (var i = 0; i < ticks; i += 1) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('StudentsViewModel debounces search and cancels timer on dispose', () async {
    final api = FakeApiClient();
    final auth = AuthRepositoryRemote(apiClient: api, tokenStorage: FakeTokenStorageService());
    final students = StudentsRepositoryRemote(apiClient: api);
    addTearDown(() {
      students.dispose();
      auth.dispose();
    });
    await auth.login(email: api.academies.first.email, password: api.academies.first.password);

    final vm = StudentsViewModel(
      studentsRepository: students,
      searchDelay: const Duration(milliseconds: 30),
    );
    await _pumpMicrotasks();
    final queriesAfterInit = api.studentQueries.length;

    vm.search('a');
    vm.search('an');
    vm.search('anu');
    await Future<void>.delayed(const Duration(milliseconds: 60));
    await _pumpMicrotasks();
    expect(api.studentQueries.length, queriesAfterInit + 1);
    expect(api.studentQueries.last.search, 'anu');

    vm.search('cancelled');
    vm.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(api.studentQueries.length, queriesAfterInit + 1);
  });
}
