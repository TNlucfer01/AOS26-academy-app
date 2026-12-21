// AOS26: narrow-screen fixes from the UX review of 21 Dec 2026: bottom tab
// labels keep to one line (shrinking together, or hiding), the bar has no
// tooltips to trip a resize, the floating button leaves room under the last
// row and keeps to its icon on narrow screens, and the level chips turn into
// one labelled menu button instead of being cut to "Lev".

import 'package:aos_academy_app/domain/models/student.dart';
import 'package:aos_academy_app/ui/assessments/widgets/assessments_screen.dart';
import 'package:aos_academy_app/ui/core/ui/level_chip_bar.dart';
import 'package:aos_academy_app/ui/shell/widgets/app_tab.dart';
import 'package:aos_academy_app/ui/shell/widgets/nav_label_fit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  group('fitNavLabels', () {
    const style = TextStyle(fontSize: 10);
    const labels = ['Home', 'Competitions'];

    double widest() {
      final painter = TextPainter(
        text: const TextSpan(text: 'Competitions', style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      final w = painter.width;
      painter.dispose();
      return w;
    }

    testWidgets('labels that fit keep their own size', (tester) async {
      final w = widest();
      final fit = fitNavLabels(width: 2 * (w + navLabelPadding), labels: labels, style: style);
      expect(fit.show, isTrue);
      expect(fit.scale, 1);
    });

    testWidgets('labels a little too long shrink together to fit one line', (tester) async {
      final w = widest();
      final fit = fitNavLabels(width: 2 * (0.9 * w + navLabelPadding), labels: labels, style: style);
      expect(fit.show, isTrue);
      expect(fit.scale, closeTo(0.9, 0.001));
    });

    testWidgets('labels that would shrink past 85 % hide instead', (tester) async {
      final w = widest();
      final fit = fitNavLabels(width: 2 * (0.6 * w + navLabelPadding), labels: labels, style: style);
      expect(fit.show, isFalse);
    });

    testWidgets("the person's own larger text counts", (tester) async {
      final w = widest();
      final fit = fitNavLabels(
        width: 2 * (w + navLabelPadding),
        labels: labels,
        style: style,
        textScaler: const TextScaler.linear(2),
      );
      expect(fit.show, isFalse);
    });
  });

  group('the app at phone widths', () {
    late FakeServices services;
    setUp(() => services = FakeServices());

    Future<void> openAt(WidgetTester tester, double width, {String tab = 'Home'}) async {
      await tester.binding.setSurfaceSize(Size(width, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await pumpAcademyApp(tester, services);
      await logInAsSri(tester);
      if (tab != 'Home') {
        await tester.tap(find.widgetWithText(NavigationDestination, tab));
        await tester.pumpAndSettle();
      }
    }

    final bar = find.byKey(const Key('bottom-tabs'));

    for (final width in [280.0, 320.0, 375.0]) {
      testWidgets('at ${width.toInt()} px the tab bar shows no tooltips and nothing overflows', (tester) async {
        await openAt(tester, width, tab: 'Competitions');
        expect(tester.takeException(), isNull);
        // An empty message makes Tooltip return its child: no overlay to lay out.
        final tips = tester.widgetList<Tooltip>(find.descendant(of: bar, matching: find.byType(Tooltip)));
        expect(tips.where((t) => (t.message ?? '').isNotEmpty), isEmpty);
      });
    }

    testWidgets('resizing from 412 to 280 px and back on Competitions throws nothing', (tester) async {
      await openAt(tester, 412, tab: 'Competitions');
      for (final width in [360.0, 320.0, 280.0, 320.0, 412.0]) {
        await tester.binding.setSurfaceSize(Size(width, 900));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'at $width px');
      }
    });

    testWidgets('wide enough, every tab label shows on one line', (tester) async {
      await openAt(tester, 1200);
      final home = tester.getSize(find.descendant(of: bar, matching: find.text('Home'))).height;
      for (final tab in appTabs) {
        final label = find.descendant(of: bar, matching: find.text(tab.label));
        expect(tester.getSize(label).height, home, reason: '${tab.label} keeps to one line');
      }
    });

    testWidgets('the list leaves room under its last row for the floating button', (tester) async {
      await openAt(tester, 375, tab: 'Assessments');
      final screen = find.byType(AssessmentsScreen);
      final list = tester.widget<ListView>(find.descendant(of: screen, matching: find.byType(ListView)));
      final fab = tester.getSize(find.descendant(of: screen, matching: find.byType(FloatingActionButton)));
      expect((list.padding! as EdgeInsets).bottom, greaterThanOrEqualTo(fab.height + 2 * 16));
    });

    testWidgets('under 400 px the floating button keeps to its icon; wider it has its words', (tester) async {
      final semantics = tester.ensureSemantics();
      addTearDown(semantics.dispose);
      await openAt(tester, 375, tab: 'Students');
      expect(find.text('Add student'), findsNothing);
      expect(find.bySemanticsLabel('Add student'), findsOneWidget);
      await tester.binding.setSurfaceSize(const Size(600, 900));
      await tester.pumpAndSettle();
      expect(find.text('Add student'), findsOneWidget);
    });
  });

  group('LevelChipBar', () {
    const choices = [
      LevelChoice(value: 0, words: 'Pre-level'),
      LevelChoice(value: 1, words: 'Level 1'),
      LevelChoice(value: 2, words: 'Level 2'),
      LevelChoice(value: 8, words: 'Level 8'),
    ];

    Future<void> pumpBar(WidgetTester tester, double width, int? selected, ValueChanged<int> onSelected) =>
        tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: width,
                  child: LevelChipBar(
                    choices: choices,
                    selected: selected,
                    keyPrefix: 'lv',
                    onSelected: onSelected,
                  ),
                ),
              ),
            ),
          ),
        );

    testWidgets('under 400 px no level chip is cut: one menu button names the chosen level', (tester) async {
      int? picked;
      await pumpBar(tester, 375, null, (v) => picked = v);
      expect(find.byType(FilterChip), findsNothing);
      expect(find.text('All levels'), findsOneWidget);
      await tester.tap(find.byKey(const Key('lv-dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lv-menu-0')));
      await tester.pumpAndSettle();
      expect(picked, 0);

      await pumpBar(tester, 375, 0, (_) {});
      expect(tester.widget<Text>(find.byKey(const Key('lv-chosen'))).data, 'Pre-level');
      expect(tester.takeException(), isNull);
    });

    testWidgets('from 400 px the chips show as before', (tester) async {
      await pumpBar(tester, 600, null, (_) {});
      expect(find.byKey(const Key('lv-1')), findsOneWidget);
      expect(find.byKey(const Key('lv-chosen')), findsNothing);
    });
  });
}
