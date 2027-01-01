// AOS26: the growth graph in words, for screen readers (agreed 21 Dec 2026).

import 'package:aos_academy_app/domain/models/student_page.dart';
import 'package:aos_academy_app/ui/student_page/widgets/growth_graph.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

StudentResult _result(DateTime takenAt, {double? accuracy, int? seconds}) => StudentResult(
      attemptId: 1,
      assessmentId: 1,
      name: 'Weekly test',
      takenAt: takenAt,
      levelName: 'Level 1',
      score: 40,
      outOf: 50,
      accuracyPercent: accuracy,
      timeTakenSeconds: seconds,
    );

void main() {
  final first = _result(DateTime.utc(2026, 11, 10, 5), accuracy: 80, seconds: 540);
  final last = _result(DateTime.utc(2026, 12, 10, 5), accuracy: 90, seconds: 630);

  test('says how many tests, when, and from what to what', () {
    expect(
      growthSummary([first, last]),
      '2 tests, 10 Nov to 10 Dec. Correct answers from 80% to 90%. Time taken from 9 min to 10.5 min.',
    );
  });

  test('one test has no from and to, and an unmarked one is left out', () {
    expect(growthSummary([first]), '1 test, 10 Nov. Correct answers 80%. Time taken 9 min.');
    expect(growthSummary([_result(DateTime.utc(2026, 11, 10, 5))]), '1 test, 10 Nov.');
  });

  testWidgets('a screen reader hears it in place of the drawing', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: GrowthGraph(results: [first, last]))));
    expect(find.bySemanticsLabel(growthSummary([first, last])), findsOneWidget);
    expect(find.bySemanticsLabel('100%'), findsNothing);
    handle.dispose();
  });
}
