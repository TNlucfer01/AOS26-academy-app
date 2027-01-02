// AOS26: widget tests for the Competitions tab and one competition's entries
// (ticket #13), against the fake API client (seam 2).

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/fonts.dart';
import '../../../testing/fakes/services/fake_api_client.dart';
import '../../../testing/models/fake_competitions.dart';

void main() {
  // Real letter widths: the badge sits beside the name only when it fits.
  setUpAll(loadInter);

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

    expect(find.text('₹150 per student · 7 seats left'), findsOneWidget);
    expect(find.text('Free · 3 seats left'), findsOneWidget);
    expect(find.text('2 of your students, 1 not paid'), findsOneWidget);
    expect(find.text('Registration open'), findsNWidgets(2));
    expect(find.text('Results out'), findsOneWidget);
    expect(find.text('Register students'), findsNWidgets(2));
  });

  testWidgets('each card ends with its line: registration closes, results come by, or how your students did',
      (tester) async {
    // Sri Abacus also has Anu in the Winter Cup, marked and waiting for results.
    services.api.registrations.add(
      FakeRegistration(id: 9, competitionId: 4, academyId: 1, studentId: 11, studentName: 'Anu', level: 1, paid: true),
    );
    await openCompetitions(tester);

    expect(find.byKey(const Key('competition-note-1')), findsOneWidget);
    expect(find.text('Registration closes 20 Jan, 9 am'), findsNWidgets(2), reason: 'both open cups open at 9');
    expect(find.text('1 of your students took the exam'), findsOneWidget, reason: 'Anu sat the Autumn Cup');
    expect(find.text('Best: Anu, rank 1'), findsOneWidget);
    expect(find.text('Results come by 30 Jan'), findsOneWidget, reason: 'the Winter Cup is marked');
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
      testWidgets('at ${width.toInt()} px: the whole name, badge under it at full size, facts each on a line',
          (tester) async {
        await openAt(tester, width);
        expect(tester.takeException(), isNull, reason: 'no overflow');
        final row = find.byKey(const Key('competition-9'));
        final name = find.descendant(of: row, matching: find.text(longName));
        final words = find.descendant(of: name, matching: find.byType(RichText), matchRoot: true);
        expect(tester.renderObject<RenderParagraph>(words).didExceedMaxLines, isFalse, reason: 'never cut (AD-42)');
        final status = find.byKey(const Key('competition-status-9'));
        // A long name takes the whole row, and its badge goes under it (UX check, 27 Dec 2026).
        expect(tester.getTopLeft(status).dy, greaterThanOrEqualTo(tester.getBottomLeft(name).dy), reason: 'under the name');
        expect(find.ancestor(of: status, matching: find.byType(FittedBox)), findsNothing, reason: 'never shrunk');
        final cost = find.descendant(of: row, matching: find.textContaining('₹150 per student · '));
        expect(cost, findsOneWidget);
        expect(find.descendant(of: row, matching: find.text('Register students')), findsOneWidget);
      });
    }
  });

  testWidgets("a competition shows only this academy's entries, paid or not, with the slot", (tester) async {
    await openCompetitions(tester);
    await tester.tap(find.byKey(const Key('competition-1')));
    await tester.pumpAndSettle();

    expect(find.text('Spring Cup'), findsWidgets);
    expect(find.text('Exam times 09:00 to 21:00 · 30 min exam'), findsOneWidget);
    expect(find.byKey(const Key('entry-1')), findsOneWidget);
    expect(find.byKey(const Key('entry-2')), findsOneWidget);
    expect(find.byKey(const Key('entry-3')), findsNothing, reason: "another academy's student");
    expect(find.text('Level 1 · 09:00–10:00'), findsOneWidget);
    expect(find.text('Level 2 · 10:00–11:00'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Not paid'), findsOneWidget);
    expect(find.text('Unpaid students are removed when the first exam starts.'), findsOneWidget);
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

  testWidgets('on a narrow phone the status badge keeps its size, under the name', (tester) async {
    await openCompetitions(tester);
    final badge = find.byKey(const Key('competition-status-1'));
    final name = find.text('Spring Cup');
    final wide = tester.getRect(badge);
    expect(wide.left, greaterThan(tester.getRect(name).right), reason: 'beside the name while there is room');

    await tester.binding.setSurfaceSize(const Size(320, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpAndSettle();
    expect(tester.getSize(badge), wide.size);
    expect(tester.getRect(badge).top, greaterThanOrEqualTo(tester.getRect(name).bottom));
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

  testWidgets('competition registrations search filters by student name or roll number', (tester) async {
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
