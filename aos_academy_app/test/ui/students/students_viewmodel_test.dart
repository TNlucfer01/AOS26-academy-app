// AOS26: focused tests for StudentsViewModel search debouncing, out-of-order
// response races, and timer disposal.

import 'dart:async';

import 'package:aos_academy_app/data/repositories/academy_changes.dart';
import 'package:aos_academy_app/data/repositories/auth/auth_repository.dart';
import 'package:aos_academy_app/data/repositories/students/students_repository.dart';
import 'package:aos_academy_app/domain/models/student.dart';
import 'package:aos_academy_app/ui/students/view_models/students_viewmodel.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/services/fake_api_client.dart';
import '../../../testing/fakes/services/fake_token_storage_service.dart';
import '../../../testing/models/fake_students.dart';

class _RacingStudentsFakeApiClient extends FakeApiClient {
  final List<({StudentFilter filter, Completer<Result<StudentList>> completer})> pending = [];
  bool holdResponses = false;

  @override
  Future<Result<StudentList>> getStudents(StudentFilter filter) {
    if (!holdResponses) return super.getStudents(filter);
    final c = Completer<Result<StudentList>>();
    pending.add((filter: filter, completer: c));
    return c.future;
  }
}

Future<void> _pumpMicrotasks([int ticks = 5]) async {
  for (var i = 0; i < ticks; i += 1) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('StudentsViewModel debounces search and cancels timer on dispose', () async {
    final api = FakeApiClient();
    final auth = AuthRepository(apiClient: api, tokenStorage: FakeTokenStorageService());
    final students = StudentsRepository(apiClient: api, changes: AcademyChanges());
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

  test('StudentsViewModel re-queries with the latest filter when an older request finishes late', () async {
    final api = _RacingStudentsFakeApiClient();
    final auth = AuthRepository(apiClient: api, tokenStorage: FakeTokenStorageService());
    final students = StudentsRepository(apiClient: api, changes: AcademyChanges());
    addTearDown(() {
      students.dispose();
      auth.dispose();
    });
    await auth.login(email: api.academies.first.email, password: api.academies.first.password);

    final vm = StudentsViewModel(studentsRepository: students, searchDelay: Duration.zero);
    await _pumpMicrotasks();
    addTearDown(vm.dispose);

    api.holdResponses = true;
    vm.chooseLevel(1);
    await _pumpMicrotasks();
    vm.chooseLevel(2); // changes filter while level-1 request is still in flight
    await _pumpMicrotasks();

    expect(api.pending.length, 1);
    expect(api.pending.first.filter.level, 1);

    // Complete the stale request; the view model must immediately re-query for level 2.
    api.pending.removeAt(0).completer.complete(Result.ok(StudentList(
          students: [fakeStudent(11, 'Stale', 1)],
          total: 1,
          statusChoices: const [],
          levelChoices: const [],
        )));
    await _pumpMicrotasks();

    expect(api.pending.length, 1);
    expect(api.pending.first.filter.level, 2);

    api.pending.removeAt(0).completer.complete(Result.ok(StudentList(
          students: [fakeStudent(13, 'Fresh', 2)],
          total: 1,
          statusChoices: const [],
          levelChoices: const [],
        )));
    await _pumpMicrotasks();

    expect(vm.students.map((s) => s.name).toList(), ['Fresh']);
  });
}
