// AOS26: the level filter shows each level's count when the server sends one (#138).

import 'package:aos_academy_app/domain/models/student.dart';
import 'package:aos_academy_app/ui/core/ui/level_filter_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(List<LevelChoice> choices, {double scale = 1}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: const Size(360, 640), textScaler: TextScaler.linear(scale)),
        child: Scaffold(
          body: LevelFilterButton(choices: choices, selected: 3, keyPrefix: 'bar', onSelected: (_) {}),
        ),
      ),
    );

void main() {
  const counted = [
    LevelChoice(value: 0, words: 'Pre-level', count: 0),
    LevelChoice(value: 3, words: 'Level 3', count: 42),
  ];

  test('a level reads its count from the server, and none from an older one', () {
    expect(LevelChoice.fromJson({'value': 3, 'words': 'Level 3', 'count': 42}).label, 'Level 3 42');
    expect(LevelChoice.fromJson({'value': 3, 'words': 'Level 3'}).label, 'Level 3');
  });

  testWidgets('with counts, each level shows its count after the words', (tester) async {
    await tester.pumpWidget(_host(counted));
    expect(find.text('Level 3 · 42'), findsOneWidget, reason: 'the picked level');
    await tester.tap(find.byKey(const Key('bar-dropdown')));
    await tester.pumpAndSettle();
    expect(find.text('Pre-level 0'), findsOneWidget);
  });

  testWidgets('with no level picked, the total follows "All levels" when there is one', (tester) async {
    Future<void> pump(int? allCount) => tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: LevelFilterButton(
              choices: counted,
              selected: null,
              allCount: allCount,
              keyPrefix: 'bar',
              onSelected: (_) {},
            ),
          ),
        ));
    await pump(82);
    expect(find.text('All levels · 82'), findsOneWidget);
    await pump(null);
    expect(find.text('All levels'), findsOneWidget);
  });

  testWidgets('All works after the chosen one has gone from the list', (tester) async {
    var picks = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: LevelFilterButton(
          choices: const [LevelChoice(value: 3, words: 'Level 3')],
          selected: 5, // a level that left the list after a reload, say
          keyPrefix: 'bar',
          onSelected: (_) => picks += 1,
        ),
      ),
    ));
    await tester.tap(find.byKey(const Key('bar-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bar-menu-all')).last);
    await tester.pumpAndSettle();
    expect(picks, 1);
  });

  testWidgets('without counts the words stand alone, as on other screens', (tester) async {
    await tester.pumpWidget(_host(const [LevelChoice(value: 3, words: 'Level 3')]));
    expect(find.text('Level 3'), findsOneWidget);
  });

  testWidgets('at 1.3x text on a 360 px phone nothing clips', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_host(counted, scale: 1.3));
    await tester.tap(find.byKey(const Key('bar-dropdown')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Level 3 42'), findsWidgets);
  });
}
