// AOS26: widget tests for student groups (AD-39) against the fake API client
// (seam 2): make, change and delete one, and use it to pick students.

import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/domain/models/student_group.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/fakes/services/fake_api_client.dart';
import '../../../testing/models/fake_students.dart';

void main() {
  late FakeServices services;

  // Anu (11) is Level 1; Kavin (12, waiting) and Anitha (13) are Level 2.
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

  /// Picks one from a Group list. The menu holds each choice's key twice.
  Future<void> chooseGroup(WidgetTester tester, String prefix, int id) async {
    await tapKey(tester, '$prefix-dropdown');
    await tester.tap(find.byKey(Key('$prefix-menu-$id')).last);
    await tester.pumpAndSettle();
  }

  Future<void> openGroups(WidgetTester tester) async {
    await openTab(tester, 'Students');
    await tapKey(tester, 'students-groups');
  }

  test('the average says how it moved', () {
    String words(num? now, num? before) => GroupResults.fromJson(
          {'averagePercent': now, 'beforePercent': before, 'taken': 1, 'missed': 0},
        ).words;
    expect(words(84, 78), '84% average, up from 78%');
    expect(words(70, 78), '70% average, down from 78%');
    expect(words(78, 78), '78% average, the same as before');
    expect(words(84, null), '84% average');
    expect(words(79.7, 79.5), '79.7% average, up from 79.5%', reason: 'one decimal, as on every other page');
    expect(words(null, 78), 'No marks in the last 30 days');
  });

  testWidgets('with no groups the page explains them, and New group makes one', (tester) async {
    await openGroups(tester);
    expect(find.byKey(const Key('groups-empty')), findsOneWidget);

    await tapKey(tester, 'groups-empty-new');
    expect(tester.widget<FilledButton>(find.byKey(const Key('group-save'))).onPressed, isNull, reason: 'no name yet');
    await tester.enterText(find.byKey(const Key('group-name')), 'Saturday 4 pm');
    await tapKey(tester, 'group-pick-11');
    await tapKey(tester, 'group-pick-13');
    expect(find.text('2 students'), findsOneWidget);
    await tapKey(tester, 'group-save');

    expect(services.api.groups.single.studentIds, {11, 13});
    expect(find.text('Saturday 4 pm'), findsOneWidget);
    expect(find.text('2 students · No marks in the last 30 days'), findsOneWidget);
  });

  testWidgets('a name the academy has already is refused under the name box', (tester) async {
    services.api.groups.add(FakeGroup(1, 'Saturday 4 pm', [11]));
    await openGroups(tester);
    await tapKey(tester, 'groups-new');
    await tester.enterText(find.byKey(const Key('group-name')), 'saturday 4 PM');
    await tester.pump();
    await tapKey(tester, 'group-save');

    expect(find.text('You already have a group with this name.'), findsOneWidget);
    expect(services.api.groups, hasLength(1));
  });

  testWidgets('taking a student of another group says so before it saves', (tester) async {
    services.api.groups.add(FakeGroup(1, 'Saturday 4 pm', [11, 13]));
    await openGroups(tester);
    await tapKey(tester, 'groups-new');
    await tester.enterText(find.byKey(const Key('group-name')), 'Sunday 10 am');
    await tester.pump();
    expect(find.text('Level 1 · in Saturday 4 pm'), findsOneWidget);
    await tapKey(tester, 'group-pick-11');

    await tapKey(tester, 'group-save');
    expect(find.text('Move 1 student?'), findsOneWidget);
    expect(find.text('Anu leaves Saturday 4 pm.'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(services.api.groups, hasLength(1), reason: 'nothing saved yet');

    await tapKey(tester, 'group-save');
    await tapKey(tester, 'group-move-yes');
    expect(services.api.groups.first.studentIds, {13});
    expect(services.api.groups.last.studentIds, {11});
  });

  testWidgets('a new name moves nobody, though another phone changed the group meanwhile', (tester) async {
    services.api.groups.add(FakeGroup(1, 'Saturday 4 pm', [11]));
    await openGroups(tester);
    await tapKey(tester, 'group-1');
    await tapKey(tester, 'group-edit');
    services.api.groups.single.studentIds.add(13); // from another phone

    await tester.enterText(find.byKey(const Key('group-name')), 'Saturday 5 pm');
    await tester.pump();
    await tapKey(tester, 'group-save');
    expect(services.api.groups.single.name, 'Saturday 5 pm');
    expect(services.api.groups.single.studentIds, {11, 13});
  });

  testWidgets('the group page shows its average and its students, the lowest first', (tester) async {
    services.api.groups.add(FakeGroup(1, 'Saturday 4 pm', [11, 13], marks: {11: 90, 13: 60}, before: 70));
    await openGroups(tester);
    expect(find.text('2 students · 75% average, up from 70%'), findsOneWidget);

    await tapKey(tester, 'group-1');
    expect(find.descendant(of: find.byKey(const Key('group-average')), matching: find.text('75%')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('group-before')), matching: find.text('70%')), findsOneWidget);
    final anitha = tester.getTopLeft(find.byKey(const Key('group-student-13'))).dy;
    final anu = tester.getTopLeft(find.byKey(const Key('group-student-11'))).dy;
    expect(anitha, lessThan(anu));
  });

  testWidgets('Edit changes the name and who is in it, and the page shows both', (tester) async {
    services.api.groups.add(FakeGroup(1, 'Saturday 4 pm', [11, 13]));
    await openGroups(tester);
    await tapKey(tester, 'group-1');
    await tapKey(tester, 'group-edit');
    expect(tester.widget<CheckboxListTile>(find.byKey(const Key('group-pick-11'))).value, isTrue);
    await tester.enterText(find.byKey(const Key('group-name')), 'Saturday 5 pm');
    await tapKey(tester, 'group-pick-11');
    await tapKey(tester, 'group-save');

    expect(find.widgetWithText(AppBar, 'Saturday 5 pm'), findsOneWidget);
    expect(find.byKey(const Key('group-student-11')), findsNothing);
    expect(find.byKey(const Key('group-student-13')), findsOneWidget);
  });

  testWidgets('Delete asks first, and its students stay', (tester) async {
    services.api.groups.add(FakeGroup(1, 'Saturday 4 pm', [11]));
    await openGroups(tester);
    await tapKey(tester, 'group-1');
    await tapKey(tester, 'group-delete');
    expect(find.text('Its students stay, with all their tests and marks.'), findsOneWidget);
    await tapKey(tester, 'group-delete-yes');

    expect(services.api.groups, isEmpty);
    expect(find.byKey(const Key('groups-empty')), findsOneWidget);
    expect(services.api.students.any((s) => s.student.id == 11), isTrue);
  });

  testWidgets('New test picks a whole group in one go', (tester) async {
    services.api.groups.add(FakeGroup(1, 'Saturday 4 pm', [11]));
    await openTab(tester, 'Tests');
    await tapKey(tester, 'assessments-new');
    await tester.enterText(find.byKey(const Key('new-name')), 'Weekly 14');
    await tester.pump();
    await tapKey(tester, 'new-next');

    await chooseGroup(tester, 'new-group', 1);
    expect(find.byKey(const Key('new-student-11')), findsOneWidget);
    expect(find.byKey(const Key('new-student-13')), findsNothing);
    await tapKey(tester, 'new-pick-all');
    expect(find.text('1 selected · 165 credits left'), findsOneWidget);
  });

  testWidgets('New test looks as before without groups, or on an older server', (tester) async {
    services.api.refuse('GET /groups', status: 404, code: ApiErrorCodes.notFound, message: 'No route.');
    await openTab(tester, 'Tests');
    await tapKey(tester, 'assessments-new');
    await tester.enterText(find.byKey(const Key('new-name')), 'Weekly 14');
    await tester.pump();
    await tapKey(tester, 'new-next');
    expect(find.byKey(const Key('new-student-11')), findsOneWidget);
    expect(find.byKey(const Key('new-group-dropdown')), findsNothing);
  });

  testWidgets('Add students can take one group', (tester) async {
    // Weekly 13 (id 10) is running, with a Level 2 paper.
    services.api.students
      ..add(FakeStudent(1, fakeStudent(14, 'Meena', 2)))
      ..add(FakeStudent(1, fakeStudent(15, 'Ravi', 2)));
    services.api.groups.add(FakeGroup(1, 'Saturday 4 pm', [14]));
    await openTab(tester, 'Tests');
    await tapKey(tester, 'assessment-10');
    await tapKey(tester, 'results-add');
    expect(find.byKey(const Key('add-15')), findsOneWidget);

    await chooseGroup(tester, 'add-group', 1);
    expect(find.byKey(const Key('add-15')), findsNothing);
    await tapKey(tester, 'add-pick-all');
    await tapKey(tester, 'add-confirm');
    expect(find.text('Meena · Level 2'), findsOneWidget);
  });

  testWidgets("a student's page shows their group and changes it", (tester) async {
    services.api.groups.add(FakeGroup(1, 'Saturday 4 pm', [13]));
    await openTab(tester, 'Students');
    await tapKey(tester, 'student-11');
    expect(find.text('Not in a group'), findsOneWidget);

    await tapKey(tester, 'student-group');
    await tapKey(tester, 'student-group-1');
    expect(find.text('Anu is now in Saturday 4 pm.'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('student-group')), matching: find.text('Saturday 4 pm')),
        findsOneWidget);
    expect(services.api.groups.single.studentIds, {11, 13});
  });

  testWidgets("a student's page has no group line while there are no groups", (tester) async {
    await openTab(tester, 'Students');
    await tapKey(tester, 'student-11');
    expect(find.byKey(const Key('student-details')), findsOneWidget);
    expect(find.byKey(const Key('student-group')), findsNothing);
  });
}
