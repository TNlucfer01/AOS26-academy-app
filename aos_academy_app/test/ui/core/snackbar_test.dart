// AOS26: how long a message at the bottom stays (UX check, 27 Dec 2026): a
// success or an Undo leaves by itself, a failure stays until it is closed.

import 'package:aos_academy_app/ui/core/ui/snackbar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> show(WidgetTester tester, void Function(BuildContext) say) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(builder: (context) => TextButton(onPressed: () => say(context), child: const Text('Go'))),
      ),
    ));
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
  }

  Future<void> waitPastFiveSeconds(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  }

  testWidgets('Undo leaves after five seconds', (tester) async {
    await show(tester, (context) => showMessage(context, 'Level changed.', onUndo: () {}));
    expect(find.byKey(const Key('message-undo')), findsOneWidget);
    await waitPastFiveSeconds(tester);
    expect(find.text('Level changed.'), findsNothing);
  });

  testWidgets('a failure has an icon and stays until it is closed', (tester) async {
    await show(tester, (context) => showMessage(context, "Couldn't start the call.", failed: true));
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    await waitPastFiveSeconds(tester);
    expect(find.text("Couldn't start the call."), findsOneWidget);

    await tester.tap(find.descendant(of: find.byType(SnackBar), matching: find.byType(IconButton)));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't start the call."), findsNothing);
  });
}
