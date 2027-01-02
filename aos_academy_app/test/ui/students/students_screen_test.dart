// AOS26: widget tests for A-06 Students (ticket #8), run against the fake API
// client (seam 2).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/models/fake_students.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openStudents(WidgetTester tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Students'));
    await tester.pumpAndSettle();
  }

  testWidgets("lists the academy's own students without level or status subtitle", (tester) async {
    await openStudents(tester);
    expect(find.text('Anu'), findsOneWidget);
    expect(find.text('Kavin'), findsOneWidget);
    expect(find.text('Level 2 · Waiting approval'), findsNothing);
    expect(find.text('Arun'), findsNothing, reason: "another academy's student");
  });

  testWidgets('rows are names only, with no arrow (design, owner review 22 Dec 2026)', (tester) async {
    await openStudents(tester);
    expect(find.descendant(of: find.byKey(const Key('student-11')), matching: find.byIcon(Icons.chevron_right)),
        findsNothing);
  });

  testWidgets('search waits for typing to pause, then asks the server', (tester) async {
    await openStudents(tester);
    final asked = services.api.studentQueries.length;
    await tester.enterText(find.byKey(const Key('students-search')), 'ani');
    await tester.pump(const Duration(milliseconds: 100));
    expect(services.api.studentQueries.length, asked, reason: 'not yet: still typing');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(services.api.studentQueries.last.search, 'ani');
    expect(find.text('Anitha'), findsOneWidget);
    expect(find.text('Kavin'), findsNothing);
  });

  testWidgets("level and status dropdowns filter; status words are the server's", (tester) async {
    await openStudents(tester);
    await tester.tap(find.byKey(const Key('students-status-dropdown')));
    await tester.pumpAndSettle();
    expect(find.text('Waiting approval 1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('students-status-active')).last);
    await tester.pumpAndSettle();
    expect(find.text('Kavin'), findsNothing);
    expect(find.text('Anu'), findsOneWidget);

    await tester.tap(find.byKey(const Key('students-level-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('students-level-menu-2')).last);
    await tester.pumpAndSettle();
    expect(find.text('Anu'), findsNothing);
    expect(find.text('Anitha'), findsOneWidget);
    expect(services.api.studentQueries.last.level, 2);
    expect(services.api.studentQueries.last.status, 'active');

    await tester.tap(find.byKey(const Key('students-level-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('students-level-menu-all')).last); // tap All levels
    await tester.pumpAndSettle();
    expect(find.text('Anu'), findsOneWidget);
  });

  testWidgets('picking the filter value that is already chosen changes nothing', (tester) async {
    await openStudents(tester);
    Future<void> pick(String filter, String value) async {
      await tester.tap(find.byKey(Key('students-$filter-dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('students-$value')).last);
      await tester.pumpAndSettle();
    }

    await pick('level', 'level-menu-2');
    await pick('status', 'status-active');
    final reads = services.api.studentQueries.length;
    await pick('level', 'level-menu-2');
    await pick('status', 'status-active');
    expect(services.api.studentQueries, hasLength(reads));
    expect(services.api.studentQueries.last.level, 2);
    expect(services.api.studentQueries.last.status, 'active');
  });

  testWidgets('the title and status dropdown count the whole academy, whatever the filters (A-07)', (tester) async {
    await openStudents(tester);
    expect(find.text('Students (3)'), findsOneWidget, reason: "Sri Abacus's own students only");

    await tester.tap(find.byKey(const Key('students-status-dropdown')));
    await tester.pumpAndSettle();
    expect(find.text('Waiting approval 1'), findsOneWidget);
    expect(find.text('Active 2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('students-status-active')).last);
    await tester.pumpAndSettle();
    expect(find.text('Kavin'), findsNothing, reason: 'the list is narrowed');
    expect(find.text('Students (3)'), findsOneWidget, reason: 'the counts stay put');

    await tester.tap(find.widgetWithText(NavigationDestination, 'Home'));
    await tester.pumpAndSettle();
    expect(find.text('Students (3)'), findsNothing, reason: 'Home has its own title');
  });

  testWidgets('no match says so', (tester) async {
    await openStudents(tester);
    await tester.tap(find.byKey(const Key('students-level-dropdown')));
    await tester.pumpAndSettle();
    expect(find.text('Pre-level 0'), findsOneWidget, reason: 'level choices and counts from the server (#138)');
    expect(find.text('Level 2 2'), findsOneWidget, reason: 'Kavin and Anitha, whatever the filters');
    await tester.tap(find.byKey(const Key('students-level-menu-0')).last);
    await tester.pumpAndSettle();
    expect(find.text('No students match.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('students-show-all')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-11')), findsOneWidget, reason: 'everyone is back');
  });

  testWidgets('the filters take a tap on 48 px', (tester) async {
    await openStudents(tester);
    for (final key in ['students-level-dropdown', 'students-status-dropdown']) {
      expect(tester.getSize(find.byKey(Key(key))).height, 48, reason: key);
    }
  });

  group('narrow rows (#114)', () {
    const longName = 'Asha Krishnamurthy Venkataraman Subramanian Iyer';

    Future<void> openAt(WidgetTester tester, double width) async {
      services.api.students.add(FakeStudent(1, fakeStudent(99, longName, 2, waiting: true)));
      await tester.binding.setSurfaceSize(Size(width, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await openStudents(tester);
    }

    testWidgets('at 280 px a long name wraps (AD-42) and Approve sits under it', (tester) async {
      await openAt(tester, 280);
      final name = find.text(longName);
      final approve = find.byKey(const Key('student-approve-99'));
      expect(tester.takeException(), isNull, reason: 'no overflow');
      expect(tester.getSize(name).height, greaterThan(tester.getSize(find.text('Anu')).height), reason: 'not cut');
      expect(tester.getTopLeft(approve).dy, greaterThanOrEqualTo(tester.getBottomLeft(name).dy));
      expect(
        tester.getSize(approve).width,
        greaterThan(tester.getSize(find.descendant(of: approve, matching: find.text('Approve'))).width),
      );
    });

    testWidgets('at 390 px Approve stays beside the name', (tester) async {
      await openAt(tester, 390);
      expect(tester.takeException(), isNull, reason: 'no overflow');
      final approve = find.byKey(const Key('student-approve-99'));
      expect(tester.getTopLeft(approve).dy, lessThan(tester.getBottomLeft(find.text(longName)).dy));
    });
  });

  group('selecting (#248)', () {
    Future<void> search(WidgetTester tester, String words) async {
      await tester.enterText(find.byKey(const Key('students-search')), words);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }

    bool? ticked(WidgetTester tester, int id) => tester
        .widget<Checkbox>(find.descendant(of: find.byKey(Key('student-$id')), matching: find.byType(Checkbox)))
        .value;

    testWidgets('square ticks, and the bar is under the list and above the tabs', (tester) async {
      await openStudents(tester);
      expect(find.byType(Checkbox), findsNothing);
      await tester.longPress(find.byKey(const Key('student-11')));
      await tester.pumpAndSettle();

      expect(ticked(tester, 11), isTrue);
      expect(ticked(tester, 13), isFalse);
      final bar = tester.getRect(find.byKey(const Key('students-selection')));
      expect(bar.top, greaterThan(tester.getRect(find.byKey(const Key('student-13'))).bottom));
      expect(bar.bottom, lessThanOrEqualTo(tester.getRect(find.byType(NavigationBar)).top));
      for (final key in ['students-promote', 'students-change-level']) {
        expect(find.descendant(of: find.byKey(const Key('students-selection')), matching: find.byKey(Key(key))),
            findsOneWidget);
      }
      expect(find.byKey(const Key('students-add')), findsNothing);
    });

    testWidgets('searching keeps the students already ticked', (tester) async {
      await openStudents(tester);
      await tester.longPress(find.byKey(const Key('student-11')));
      await tester.pumpAndSettle();
      await search(tester, 'ani');
      expect(find.byKey(const Key('student-11')), findsNothing);
      expect(find.text('1 selected'), findsOneWidget);
      await tester.tap(find.byKey(const Key('student-13')));
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);

      await search(tester, '');
      expect(ticked(tester, 11), isTrue);
      expect(ticked(tester, 13), isTrue);
    });
  });

  testWidgets('a phone number typed as the app shows it is searched as plain digits', (tester) async {
    await openStudents(tester);
    for (final (typed, sent) in [('98765 43210', '9876543210'), ('98765 4', '987654'), ('Anu K', 'Anu K')]) {
      await tester.enterText(find.byKey(const Key('students-search')), typed);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(services.api.studentQueries.last.search, sent);
    }
  });

  testWidgets('tapping a row opens the student page', (tester) async {
    await openStudents(tester);
    await tester.tap(find.byKey(const Key('student-11')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-details')), findsOneWidget);
  });
}
