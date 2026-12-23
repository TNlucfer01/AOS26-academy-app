// AOS26: proves that the route and tab lifecycle seam disposes ChangeNotifier
// view models when their screen is popped or the academy logs out.

import 'package:aos_academy_app/data/repositories/competitions/competitions_repository.dart';
import 'package:aos_academy_app/data/repositories/payments/payments_repository.dart';
import 'package:aos_academy_app/data/repositories/students/students_repository.dart';
import 'package:aos_academy_app/domain/models/competition.dart';
import 'package:aos_academy_app/domain/models/payment.dart';
import 'package:aos_academy_app/domain/models/student_page.dart';
import 'package:aos_academy_app/ui/assessments/view_models/assessments_viewmodel.dart';
import 'package:aos_academy_app/ui/competitions/view_models/competitions_viewmodel.dart';
import 'package:aos_academy_app/ui/home/view_models/home_viewmodel.dart';
import 'package:aos_academy_app/ui/shell/view_models/shell_viewmodel.dart';
import 'package:aos_academy_app/ui/shell/widgets/app_shell.dart';
import 'package:aos_academy_app/ui/students/view_models/students_viewmodel.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../testing/actions.dart';
import '../../testing/app.dart';
import '../../testing/fakes/services/fake_api_client.dart';

class _CountingFakeApiClient extends FakeApiClient {
  int getStudentCalls = 0;
  int getCompetitionEntriesCalls = 0;
  int getPaymentCalls = 0;

  @override
  Future<Result<StudentPage>> getStudent(int id) {
    getStudentCalls += 1;
    return super.getStudent(id);
  }

  @override
  Future<Result<CompetitionEntries>> getCompetitionEntries(int competitionId) {
    getCompetitionEntriesCalls += 1;
    return super.getCompetitionEntries(competitionId);
  }

  @override
  Future<Result<AcademyPayment>> getPayment(int id) {
    getPaymentCalls += 1;
    return super.getPayment(id);
  }
}

void main() {
  late _CountingFakeApiClient api;
  late FakeServices services;

  setUp(() {
    api = _CountingFakeApiClient();
    services = FakeServices(api: api);
  });

  Future<BuildContext> logInAndGetShellContext(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    return tester.element(find.byType(AppShell));
  }

  testWidgets('popping StudentPageScreen stops later repository updates from reloading it', (tester) async {
    final shell = await logInAndGetShellContext(tester);
    final students = shell.read<StudentsRepository>();

    await tester.tap(find.widgetWithText(NavigationDestination, 'Students'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('student-11')));
    await tester.pumpAndSettle();
    expect(api.getStudentCalls, 1);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await students.changeLevel([11], toLevel: 2, reason: 'Ready');
    await tester.pumpAndSettle();
    expect(api.getStudentCalls, 1, reason: 'the popped StudentPageViewModel must be disposed');
  });

  testWidgets('popping CompetitionScreen stops later repository updates from reloading it', (tester) async {
    final shell = await logInAndGetShellContext(tester);
    final competitions = shell.read<CompetitionsRepository>();

    await tester.tap(find.widgetWithText(NavigationDestination, 'Competitions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-1')));
    await tester.pumpAndSettle();
    expect(api.getCompetitionEntriesCalls, 1);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await competitions.pay(1, [2]); // creates payment 500
    api.settlePayment(500);
    await shell.read<PaymentsRepository>().getPayment(500);
    await tester.pumpAndSettle();
    expect(api.getCompetitionEntriesCalls, 1, reason: 'the popped CompetitionViewModel must be disposed');
  });

  testWidgets('popping PaymentScreen stops its polling timer', (tester) async {
    await logInAndGetShellContext(tester);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Competitions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-pay')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pay-confirm')));
    for (var i = 0; i < 5; i += 1) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Waiting for payment'), findsOneWidget);
    final callsWhileOpen = api.getPaymentCalls;
    expect(callsWhileOpen, greaterThanOrEqualTo(1));

    Navigator.of(tester.element(find.byKey(const Key('payment-state')))).pop();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
    expect(api.getPaymentCalls, callsWhileOpen, reason: 'the popped PaymentViewModel must cancel its timer');
  });

  testWidgets('logging out disposes the 5 shell view models', (tester) async {
    final shell = await logInAndGetShellContext(tester);
    final shellVm = shell.read<ShellViewModel>();
    final homeVm = shell.read<HomeViewModel>();
    final studentsVm = shell.read<StudentsViewModel>();
    final assessmentsVm = shell.read<AssessmentsViewModel>();
    final competitionsVm = shell.read<CompetitionsViewModel>();

    await tester.tap(find.byKey(const Key('profile-icon')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-logout')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-email')), findsOneWidget);

    for (final vm in <ChangeNotifier>[shellVm, homeVm, studentsVm, assessmentsVm, competitionsVm]) {
      expect(() => vm.addListener(() {}), throwsFlutterError, reason: '${vm.runtimeType} must be disposed on logout');
    }
  });
}
