// AOS26: focused tests for RegisterStudentsViewModel slot overrides and fee math.

import 'package:aos_academy_app/data/repositories/academy_changes.dart';
import 'package:aos_academy_app/data/repositories/auth/auth_repository.dart';
import 'package:aos_academy_app/data/repositories/competitions/competitions_repository.dart';
import 'package:aos_academy_app/data/repositories/payments/payments_repository.dart';
import 'package:aos_academy_app/ui/register_students/view_models/register_students_viewmodel.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/services/fake_api_client.dart';
import '../../../testing/fakes/services/fake_external_link_service.dart';
import '../../../testing/fakes/services/fake_file_save_service.dart';
import '../../../testing/fakes/services/fake_token_storage_service.dart';
import '../../../testing/models/fake_students.dart';

Future<void> _pumpMicrotasks([int ticks = 5]) async {
  for (var i = 0; i < ticks; i += 1) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('Register and pay', () {
    late FakeApiClient api;
    late FakeExternalLinkService links;
    late RegisterStudentsViewModel vm;

    setUp(() async {
      api = FakeApiClient();
      links = FakeExternalLinkService();
      final changes = AcademyChanges();
      vm = RegisterStudentsViewModel(
        competitionsRepository: CompetitionsRepository(
          apiClient: api,
          paymentsRepository: PaymentsRepository(apiClient: api, links: links, files: FakeFileSaveService(), changes: changes),
          changes: changes,
        ),
        competitionId: 1,
      );
      final auth = AuthRepository(apiClient: api, tokenStorage: FakeTokenStorageService());
      await auth.login(email: api.academies.first.email, password: api.academies.first.password);
      api.students.add(FakeStudent(1, fakeStudent(14, 'Meena', 1)));
      await vm.load.execute();
      vm.toggle(vm.students.firstWhere((s) => s.id == 14));
      expect(vm.unsaved, isTrue);
    });

    RegisterOutcome outcome() => (vm.register.result! as Ok<RegisterOutcome>).value;

    test('opens the link and names the payment', () async {
      await vm.register.execute(true);
      expect(outcome().paymentId, isNotNull);
      expect(links.openedOverApp, hasLength(1));
      expect(vm.unsaved, isFalse);
    });

    test('Pay later opens no link and says what happens to unpaid entries', () async {
      await vm.register.execute(false);
      expect(outcome().paymentId, isNull);
      expect(outcome().message, startsWith('1 student registered. Unpaid students'));
      expect(links.openedOverApp, isEmpty);
    });

    test("registered, but the link can't be made: says both, and nothing is left unsaved", () async {
      api.refuseNoRazorpay('POST /competitions/1/pay');
      await vm.register.execute(true);
      expect(outcome().paymentId, isNull);
      expect(
        outcome().message,
        '1 student registered. Online payment is not set up. You can pay from the competition.',
      );
      expect(vm.unsaved, isFalse);
    });

    test('a refused Register opens no link and keeps the picks', () async {
      api.refuse('POST /competitions/1/registrations', code: 'SEATS_FULL', message: 'Only 0 seats left.');
      await vm.register.execute(true);
      expect(vm.registerError?.message, 'Only 0 seats left.');
      expect(api.payments, isEmpty);
      expect(vm.unsaved, isTrue);
    });

    test('a screen closed while it registers opens no payment page', () async {
      final run = vm.register.execute(true);
      vm.dispose();
      await run;
      expect(api.registerCalls, hasLength(1));
      expect(links.openedOverApp, isEmpty);
    });
  });

  test('RegisterStudentsViewModel manages slot overrides and total fee', () async {
    final api = FakeApiClient();
    final auth = AuthRepository(apiClient: api, tokenStorage: FakeTokenStorageService());
    final changes = AcademyChanges();
    final competitions = CompetitionsRepository(
      apiClient: api,
      paymentsRepository: PaymentsRepository(apiClient: api, links: FakeExternalLinkService(), files: FakeFileSaveService(), changes: changes),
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
