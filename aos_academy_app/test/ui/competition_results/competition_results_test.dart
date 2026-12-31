// AOS26: widget tests for the Competition Results screen against FakeApiClient.

import 'package:aos_academy_app/data/repositories/academy_changes.dart';
import 'package:aos_academy_app/domain/models/competition.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/models/fake_competitions.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openAutumnCupResults(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Competitions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-3')));
    await tester.pumpAndSettle();
  }

  testWidgets('tapping a results_released competition opens Competition Results with summary and rows',
      (tester) async {
    services.api.registrations.add(
      FakeRegistration(id: 6, competitionId: 3, academyId: 1, studentId: 13, studentName: 'Anitha', level: 2, paid: true),
    );

    await openAutumnCupResults(tester);

    expect(find.text('Autumn Cup'), findsOneWidget);
    expect(find.text('Results out'), findsOneWidget);
    expect(find.text('Registered'), findsOneWidget);
    expect(find.text('Took exam'), findsOneWidget);
    expect(find.text('Absent'), findsNWidgets(2)); // summary label + Anitha's row
    expect(find.text('Top rank'), findsOneWidget);

    expect(find.text('Anu'), findsWidgets); // in the list, and in the top three when there are two or more
    expect(find.text('#1'), findsNWidgets(2)); // Top rank tile + Anu's rank
    expect(find.text('94/100'), findsWidgets);
    expect(find.text('6:50'), findsOneWidget);
    expect(find.text('Anitha'), findsOneWidget);
  });

  testWidgets('filters by level chip and search box, and opens Student page on row tap', (tester) async {
    services.api.registrations.add(
      FakeRegistration(id: 6, competitionId: 3, academyId: 1, studentId: 13, studentName: 'Anitha', level: 2, paid: true),
    );

    await openAutumnCupResults(tester);

    await tester.tap(find.byKey(const Key('competition-results-level-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-results-level-menu-2')).last);
    await tester.pumpAndSettle();
    expect(find.text('Anu'), findsNothing);
    expect(find.text('Anitha'), findsOneWidget);

    await tester.tap(find.byKey(const Key('competition-results-level-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-results-level-menu-all')).last);
    await tester.pumpAndSettle();
    expect(find.text('Anu'), findsWidgets);

    await tester.enterText(find.byKey(const Key('competition-results-search')), 'Anu');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('competition-result-4')), findsOneWidget);
    expect(find.byKey(const Key('competition-result-6')), findsNothing);

    await tester.tap(find.byKey(const Key('competition-result-4')));
    await tester.pumpAndSettle();
    expect(find.text('Anu'), findsWidgets);
  });

  testWidgets('reads again when the entries change elsewhere in the app', (tester) async {
    await openAutumnCupResults(tester);
    expect(find.text('Anitha'), findsNothing);
    services.api.registrations.add(
      FakeRegistration(id: 6, competitionId: 3, academyId: 1, studentId: 13, studentName: 'Anitha', level: 2, paid: true),
    );
    tester.element(find.text('Autumn Cup')).read<AcademyChanges>().tell(const {Fact.entries});
    await tester.pumpAndSettle();
    expect(find.text('Anitha'), findsOneWidget);
  });

  testWidgets('shows not-released message if competition is not results_released', (tester) async {
    services.api.competitions.add(
      FakeCompetition(id: 5, name: 'Marked Cup', status: CompetitionStatus.marked),
    );
    services.api.registrations.add(
      FakeRegistration(id: 7, competitionId: 5, academyId: 1, studentId: 11, studentName: 'Anu', level: 1, paid: true),
    );

    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.runAsync(() async {
      // Navigate directly via route as if from a stale link.
    });
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    navigator.pushNamed('/competitions/5/results');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('competition-results-not-released')), findsOneWidget);
  });

  testWidgets('shows empty message when academy has no paid entries in a released competition', (tester) async {
    services.api.competitions.add(
      FakeCompetition(id: 6, name: 'Empty Cup', status: CompetitionStatus.resultsReleased),
    );

    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    navigator.pushNamed('/competitions/6/results');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('competition-results-empty')), findsOneWidget);
  });
}
