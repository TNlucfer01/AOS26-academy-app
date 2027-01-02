// AOS26: the shared components built on the Bright Markitech tokens: cards,
// section titles, number tiles, callouts, badges and header buttons.

import 'package:aos_academy_app/ui/core/themes/app_theme.dart';
import 'package:aos_academy_app/ui/core/ui/app_card.dart';
import 'package:aos_academy_app/ui/core/ui/callout.dart';
import 'package:aos_academy_app/ui/core/ui/header_button.dart';
import 'package:aos_academy_app/ui/core/ui/info_row.dart';
import 'package:aos_academy_app/ui/core/ui/section_title.dart';
import 'package:aos_academy_app/ui/core/ui/stat_tile.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'themes/contrast.dart';

Future<void> pump(WidgetTester tester, Widget child, {double width = 400}) => tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    );

/// The colour a Text with no colour of its own is drawn in: the nearest
/// DefaultTextStyle above it.
Color textColour(WidgetTester tester, String text) => tester
    .widget<DefaultTextStyle>(find.ancestor(of: find.text(text), matching: find.byType(DefaultTextStyle)).first)
    .style
    .color!;

void main() {
  group('theme', () {
    test('headers are royal blue with white title and icons', () {
      final bar = AppTheme.light().appBarTheme;
      expect(bar.backgroundColor, AppColors.bgBrand);
      expect(bar.foregroundColor, AppColors.textOnBrand);
      expect(bar.titleTextStyle?.color, AppColors.textOnBrand);
      expect(bar.iconTheme?.color, AppColors.textOnBrand);
      expect(bar.actionsIconTheme?.color, AppColors.textOnBrand);
    });

    test('floating buttons are blue: amber is for money (AD-42)', () {
      final fab = AppTheme.light().floatingActionButtonTheme;
      expect(fab.backgroundColor, AppColors.bgBrand);
      expect(fab.foregroundColor, AppColors.textOnBrand);
      expect(contrast(fab.foregroundColor!, fab.backgroundColor!), greaterThanOrEqualTo(4.5));
    });

    test('the page is soft blue-white and cards are white with 12 px corners', () {
      final theme = AppTheme.light();
      expect(theme.scaffoldBackgroundColor, const Color(0xFFF8FAFF));
      expect(theme.cardTheme.color, AppColors.bgSurface);
      final shape = theme.cardTheme.shape as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(AppSizes.radiusLarge));
    });
  });

  group('AppCard', () {
    testWidgets('pads its content and is a button only with onTap', (tester) async {
      await pump(tester, const AppCard(key: Key('card'), child: Text('Inside')));
      final card = tester.getRect(find.byKey(const Key('card')));
      final text = tester.getRect(find.text('Inside'));
      expect(text.left - card.left, AppSizes.space4);
      expect(text.top - card.top, AppSizes.space4);
      expect(find.descendant(of: find.byKey(const Key('card')), matching: find.byType(InkWell)), findsNothing);
    });

    testWidgets('a tap anywhere on a tappable card reaches it', (tester) async {
      var taps = 0;
      await pump(tester, AppCard(key: const Key('card'), onTap: () => taps++, child: const SizedBox(height: 60)));
      await tester.tapAt(tester.getRect(find.byKey(const Key('card'))).bottomRight - const Offset(4, 4));
      expect(taps, 1);
    });
  });

  group('SectionTitle', () {
    testWidgets('is a heading with space above, except the first', (tester) async {
      await pump(tester, const Column(children: [SectionTitle('Needs you', first: true), SectionTitle('Tests')]));
      expect(tester.getRect(find.text('Needs you')).top, 0);
      final gap = tester.getRect(find.text('Tests')).top - tester.getRect(find.text('Needs you')).bottom;
      expect(gap, AppSizes.space2 + AppSizes.space6);
      final semantics = tester.widget<Semantics>(
        find.ancestor(of: find.text('Tests'), matching: find.byType(Semantics)).first,
      );
      expect(semantics.properties.header, isTrue);
    });
  });

  group('StatTileRow', () {
    for (final width in [280.0, 375.0]) {
      testWidgets('at ${width.toInt()} px four tiles make two rows of two, labels whole', (tester) async {
        await pump(
          tester,
          const StatTileRow(
            tiles: [
              StatTile(key: Key('t1'), value: '12', label: 'Tests'),
              StatTile(key: Key('t2'), value: '86.5%', label: 'Average marks'),
              StatTile(key: Key('t3'), value: '1,234,567', label: 'Correct answers'),
              StatTile(key: Key('t4'), value: 'Dec 2026', label: 'Last test'),
            ],
          ),
          width: width,
        );
        expect(tester.takeException(), isNull);
        final w1 = tester.getSize(find.byKey(const Key('t1'))).width;
        expect(tester.getSize(find.byKey(const Key('t4'))).width, w1);
        expect(w1 * 2 + AppSizes.space2, closeTo(width, 0.5));
        double top(String key) => tester.getTopLeft(find.byKey(Key(key))).dy;
        expect(top('t2'), top('t1'));
        expect(top('t4'), top('t3'));
        expect(top('t3'), greaterThan(top('t1')));
        for (final label in ['Average marks', 'Correct answers']) {
          final text = tester.renderObject<RenderParagraph>(find.text(label));
          expect(text.didExceedMaxLines, isFalse, reason: '$label is cut');
        }
      });
    }

    testWidgets('the number is royal blue and readable on its tile', (tester) async {
      await pump(tester, const StatTileRow(tiles: [StatTile(value: '12', label: 'tests')]));
      final number = tester.widget<Text>(find.text('12'));
      expect(number.style?.color, AppColors.textBrand);
      expect(contrast(AppColors.textBrand, AppColors.bgBrandSubtle), greaterThanOrEqualTo(4.5));
    });
  });

  group('Callout', () {
    for (final tone in CalloutTone.values) {
      testWidgets('${tone.name}: tinted, with readable text and its icon', (tester) async {
        await pump(
          tester,
          Callout(key: const Key('callout'), tone: tone, icon: Icons.info_outline, child: const Text('Heads up')),
        );
        final c = Callout.colours(tone);
        final box = tester.widget<Container>(
          find.descendant(of: find.byKey(const Key('callout')), matching: find.byType(Container)).first,
        );
        expect((box.decoration! as BoxDecoration).color, c.background);
        expect(textColour(tester, 'Heads up'), c.text);
        expect(contrast(c.text, c.background), greaterThanOrEqualTo(4.5));
        expect(tester.widget<Icon>(find.byIcon(Icons.info_outline)).color, c.text);
      });
    }
  });

  group('StatusBadge', () {
    for (final tone in BadgeTone.values) {
      testWidgets('${tone.name} badge text is readable', (tester) async {
        await pump(tester, StatusBadge(key: const Key('badge'), words: 'Paid', tone: tone));
        final box = tester.widget<DecoratedBox>(
          find.descendant(of: find.byKey(const Key('badge')), matching: find.byType(DecoratedBox)).first,
        );
        final background = (box.decoration as BoxDecoration).color!;
        final text = tester.widget<Text>(find.text('Paid')).style!.color!;
        expect(contrast(text, background), greaterThanOrEqualTo(4.5));
      });
    }
  });

  group('HeaderButton', () {
    testWidgets('reads white on the royal blue header, enabled or not', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            appBar: AppBar(
              title: const Text('Weekly 14'),
              actions: [
                HeaderButton(onPressed: () {}, child: const Text('Close')),
                const HeaderButton(onPressed: null, child: Text('Busy')),
              ],
            ),
          ),
        ),
      );
      final close = textColour(tester, 'Close');
      expect(close, AppColors.textOnBrand);
      expect(contrast(close, AppColors.bgBrand), greaterThanOrEqualTo(4.5));
      final busy = textColour(tester, 'Busy');
      expect(busy.a, lessThan(1));
      expect(busy.r, AppColors.textOnBrand.r);
    });
  });
}
