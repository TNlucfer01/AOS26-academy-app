// AOS26: nothing is cut with large text or on a small phone (#245, AD-42):
// Home, the student page, the step flows and the test results at 320 px wide
// with text at 1x, 1.3x and 2x, and New test on its side.

import 'package:aos_academy_app/routing/routes.dart';
import 'package:aos_academy_app/ui/core/ui/filter_menu_button.dart';
import 'package:aos_academy_app/ui/core/ui/step_bar.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/fakes/services/fake_api_client.dart';
import '../../../testing/fonts.dart';
import '../../../testing/models/fake_academy.dart';
import '../../../testing/models/fake_competitions.dart';
import '../../../testing/models/fake_students.dart';

/// The text [finder] shows is all there: no "..." and no word split over two lines.
void expectWhole(WidgetTester tester, Finder finder) {
  final text = tester.renderObject<RenderParagraph>(
    find.descendant(of: finder, matching: find.byType(RichText), matchRoot: true),
  );
  final words = text.text.toPlainText();
  expect(text.didExceedMaxLines, isFalse, reason: '"$words" is cut');
  expect(text.size.width, greaterThanOrEqualTo(text.getMinIntrinsicWidth(double.infinity) - 0.01),
      reason: '"$words" breaks inside a word');
}

/// The texts that are cut or split inside a word, on the screen and further down each list.
Future<Set<String>> cutWords(WidgetTester tester, String where) async {
  final cut = <String>{};
  void look() {
    for (final element in find.byType(RichText).evaluate()) {
      final text = element.renderObject! as RenderParagraph;
      if (element.findAncestorWidgetOfExactType<Icon>() != null) continue;
      final words = text.text.toPlainText();
      if (text.didExceedMaxLines) cut.add('$where: "$words" is cut');
      if (text.size.width < text.getMinIntrinsicWidth(double.infinity) - 0.01) cut.add('$where: "$words" breaks inside a word');
    }
  }

  look();
  for (final scrollable in tester.stateList<ScrollableState>(find.byType(Scrollable)).toList()) {
    if (!scrollable.mounted || scrollable.axisDirection != AxisDirection.down) continue;
    final position = scrollable.position;
    for (var before = -1.0; scrollable.mounted && position.pixels > before;) {
      before = position.pixels;
      position.jumpTo((before + position.viewportDimension * 0.8).clamp(0, position.maxScrollExtent));
      await tester.pump();
      look();
    }
    if (scrollable.mounted) position.jumpTo(0);
    await tester.pump();
  }
  if (tester.takeException() case final problem?) cut.add('$where: $problem');
  return cut;
}

/// The page's own list, not the sideways scroll inside a text box.
final _page = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last;

