// AOS26: widget tests for the Competitions tab and one competition's entries
// (ticket #13), against the fake API client (seam 2).

import 'package:aos_academy_app/ui/core/themes/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/fakes/services/fake_api_client.dart';
import '../../../testing/models/fake_competitions.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openCompetitions(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Competitions'));
    await tester.pumpAndSettle();
  }

  testWidgets('lists open competitions, then ones the academy is in, with date, fee, seats and status',
      (tester) async {
    await openCompetitions(tester);

    expect(find.byKey(const Key('competition-1')), findsOneWidget);
    expect(find.byKey(const Key('competition-2')), findsOneWidget);
    expect(find.byKey(const Key('competition-3')), findsOneWidget, reason: 'Sri Abacus has Anu in the Autumn Cup');
    expect(find.byKey(const Key('competition-4')), findsNothing, reason: 'only another academy is in the Winter Cup');

    expect(find.text('20 Jan 2027 · ₹150 per student'), findsWidgets);
    expect(find.text('7 seats left'), findsOneWidget);
    expect(find.text('20 Jan 2027 · Free'), findsOneWidget);
    expect(find.text('3 seats left'), findsOneWidget);
    expect(find.text('2 of your students, 1 not paid'), findsOneWidget);
    expect(find.text('Registration'), findsNWidgets(2));
    expect(find.text('Results out'), findsOneWidget);
  });

  group('roomy rows (#114, owner review 21 Dec 2026)', () {
    const longName = 'Tamil Nadu State Open Abacus and Mental Arithmetic Championship 2027';

    Future<void> openAt(WidgetTester tester, double width) async {
      services.api.competitions.add(FakeCompetition(id: 9, name: longName));
      await pumpAcademyApp(tester, services);
      await tester.binding.setSurfaceSize(Size(width, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await logInAsSri(tester);
      await tester.tap(find.widgetWithText(NavigationDestination, 'Competitions'));
      await tester.pumpAndSettle();
    }

    for (final width in [280.0, 375.0, 480.0]) {
      testWidgets('at ${width.toInt()} px: name in two lines at most, badge beside it, facts each on a line',
          (tester) async {
        await openAt(tester, width);
        expect(tester.takeException(), isNull, reason: 'no overflow');
        final row = find.byKey(const Key('competition-9'));
        final name = find.descendant(of: row, matching: find.text(longName));
        final painter = TextPainter(
          text: const TextSpan(text: 'A', style: AppText.label),
          textDirection: TextDirection.ltr,
        )..layout();
        final oneLine = painter.height;
        painter.dispose();
        expect(tester.getSize(name).height, lessThanOrEqualTo(oneLine * 2 + 1), reason: 'two lines at most');
        final status = find.byKey(const Key('competition-status-9'));
        expect(tester.getTopLeft(status).dy, lessThan(tester.getBottomLeft(name).dy), reason: 'beside the name');
        final when = find.descendant(of: row, matching: find.text('20 Jan 2027 · ₹150 per student'));
        final seats = find.descendant(of: row, matching: find.textContaining('seats left'));
        expect(tester.getTopLeft(seats).dy, greaterThanOrEqualTo(tester.getBottomLeft(when).dy));
        if (width >= 480) {
          final secondary = TextPainter(
            text: const TextSpan(text: 'A', style: AppText.secondary),
            textDirection: TextDirection.ltr,
          )..layout();
          expect(tester.getSize(when).height, secondary.height, reason: 'the date and fee keep to one line');
          secondary.dispose();
        }
      });
    }
  });

  testWidgets("a competition shows only this academy's entries, paid or not, with the slot", (tester) async {
    await openCompetitions(tester);
    await tester.tap(find.byKey(const Key('competition-1')));
    await tester.pumpAndSettle();

    expect(find.text('Spring Cup'), findsWidgets);
    expect(find.text('Slots: 09:00 to 21:00, one hour each'), findsOneWidget);
    expect(find.byKey(const Key('entry-1')), findsOneWidget);
    expect(find.byKey(const Key('entry-2')), findsOneWidget);
    expect(find.byKey(const Key('entry-3')), findsNothing, reason: "another academy's student");
    expect(find.text('Level 1 · 09:00–10:00'), findsOneWidget);
    expect(find.text('Level 2 · 10:00–11:00'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Not paid'), findsOneWidget);
    expect(find.text('Unpaid entries are removed when the first slot opens.'), findsOneWidget);
  });

  testWidgets('a competition with none of your students says so', (tester) async {
    await openCompetitions(tester);
    await tester.tap(find.byKey(const Key('competition-2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('competition-no-entries')), findsOneWidget);
    expect(find.byKey(const Key('competition-unpaid-note')), findsNothing);
  });

  testWidgets('competitions keep working with an expired plan (D-64)', (tester) async {
    services.api.academies.first.standing = 'expired';
    await openCompetitions(tester);
    expect(find.byKey(const Key('competition-1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('competition-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('entry-2')), findsOneWidget);
  });

  testWidgets('with nothing open, the tab says so', (tester) async {
    services = FakeServices(api: FakeApiClient(competitions: [], registrations: []));
    await openCompetitions(tester);
    expect(find.byKey(const Key('competitions-empty')), findsOneWidget);
  });

  testWidgets('a failed refresh keeps the list as it was', (tester) async {
    await openCompetitions(tester);
    services.api.offline = true;
    await tester.drag(find.byKey(const Key('competition-1')), const Offset(0, 300));
    await tester.pumpAndSettle();
    // The list stays as it was; a failed refresh doesn't blank it.
    expect(find.byKey(const Key('competition-1')), findsOneWidget);
  });

  testWidgets('competition registrations search filters by student name or roll no', (tester) async {
    await openCompetitions(tester);
    await tester.tap(find.byKey(const Key('competition-1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('entry-1')), findsOneWidget);
    expect(find.byKey(const Key('entry-2')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('competition-entries-search')), 'R-11');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('entry-1')), findsOneWidget);
    expect(find.byKey(const Key('entry-2')), findsNothing);

    await tester.tap(find.byKey(const Key('competition-entries-search-clear')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('entry-1')), findsOneWidget);
    expect(find.byKey(const Key('entry-2')), findsOneWidget);
  });

  testWidgets('competitions search filters by name and shows No matches with Clear', (tester) async {
    await openCompetitions(tester);
    expect(find.byKey(const Key('competition-1')), findsOneWidget);
    expect(find.byKey(const Key('competition-2')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('competitions-search')), 'Practice');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('competition-1')), findsNothing);
    expect(find.byKey(const Key('competition-2')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('competitions-search')), 'Zzz');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('No matches for "Zzz".'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Clear search'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('competition-1')), findsOneWidget);
    expect(find.byKey(const Key('competition-2')), findsOneWidget);
  });
}
