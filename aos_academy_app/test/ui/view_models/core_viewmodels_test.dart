// AOS26: focused tests for repository invalidation, route guards, and core
// view model state machines (debounce, slot overrides, payment polling).

import 'package:aos_academy_app/data/repositories/assessments/assessments_repository_remote.dart';
import 'package:aos_academy_app/data/repositories/auth/auth_repository.dart';
import 'package:aos_academy_app/data/repositories/auth/auth_repository_remote.dart';
import 'package:aos_academy_app/data/repositories/competitions/competitions_repository_remote.dart';
import 'package:aos_academy_app/data/repositories/home/home_repository_remote.dart';
import 'package:aos_academy_app/data/repositories/payments/payments_repository_remote.dart';
import 'package:aos_academy_app/data/repositories/students/students_repository_remote.dart';
import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/routing/router.dart';
import 'package:aos_academy_app/routing/routes.dart';
import 'package:aos_academy_app/ui/payment/view_models/payment_viewmodel.dart';
import 'package:aos_academy_app/ui/register_students/view_models/register_students_viewmodel.dart';
import 'package:aos_academy_app/ui/startup/widgets/after_login_check.dart';
import 'package:aos_academy_app/ui/students/view_models/students_viewmodel.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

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
  late FakeApiClient api;
  late FakeTokenStorageService tokens;
  late FakeExternalLinkService links;
  late AuthRepositoryRemote auth;
  late StudentsRepositoryRemote students;
  late CompetitionsRepositoryRemote competitions;
  late AssessmentsRepositoryRemote assessments;
  late PaymentsRepositoryRemote payments;
  late HomeRepositoryRemote home;

  setUp(() async {
    api = FakeApiClient();
    tokens = FakeTokenStorageService();
    links = FakeExternalLinkService();
    auth = AuthRepositoryRemote(apiClient: api, tokenStorage: tokens);
    students = StudentsRepositoryRemote(apiClient: api);
    competitions = CompetitionsRepositoryRemote(apiClient: api, links: links);
    assessments = AssessmentsRepositoryRemote(apiClient: api);
    payments = PaymentsRepositoryRemote(apiClient: api, competitionsRepository: competitions);
    home = HomeRepositoryRemote(
      apiClient: api,
      authRepository: auth,
      studentsRepository: students,
      assessmentsRepository: assessments,
      competitionsRepository: competitions,
    );
    await auth.login(email: api.academies.first.email, password: api.academies.first.password);
  });

  tearDown(() {
    home.dispose();
    assessments.dispose();
    competitions.dispose();
    students.dispose();
    auth.dispose();
  });

  test('HomeRepository refreshes when students, assessments, or competitions mutate', () async {
    final before = api.homeCalls;

    await students.changeLevel([11], toLevel: 2, reason: 'Ready');
    await _pumpMicrotasks();
    expect(api.homeCalls, before + 1);

    await assessments.saveDraft(AssessmentDraft(
      name: 'Draft check',
      timeLimitMinutes: 10,
      endsAt: DateTime.utc(2027, 2, 1, 12),
      studentIds: const [11],
      countsByLevel: const {1: QuestionCounts(addSub: 10)},
    ));
    await _pumpMicrotasks();
    expect(api.homeCalls, before + 2);

    competitions.paymentSettled();
    await _pumpMicrotasks();
    expect(api.homeCalls, before + 3);
  });

  test('StudentsViewModel debounces search and cancels timer on dispose', () async {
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

  test('RegisterStudentsViewModel manages slot overrides and total fee', () async {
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

  test('PaymentViewModel notifies CompetitionsRepository once payment settles and stops polling', () async {
    await competitions.pay(1, [2]); // creates payment 500
    var notified = 0;
    competitions.addListener(() => notified += 1);

    final vm = PaymentViewModel(
      paymentsRepository: payments,
      paymentId: 500,
      every: const Duration(milliseconds: 25),
    );
    await _pumpMicrotasks();
    expect(vm.waiting, isTrue);
    expect(notified, 0);

    api.settlePayment(500);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await _pumpMicrotasks();
    expect(vm.waiting, isFalse);
    expect(notified, 1);

    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(notified, 1, reason: 'polling timer must stop once settled');
    vm.dispose();
  });

  testWidgets('onGenerateRoute guards authenticated routes and leaves forgotPassword public', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthRepository>.value(
        value: auth,
        child: MaterialApp(home: Builder(builder: (c) {
          ctx = c;
          return const SizedBox();
        })),
      ),
    );

    for (final name in [Routes.profile, Routes.changePassword, Routes.plan, Routes.addStudent]) {
      final route = onGenerateRoute(RouteSettings(name: name)) as MaterialPageRoute<dynamic>;
      expect(route.builder(ctx), isA<AfterLoginCheck>(), reason: '$name must be guarded');
    }

    final page = await api.getStudent(11) as Ok;
    final editRoute = onGenerateRoute(
      RouteSettings(name: Routes.editStudent, arguments: page.value.detail),
    ) as MaterialPageRoute<dynamic>;
    expect(editRoute.builder(ctx), isA<AfterLoginCheck>());

    final forgotRoute = onGenerateRoute(const RouteSettings(name: Routes.forgotPassword)) as MaterialPageRoute<dynamic>;
    expect(forgotRoute.builder(ctx), isNot(isA<AfterLoginCheck>()));
  });
}
