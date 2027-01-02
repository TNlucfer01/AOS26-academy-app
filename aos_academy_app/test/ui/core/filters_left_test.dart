// AOS26: filters that pick one value look the same and start at the left on
// every list (#248, AD-42). Students and Register students are checked with
// large text in large_text_test.dart.

import 'package:aos_academy_app/routing/routes.dart';
import 'package:aos_academy_app/ui/core/ui/filter_menu_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/models/fake_competitions.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openTab(WidgetTester tester, String tab) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, tab));
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  void expectFilterOnTheLeft(WidgetTester tester, String key) {
    final filter = find.ancestor(of: find.byKey(Key(key)), matching: find.byType(FilterMenuButton), matchRoot: true);
    expect(filter, findsOneWidget, reason: key);
    expect(tester.getTopLeft(filter).dx, 16, reason: key);
  }

  testWidgets('Promote', (tester) async {
    await openTab(tester, 'Students');
    Navigator.of(tester.element(find.byType(Scaffold).first)).pushNamed(Routes.promote);
    await tester.pumpAndSettle();
    expectFilterOnTheLeft(tester, 'promote-marks');
    expect(find.byType(FilterMenuButton), findsNWidgets(2), reason: 'marks and level');

    await tapKey(tester, 'promote-marks');
    await tester.tap(find.text('80% or more'));
    await tester.pumpAndSettle();
    expect(services.api.promoteQueries.last, {'minAccuracy': '80'});
    await tapKey(tester, 'promote-marks');
    await tester.tap(find.text('Any marks'));
    await tester.pumpAndSettle();
    expect(services.api.promoteQueries.last, isEmpty);
  });

  testWidgets('New test, the students step', (tester) async {
    services.api.suggestedTestName = 'Test 15';
    await openTab(tester, 'Tests');
    await tapKey(tester, 'assessments-new');
    await tapKey(tester, 'review-change-students');
    expectFilterOnTheLeft(tester, 'new-level-dropdown');
  });

  testWidgets('Competition results', (tester) async {
    services.api.registrations.add(
      FakeRegistration(id: 6, competitionId: 3, academyId: 1, studentId: 13, studentName: 'Anitha', level: 2, paid: true),
    );
    await openTab(tester, 'Competitions');
    await tapKey(tester, 'competition-3');
    expectFilterOnTheLeft(tester, 'competition-results-level-dropdown');
  });

  testWidgets('the chips on Tests', (tester) async {
    await openTab(tester, 'Tests');
    expect(tester.getTopLeft(find.byType(FilterChip).first).dx, 16);
  });
}
