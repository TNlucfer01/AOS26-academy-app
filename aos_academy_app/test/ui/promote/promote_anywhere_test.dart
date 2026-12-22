// AOS26: Promote from picked rows on Students and from a results screen
// (#136), with the same dialog and route as the Promote tab.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openTabNamed(WidgetTester tester, String tab) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, tab));
    await tester.pumpAndSettle();
  }

  testWidgets('picked students on Students: Promote asks once, then moves them up', (tester) async {
    await openTabNamed(tester, 'Students');
    await tester.longPress(find.byKey(const Key('student-11')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('student-13')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('students-promote')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('promote-dialog')), findsOneWidget);
    expect(find.text('Each family gets a message in the Student app.'), findsOneWidget);
    expect(find.text('Promote 2'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('promote-reason')), 'Term 1 results');
    await tester.tap(find.byKey(const Key('promote-confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('promote-dialog')), findsNothing);
    expect(find.text('2 students promoted.'), findsOneWidget);
    expect(services.api.promotes.single.studentIds, [11, 13]);
    expect(find.byKey(const Key('students-selection')), findsNothing, reason: 'picking ends');
  });

  testWidgets('a results screen: Promote offers those who took the test', (tester) async {
    await openTabNamed(tester, 'Assessments');
    await tester.tap(find.byKey(const Key('assessment-10')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('results-promote')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('promote-dialog')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('promote-reason')), 'Passed');
    await tester.tap(find.byKey(const Key('promote-confirm')));
    await tester.pumpAndSettle();
    expect(services.api.promotes.single.reason, 'Passed');
    expect(services.api.promotes.single.studentIds, isNotEmpty);
  });
}
