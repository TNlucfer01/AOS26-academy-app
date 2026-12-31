// AOS26: widget tests for Strong and weak sums on a student's page (AD-38), run
// against the fake API client (seam 2).

import 'package:aos_academy_app/domain/models/student_sums.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openGrowth(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Students'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('student-11')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('student-tab-progress')));
    await tester.pumpAndSettle();
  }

  testWidgets('Growth shows the accuracy for each type of sum', (tester) async {
    services.api.students.first.sums = const StudentSums(
      tests: 5,
      types: [
        SumType(typeWords: 'Add/sub', right: 92, total: 100, percent: 92),
        SumType(typeWords: 'Multiply', right: 12, total: 30, percent: 40),
      ],
    );
    await openGrowth(tester);
    expect(find.text('Strong and weak sums'), findsOneWidget);
    expect(find.text('From the last 5 tests'), findsOneWidget);
    expect(find.text('92 of 100 right · 92%'), findsOneWidget);
    expect(find.text('12 of 30 right · 40%'), findsOneWidget);
    expect(find.text('Divide'), findsNothing, reason: 'never asked');
  });

  test("a type's % keeps the server's decimal", () {
    final sums = StudentSums.fromJson(const {
      'sums': {
        'tests': 5,
        'types': [
          {'typeWords': 'Divide', 'right': 11, 'total': 12, 'percent': 91.6},
        ],
      },
    });
    expect(sums.types.single.percent, 91.6);
  });

  testWidgets('no tests yet, or an older server: no card', (tester) async {
    services.api.refuse('GET /students/11/sums', status: 404, code: 'NOT_FOUND', message: 'No such page.');
    await openGrowth(tester);
    expect(find.byKey(const Key('growth-graph')), findsOneWidget);
    expect(find.byKey(const Key('student-sums')), findsNothing);
  });
}
