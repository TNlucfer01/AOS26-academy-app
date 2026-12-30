// AOS26: New announcement on the Messages tab (#140).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  const text = Key('announcement-text');
  const send = Key('announcement-send');

  Future<void> openMessages(WidgetTester tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Messages'));
    await tester.pumpAndSettle();
  }

  Future<void> openSheet(WidgetTester tester) async {
    await openMessages(tester);
    await tester.tap(find.byKey(const Key('messages-announce')));
    await tester.pumpAndSettle();
  }

  bool canSend(WidgetTester tester) => tester.widget<FilledButton>(find.byKey(send)).onPressed != null;

  testWidgets('Send is off until there is text, and the box counts down from 500', (tester) async {
    await openSheet(tester);
    expect(find.text('500 characters left'), findsOneWidget);
    expect(canSend(tester), isFalse);

    await tester.enterText(find.byKey(text), '   ');
    await tester.pump();
    expect(canSend(tester), isFalse, reason: 'spaces are no text');

    await tester.enterText(find.byKey(text), 'Holiday');
    await tester.pump();
    expect(find.text('493 characters left'), findsOneWidget);
    expect(canSend(tester), isTrue);

    await tester.enterText(find.byKey(text), 'x' * 501);
    await tester.pump();
    expect(find.text('1 character too many'), findsOneWidget);
    expect(canSend(tester), isFalse);
  });

  testWidgets('sent to all families, it is at the top of Messages with its channel', (tester) async {
    await openSheet(tester);
    await tester.enterText(find.byKey(text), 'Holiday on Friday.');
    await tester.pump();
    await tester.tap(find.text('Send to all families'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('announcement-sheet')), findsNothing);
    expect(find.text('Announcement sent to 2 families.'), findsOneWidget);
    expect(find.text('Announcement'), findsOneWidget, reason: 'the kind as a badge');
    expect(find.text('Holiday on Friday.'), findsOneWidget);
    expect(find.text('All families · 2 families · Student app 2 delivered'), findsOneWidget);
  });

  testWidgets('two announcements on one day are two rows', (tester) async {
    await openSheet(tester);
    for (final words in ['Holiday on Friday.', 'Fees are due.']) {
      if (words != 'Holiday on Friday.') {
        await tester.tap(find.byKey(const Key('messages-announce')));
        await tester.pumpAndSettle();
      }
      await tester.enterText(find.byKey(text), words);
      await tester.pump();
      await tester.tap(find.byKey(send));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 6)); // the message over the button goes
      await tester.pumpAndSettle();
    }
    final first = tester.getTopLeft(find.text('Fees are due.')).dy;
    expect(first, lessThan(tester.getTopLeft(find.text('Holiday on Friday.')).dy), reason: 'newest first');
  });

  testWidgets("it can go to one level's families only", (tester) async {
    await openSheet(tester);
    await tester.enterText(find.byKey(text), 'Level 2 test on Monday.');
    await tester.tap(find.byKey(const Key('announcement-audience')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Level 2').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send to Level 2'));
    await tester.pumpAndSettle();

    expect(services.api.familyMessages.map((m) => m.studentName), ['Anitha'], reason: 'Kavin waits for approval');
    expect(find.text('Announcement sent to 1 family.'), findsOneWidget);
    expect(find.text('Level 2 test on Monday.'), findsOneWidget);
    expect(find.textContaining('Student app · Not seen yet'), findsOneWidget);
  });

  testWidgets('a refusal shows in the sheet and keeps the text', (tester) async {
    services.api.refuse(
      'POST /announcements',
      code: 'NO_AUDIENCE',
      field: 'level',
      message: 'You have no active students yet, so there is nobody to send this to.',
    );
    await openSheet(tester);
    await tester.enterText(find.byKey(text), 'Holiday');
    await tester.pump();
    await tester.tap(find.byKey(send));
    await tester.pumpAndSettle();
    expect(find.textContaining('nobody to send this to'), findsOneWidget);
    expect(find.text('Holiday'), findsOneWidget);
    expect(canSend(tester), isTrue, reason: 'it can be tried again');
  });

  testWidgets('an ended plan hides the button', (tester) async {
    services.api.academies.first.standing = 'expired';
    await openMessages(tester);
    expect(find.byKey(const Key('messages-announce')), findsNothing);
  });

  testWidgets('the sheet fits a 360 px phone with large text and the keyboard up', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openSheet(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(send));
    await tester.pumpAndSettle();
    expect(find.byKey(send).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
