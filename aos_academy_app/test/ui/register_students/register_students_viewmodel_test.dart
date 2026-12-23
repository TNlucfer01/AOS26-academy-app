// AOS26: focused tests for RegisterStudentsViewModel slot overrides and fee math.

import 'package:aos_academy_app/data/repositories/academy_changes.dart';
import 'package:aos_academy_app/data/repositories/auth/auth_repository.dart';
import 'package:aos_academy_app/data/repositories/competitions/competitions_repository.dart';
import 'package:aos_academy_app/data/repositories/payments/payments_repository.dart';
import 'package:aos_academy_app/ui/register_students/view_models/register_students_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/services/fake_api_client.dart';
import '../../../testing/fakes/services/fake_external_link_service.dart';
import '../../../testing/fakes/services/fake_token_storage_service.dart';
import '../../../testing/models/fake_students.dart';

Future<void> _pumpMicrotasks([int ticks = 5]) async {
  for (var i = 0; i < ticks; i += 1) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('RegisterStudentsViewModel manages slot overrides and total fee', () async {
    final api = FakeApiClient();
    final auth = AuthRepository(apiClient: api, tokenStorage: FakeTokenStorageService());
    final changes = AcademyChanges();
    final competitions = CompetitionsRepository(
      apiClient: api,
      paymentsRepository: PaymentsRepository(apiClient: api, links: FakeExternalLinkService(), changes: changes),
      changes: changes,
    );
    addTearDown(() {
      competitions.dispose();
      auth.dispose();
    });
    await auth.login(email: api.academies.first.email, password: api.academies.first.password);
    api.students.add(FakeStudent(1, fakeStudent(14, 'Meena', 1)));
    api.students.add(FakeStudent(1, fakeStudent(15, 'Ravi', 1)));

    final vm = RegisterStudentsViewModel(competitionsRepository: competitions, competitionId: 1);
    await _pumpMicrotasks();
    final fee = vm.competition!.feePerStudentPaise;
    final available = vm.students.where((s) => !s.registered).take(2).toList();
    final already = vm.students.firstWhere((s) => s.registered);

    vm.toggle(already);
    expect(vm.count, 0);

    vm.toggle(available[0]);
    vm.toggle(available[1]);
    expect(vm.count, 2);
    expect(vm.totalPaise, fee * 2);

    vm.chooseSlotFor(available[0].id, 11);
    expect(vm.slotOf(available[0].id), 11);
    expect(vm.slotOf(available[1].id), vm.slotForAll);

    vm.chooseSlotForAll(12);
    expect(vm.slotOf(available[0].id), 12);
    expect(vm.slotOf(available[1].id), 12);

    vm.dispose();
  });
}
