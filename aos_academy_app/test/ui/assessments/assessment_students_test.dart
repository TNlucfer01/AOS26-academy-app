// AOS26: widget tests for adding and removing students after Send (ticket
// #20, AD-14) on A-12, against the fake API client (seam 2). The fake keeps
// the server's rules: a credit held per added student, refused when short,
// and only students who haven't started can be removed (credit back).

import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/models/fake_students.dart';

void main() {
  late FakeServices services;

  setUp(() {
    services = FakeServices();
    // Weekly 13 (id 10) is running for Anu (11, Level 1, taken) and Anitha
    // (13, Level 2, not started). Meena is in Level 2 too; Priya is in
    // Level 5, which has no paper in it.
    services.api.students
      ..add(FakeStudent(1, fakeStudent(14, 'Meena', 2)))
      ..add(FakeStudent(1, fakeStudent(15, 'Priya', 5)));
  });

  Future<void> openResults(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Tests'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('assessment-10')));
    await tester.pumpAndSettle();
  }

  testWidgets('Add students: a search narrows the names and ticks stay; the tick is on the left', (tester) async {
    services.api.students.add(FakeStudent(1, fakeStudent(16, 'Divya', 2)));
    await openResults(tester);
    await tester.tap(find.byKey(const Key('results-add')));
    await tester.pumpAndSettle();
    final meena = find.byKey(const Key('add-14'));
    expect(
      tester.getCenter(find.descendant(of: meena, matching: find.byType(Checkbox))).dx,
      lessThan(tester.getTopLeft(find.text('Meena · Level 2')).dx),
    );
    await tester.tap(meena);

    Future<void> search(String words) async {
      await tester.enterText(find.byKey(const Key('add-search')), words);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }

    await search('r-16');
    expect(meena, findsNothing);
    await tester.tap(find.byKey(const Key('add-16')));
    await tester.pumpAndSettle();
    expect(find.text('Add 2 students'), findsOneWidget, reason: 'Meena is still ticked');
    await search('nobody');
    expect(find.text('No matches for "nobody".'), findsOneWidget);
    await tester.tap(find.text('Clear search'));
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(meena).value, isTrue);
  });

  testWidgets('Add students holds a credit each and messages their parents', (tester) async {
    final sri = services.api.academies.first;
    final before = sri.creditsLeft;
    await openResults(tester);
    expect(find.descendant(of: find.byKey(const Key('results-tile-took')), matching: find.text('1/2')), findsOneWidget);

    await tester.tap(find.byKey(const Key('results-add')));
    await tester.pumpAndSettle();
    expect(find.text('Add to Weekly 13'), findsOneWidget);
    expect(find.text('$before credits left. Each student uses 1.'), findsOneWidget);
    // Only students not in it yet, in a level it has a paper for.
    expect(find.byKey(const Key('add-14')), findsOneWidget);
    expect(find.byKey(const Key('add-15')), findsNothing, reason: 'Level 5 has no paper');
    expect(find.byKey(const Key('add-13')), findsNothing, reason: 'already in it');

    await tester.tap(find.byKey(const Key('add-14')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-confirm')));
    await tester.pumpAndSettle();

    expect(find.text("Added 1 student. Their parents have been sent the test."), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('results-tile-took')), matching: find.text('1/3')), findsOneWidget);
    expect(find.text('Meena · Level 2'), findsOneWidget);
    expect(sri.creditsLeft, before - 1);
    expect(services.api.parentMessages, ['Meena: Weekly 13']);
  });

  testWidgets('Add students says so when credits are short', (tester) async {
    services.api.academies.first.creditsLeft = 0;
    services.api.refuse(
      'POST /assessments/10/students',
      code: ApiErrorCodes.creditsShort,
      message: 'You need 1 credits and have 0. Remove 1 student or buy an add-on.',
      details: const {'needed': 1, 'have': 0, 'missing': 1},
    );
    await openResults(tester);

    await tester.tap(find.byKey(const Key('results-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-14')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('You need 1 credits and have 0. Remove 1 student or buy an add-on.'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('results-tile-took')), matching: find.text('1/2')), findsOneWidget);
    expect(services.api.parentMessages, isEmpty);
  });

  testWidgets("Remove takes out a student who hasn't started, and their credit comes back", (tester) async {
    final sri = services.api.academies.first;
    final before = sri.creditsLeft;
    await openResults(tester);

    await tester.tap(find.byKey(const Key('remove-13')));
    await tester.pumpAndSettle();
    expect(find.text('Remove Anitha?'), findsOneWidget);
    expect(find.text("They won't take Weekly 13, and their credit comes back."), findsOneWidget);
    await tester.tap(find.byKey(const Key('remove-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Removed Anitha. 1 credit came back.'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('results-tile-took')), matching: find.text('1/1')), findsOneWidget);
    expect(find.text('Anitha · Level 2'), findsNothing);
    expect(sri.creditsLeft, before + 1);
  });

  testWidgets("a level's questions stay after its last student is removed, so it can still be added to", (tester) async {
    await openResults(tester);
    // Anitha is the only Level 2 student in it.
    await tester.tap(find.byKey(const Key('remove-13')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('remove-confirm')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('results-add')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('add-13')), findsOneWidget, reason: 'removed, so she can come back');
    expect(find.byKey(const Key('add-14')), findsOneWidget);
    await tester.tap(find.byKey(const Key('add-14')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Meena · Level 2'), findsOneWidget);
  });

  testWidgets('Keep leaves the student in', (tester) async {
    await openResults(tester);
    await tester.tap(find.byKey(const Key('remove-13')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Anitha · Level 2'), findsOneWidget);
    expect(services.api.assessments.firstWhere((a) => a.id == 10).studentIds, contains(13));
  });

  testWidgets('a student taking it now has no Remove, nor does one who took it', (tester) async {
    services.api.assessments.firstWhere((a) => a.id == 10).started[13] = (
      at: DateTime.utc(2027, 1, 10, 6),
      score: 7,
      outOf: 10,
    );
    await openResults(tester);
    expect(find.text('Taking it now'), findsOneWidget);
    expect(find.byKey(const Key('remove-13')), findsNothing);
    expect(find.byKey(const Key('remove-11')), findsNothing);
  });

  testWidgets('a closed assessment has no Add students or Remove', (tester) async {
    services.api.assessments.firstWhere((a) => a.id == 10).status = AssessmentStatus.closed;
    await openResults(tester);
    expect(find.byKey(const Key('results-add')), findsNothing);
    expect(find.byKey(const Key('remove-13')), findsNothing);
  });
}
