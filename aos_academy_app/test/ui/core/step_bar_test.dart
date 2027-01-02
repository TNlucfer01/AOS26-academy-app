// AOS26: the step bar under a step flow's app bar (#133).

import 'package:aos_academy_app/ui/core/ui/step_bar.dart';
import 'package:aos_academy_app/ui/core/themes/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(int current, {double scale = 1}) => MediaQuery(
      data: MediaQueryData(size: const Size(360, 640), textScaler: TextScaler.linear(scale)),
      child: MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            title: const Text('New test'),
            bottom: StepBar(
              names: const ['Details', 'Students', 'Questions', 'Review'],
              current: current,
              textScaler: TextScaler.linear(scale),
            ),
          ),
        ),
      ),
    );

Color? _fill(WidgetTester tester, int i) {
  final box = tester.widget<Container>(
    find.descendant(of: find.byKey(Key('step-bar-$i')), matching: find.byType(Container)).first,
  );
  return (box.decoration! as BoxDecoration).color;
}

void main() {
  testWidgets('names every step and fills up to the one you are on', (tester) async {
    await tester.pumpWidget(_host(1));
    expect(find.text('Details'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget, reason: 'step 1 is done');
    expect(find.text('2'), findsOneWidget, reason: 'the step you are on shows its number');
    expect(_fill(tester, 1), AppColors.bgBrand);
    expect(_fill(tester, 2), isNull, reason: 'later steps are outlined');
  });

  testWidgets('a screen reader hears the step as one sentence', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(2));
    expect(find.bySemanticsLabel('Step 3 of 4, Questions'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('fits a 360 px phone at 1.3x text', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_host(0, scale: 1.3));
    expect(tester.takeException(), isNull);
  });
}