void main() {
  late FakeServices services;

  setUpAll(loadInter);

  setUp(() => services = FakeServices());

  /// Not setSurfaceSize: MediaQuery (and so the orientation) doesn't see that one.
  void resize(WidgetTester tester, Size size) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
  }

  /// Logs in on a wide phone, then turns it into a [size] one with [scale] text.
  Future<void> open(WidgetTester tester, {Size size = const Size(320, 640), double scale = 1, String? tab}) async {
    resize(tester, const Size(500, 1600));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    if (tab != null) {
      await tester.tap(find.widgetWithText(NavigationDestination, tab));
      await tester.pumpAndSettle();
    }
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    resize(tester, size);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final target = find.byKey(Key(key));
    if (target.evaluate().isEmpty) {
      await tester.scrollUntilVisible(target, 100, scrollable: _page);
    }
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  /// Every filter on the page starts at the left edge or after another one, with all its words.
  void expectFiltersWhole(WidgetTester tester, int count) {
    final filters = find.byType(FilterMenuButton);
    expect(filters, findsNWidgets(count));
    expect(tester.getTopLeft(filters.first).dx, 16);
    for (var i = 0; i < count; i++) {
      expectWhole(tester, find.descendant(of: filters.at(i), matching: find.byType(Text)));
      expect(tester.getRect(filters.at(i)).right, lessThanOrEqualTo(304));
    }
  }

  Future<void> openKeyboard(WidgetTester tester) async {
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
  }

  for (final scale in [1.0, 1.3, 2.0]) {
    group('320 px wide, text at ${scale}x:', () {
      testWidgets('Home tiles show every word, stacked', (tester) async {
        await open(tester, scale: scale);
        for (final (tile, words) in [
          ('students', ['Students', '12 / 50', 'of your limit']),
          ('credits', ['Credits', '165', 'of 200']),
          ('plan', ['Plan', '30 days', 'ends 31 Jan']),
        ]) {
          for (final word in words) {
            expectWhole(
              tester,
              find.descendant(of: find.byKey(Key('home-tile-$tile')), matching: find.text(word)),
            );
          }
        }
        final students = tester.getRect(find.byKey(const Key('home-tile-students')));
        final credits = tester.getRect(find.byKey(const Key('home-tile-credits')));
        expect(credits.top, greaterThan(students.bottom));
        expect(credits.width, students.width);
        expect(tester.takeException(), isNull);
      });

      testWidgets('the student header keeps the name, phone and initials whole', (tester) async {
        services.api.students.add(FakeStudent(1, fakeStudent(15, 'Aarav Krishnan', 3))..parentPhone = '91000 00060');
        await open(tester, scale: scale, tab: 'Students');
        await tap(tester, 'student-15');

        final card = find.byKey(const Key('student-details'));
        Finder inCard(String words) => find.descendant(of: card, matching: find.text(words));
        expectWhole(tester, inCard('Aarav Krishnan'));
        expectWhole(tester, inCard('Level 3'));
        final phone = tester.renderObject<RenderParagraph>(
          find.descendant(of: inCard('91000 00060'), matching: find.byType(RichText)),
        );
        expect(
          phone.getBoxesForSelection(const TextSelection(baseOffset: 0, extentOffset: 11)).map((b) => b.top).toSet(),
          hasLength(1),
          reason: 'the phone number is on one line',
        );
        final initials = tester.getRect(inCard('AK'));
        final circle = tester.getRect(find.byKey(const Key('student-initials')));
        expect(circle.expandToInclude(initials), circle, reason: 'the initials stay in their circle');
        expectWhole(tester, inCard('AK'));
        expect(tester.takeException(), isNull);
      });

      testWidgets('Students: the filters and the selection bar are whole, also over the keyboard', (tester) async {
        await open(tester, scale: scale, tab: 'Students');
        await tap(tester, 'shell-select');
        expectFiltersWhole(tester, 2);
        for (final words in ['0 selected', 'Promote', 'Change level']) {
          expectWhole(
            tester,
            find.descendant(of: find.byKey(const Key('students-selection')), matching: find.text(words)),
          );
        }
        expect(tester.getRect(find.byKey(const Key('student-11'))).top,
            lessThan(tester.getRect(find.byKey(const Key('students-selection'))).top));
        await openKeyboard(tester);
        await tester.enterText(find.byKey(const Key('students-search')), 'nobody');
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.text('No students match.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Promote: the filters and the selection bar are whole, also over the keyboard', (tester) async {
        await open(tester, scale: scale, tab: 'Students');
        Navigator.of(tester.element(find.byType(Scaffold).first)).pushNamed(Routes.promote);
        await tester.pumpAndSettle();
        await tap(tester, 'promote-select-all');
        expectFiltersWhole(tester, 2);
        for (final words in ['2 selected', 'Promote']) {
          expectWhole(tester, find.descendant(of: find.byKey(const Key('promote-bar')), matching: find.text(words)));
        }
        await openKeyboard(tester);
        await tester.enterText(find.byKey(const Key('promote-search')), 'nobody');
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.text('No matches for "nobody".'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Register students: the filters are whole, also over the keyboard', (tester) async {
        await open(tester, scale: scale);
        Navigator.of(tester.element(find.byType(Scaffold).first)).pushNamed(Routes.registerStudents(1));
        await tester.pumpAndSettle();
        expectFiltersWhole(tester, 1);
        await tap(tester, 'register-next');
        expectFiltersWhole(tester, 2);
        await openKeyboard(tester);
        expect(tester.takeException(), isNull);
      });

      for (final (flow, names) in [
        ('New test', ['Details', 'Students', 'Questions', 'Review']),
        ('Register students', ['Level and time', 'Students', 'Pay']),
      ]) {
        testWidgets('$flow: step names are whole and apart, with no blue strip', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          resize(tester, const Size(320, 640));
          await tester.pumpWidget(MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                appBar: AppBar(
                  title: Text(flow),
                  bottom: StepBar(names: names, current: 0, textScaler: MediaQuery.textScalerOf(context)),
                ),
              ),
            ),
          ));
          var end = 0.0;
          for (final name in names) {
            expectWhole(tester, find.text(name));
            final rect = tester.getRect(find.text(name));
            expect(rect.left, greaterThanOrEqualTo(end + 4), reason: '$name touches the one before');
            end = rect.right;
          }
          final bar = tester.getRect(find.byKey(const Key('step-current-1')));
          expect(bar.top, kToolbarHeight, reason: 'no blue strip over the steps');
          expect(bar.bottom, tester.getRect(find.byType(AppBar)).bottom, reason: 'no blue strip under the steps');
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('New test shows every step with nothing cut or overflowing', (tester) async {
        services.api.suggestedTestName = 'Test 15';
        await open(tester, scale: scale, tab: 'Tests');
        await tap(tester, 'assessments-new');
        for (final change in ['review-change-details', 'review-change-students', 'review-change-questions']) {
          await tap(tester, change);
          expectWhole(tester, find.textContaining('Next: '));
          expect(tester.takeException(), isNull, reason: change);
          while (find.byKey(const Key('new-next')).evaluate().isNotEmpty) {
            await tap(tester, 'new-next');
          }
        }
        expect(tester.takeException(), isNull);
      });

      testWidgets('long names and every other word are whole on every screen', (tester) async {
        final cut = <String>{};
        final api = services.api;
        api.competitions.insert(0, FakeCompetition(id: 9, name: 'Tamil Nadu State Open Abacus and Mental Arithmetic Cup 2027'));
        api.registrations.add(
          FakeRegistration(id: 90, competitionId: 9, academyId: 1, studentId: 11, studentName: 'Aarav Krishnan Kumar'),
        );
        api.students.firstWhere((s) => s.student.id == 11).student = fakeStudent(11, 'Aarav Krishnan Kumar', 1);
        api.assessments.firstWhere((a) => a.id == 10)
          ..name = 'Monthly test for December and January'
          ..results = {11: (score: 46, outOf: 50, seconds: 492)};
        api.students.add(FakeStudent(1, fakeStudent(14, 'Bhavana Kumar', 2)));
        api.planPayments.insert(
          0,
          FakePlanPayment(id: 44, academyId: 1, description: 'Renew · Standard', amountPaise: 118000, status: 'pending'),
        );
        api.familyMessages.add(
          FakeFamilyMessage(id: 1, academyId: 1, studentName: 'Aarav Krishnan Kumar', triggerWords: 'Test sent'),
        );
        await open(tester, scale: scale);
        final navigator = Navigator.of(tester.element(find.byType(Scaffold).first));
        for (final tab in ['Home', 'Students', 'Tests', 'Competitions', 'Messages']) {
          await tester.tap(find.widgetWithText(NavigationDestination, tab));
          await tester.pumpAndSettle();
          cut.addAll(await cutWords(tester, tab));
        }
        for (final route in [
          Routes.profile,
          Routes.changePassword,
          Routes.plan,
          Routes.renew,
          Routes.changePackage,
          Routes.addons,
          Routes.addStudent,
          Routes.importStudents,
          Routes.promote,
          Routes.student(11),
          Routes.assessment(10),
          Routes.attemptReview(10011),
          Routes.competition(9),
          Routes.competitionResults(3),
          Routes.newAssessment,
        ]) {
          navigator.pushNamed(route);
          await tester.pumpAndSettle();
          cut.addAll(await cutWords(tester, route));
          // What opens over the page.
          for (final key in ['plan-payment-44', 'results-tile-took', 'results-add']) {
            if (find.byKey(Key(key)).evaluate().isEmpty) continue;
            await tap(tester, key);
            cut.addAll(await cutWords(tester, key));
            navigator.pop();
            await tester.pumpAndSettle();
          }
          navigator.pop();
          await tester.pumpAndSettle();
        }

        await tap(tester, 'family-message-1');
        cut.addAll(await cutWords(tester, 'One message'));
        navigator.pop();
        await tester.pumpAndSettle();

        navigator.pushNamed(Routes.registerStudents(9));
        await tester.pumpAndSettle();
        cut.addAll(await cutWords(tester, 'Register, step 1'));
        await tap(tester, 'register-next');
        await tap(tester, 'register-pick-all');
        cut.addAll(await cutWords(tester, 'Register, step 2'));
        await tap(tester, 'register-next');
        cut.addAll(await cutWords(tester, 'Register, step 3'));
        expect(cut, isEmpty, reason: cut.join('\n'));
      });

      testWidgets('an academy with a logo keeps its whole name', (tester) async {
        services.api.academies[0] = FakeAcademy(
          id: 1,
          name: 'Sri Saraswathi Abacus and Maths Academy',
          email: 'sri@abacus.test',
          password: 'right password',
        )..logoUrl = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
        await open(tester, scale: scale);
        expect(await cutWords(tester, 'Home'), isEmpty);
      });

      testWidgets('a file with a long name is named in full', (tester) async {
        services.files.next = (
          name: 'Students of the Saturday class January 2027.xlsx',
          bytes: Uint8List.fromList(const [80, 75, 3, 4]),
        );
        await open(tester, scale: scale);
        Navigator.of(tester.element(find.byType(Scaffold).first)).pushNamed(Routes.importStudents);
        await tester.pumpAndSettle();
        await tap(tester, 'import-choose');
        expect(await cutWords(tester, 'Found'), isEmpty);
      });

      testWidgets('form problems and help lines wrap', (tester) async {
        await open(tester, scale: scale, tab: 'Students');
        await tap(tester, 'students-add');
        await tap(tester, 'add-approve');
        expect(await cutWords(tester, 'Add student'), isEmpty);
      });

      testWidgets('test results show the marks with the time under them', (tester) async {
        final weekly = services.api.assessments.firstWhere((a) => a.id == 10);
        weekly.results = {11: (score: 46, outOf: 50, seconds: 492)};
        services.api.students.firstWhere((s) => s.student.id == 11).student =
            fakeStudent(11, 'Aarav Krishnan', 1);
        await open(tester, scale: scale, tab: 'Tests');
        await tap(tester, 'assessment-10');
        final row = find.byKey(const Key('result-1-11'));
        await tester.scrollUntilVisible(row, 200, scrollable: _page);
        for (final words in ['Aarav Krishnan', '46/50', '8:12']) {
          expectWhole(tester, find.descendant(of: row, matching: find.text(words)));
        }
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('at 390 px and normal text the Home tiles stay side by side', (tester) async {
    await open(tester, size: const Size(390, 844));
    final tops = {
      for (final tile in ['students', 'credits', 'plan']) tester.getTopLeft(find.byKey(Key('home-tile-$tile'))).dy,
    };
    expect(tops, hasLength(1));
  });

  testWidgets('on its side, New test scrolls and its buttons take one row', (tester) async {
    services.api.suggestedTestName = 'Test 15';
    await open(tester, size: const Size(844, 390), tab: 'Tests');
    await tap(tester, 'assessments-new');

    final buttons = ['new-back', 'new-save-draft', 'new-send'];
    expect({for (final key in buttons) tester.getCenter(find.byKey(Key(key))).dy}, hasLength(1));

    await tap(tester, 'review-change-students');
    expect(tester.takeException(), isNull);
    final search = find.byKey(const Key('new-search'));
    final before = tester.getTopLeft(search).dy;
    await tester.drag(search, const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(search).dy, lessThan(before), reason: 'the search scrolls away with the list');
  });
}
