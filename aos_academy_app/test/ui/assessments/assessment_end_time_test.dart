// AOS26: widget tests for the end time, Close early and auto-submit (ticket
// #19), against the fake API client (seam 2). The server decides when a
// test closes, so each test sets the state it would answer with.

import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/ui/core/themes/app_theme.dart';
import 'package:aos_academy_app/utils/dates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() {
    services = FakeServices();
    // Weekly 13 (id 10) is running for Anu (11, taken) and Anitha (13, not
    // started), and ends 18 Jan 2027, 8:00 pm India time.
  });

  Future<void> openResults(WidgetTester tester, int id) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Tests'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('assessment-$id')));
    await tester.pumpAndSettle();
  }

  testWidgets('Close early closes it and gives back the credits of those who did not start', (tester) async {
    final sri = services.api.academies.first;
    final before = sri.creditsLeft;
    await openResults(tester, 10);

    await tester.tap(find.byKey(const Key('results-close')));
    await tester.pumpAndSettle();
    expect(find.text('End Weekly 13 now?'), findsOneWidget);
    expect(
      find.text(
        "Students who haven't started get their credit back. "
        'Anyone taking it now keeps their full minutes.',
      ),
      findsOneWidget,
    );
    final end = tester.widget<FilledButton>(find.byKey(const Key('close-confirm')));
    expect(end.style?.backgroundColor?.resolve({}), AppColors.bgDanger, reason: "it can't be undone");
    await tester.tap(find.byKey(const Key('close-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Test ended. 1 credit came back.'), findsOneWidget);
    expect(find.textContaining('Ended '), findsOneWidget);
    expect(find.byKey(const Key('results-close')), findsNothing);
    expect(find.byKey(const Key('results-remind')), findsNothing);
    expect(sri.creditsLeft, before + 1);
  });

  testWidgets('Keep leaves it running', (tester) async {
    await openResults(tester, 10);
    await tester.tap(find.byKey(const Key('results-close')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Running · ends'), findsOneWidget);
    expect(services.api.assessments.firstWhere((a) => a.id == 10).status, AssessmentStatus.sent);
  });

  testWidgets('Change moves the end time while it is running', (tester) async {
    // The picker only offers today onwards, so this test works from the real
    // date: the end is in 3 days and moves to 10 days from now.
    final today = toIst(DateTime.now());
    final end = fromIst(today.add(const Duration(days: 3)), 20, 0);
    final target = today.add(const Duration(days: 10));
    services.api.assessments.firstWhere((a) => a.id == 10).endsAt = end;
    await openResults(tester, 10);

    await tester.tap(find.byKey(const Key('results-move-end')));
    await tester.pumpAndSettle();
    // Type the day (works across a month change), keep the time: 8:00 pm.
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(of: find.byType(Dialog), matching: find.byType(TextField)),
      '${target.month}/${target.day}/${target.year}',
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final moved = fromIst(target, 20, 0);
    expect(find.text('Now ends ${formatDayTime(moved)}.'), findsOneWidget);
    expect(find.textContaining('Running · ends ${formatDayTime(moved)}'), findsOneWidget);
    expect(services.api.assessments.firstWhere((a) => a.id == 10).endsAt, moved);
  });

  testWidgets('one the server closed at its end time shows Ended, with no Close or Change', (tester) async {
    services.api.assessments.firstWhere((a) => a.id == 10).status = AssessmentStatus.closed;
    await openResults(tester, 10);

    expect(find.textContaining('Ended 18 Jan, 8:00 pm'), findsOneWidget);
    expect(find.byKey(const Key('results-close')), findsNothing);
    expect(find.byKey(const Key('results-move-end')), findsNothing);
  });

  testWidgets('after the end, a student still taking it shows as waiting, then with their marks', (tester) async {
    // Anitha started 5 minutes before the end, on a 10-minute test.
    final test = services.api.assessments.firstWhere((a) => a.id == 10)..status = AssessmentStatus.closed;
    test.started[13] = (
      at: DateTime.utc(2027, 1, 18, 14, 25),
      score: 7,
      outOf: 10,
    );
    await openResults(tester, 10);
    expect(find.textContaining('Ended '), findsOneWidget);
    expect(find.text('Anitha · Level 2'), findsOneWidget, reason: 'still taking it');

    // Her minutes are up, and the server hands it in.
    test.started.remove(13);
    test.results[13] = (score: 7, outOf: 10, seconds: 600);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('assessment-10')));
    await tester.pumpAndSettle();
    expect(find.text('7/10'), findsOneWidget);
    expect(find.text('Not taken yet (1)'), findsNothing);
  });
}
