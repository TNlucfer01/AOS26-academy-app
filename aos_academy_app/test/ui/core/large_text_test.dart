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

/// The page's own list, not the sideways scroll inside a text box.
final _page = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last;

void main() {
  late FakeServices services;

  // The app's own font: the test font is far wider, so it can't tell what fits.
  setUpAll(() async {
    final inter = FontLoader('Inter');
    for (final weight in [400, 500, 600, 700]) {
      inter.addFont(rootBundle.load('assets/fonts/Inter-$weight.ttf'));
    }
    await inter.load();
  });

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
