// AOS26: Messages shows whole sends, as the server counts them, and every
// message can be reached (review card 18).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/fakes/services/fake_api_client.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  /// Two Reminds of one test on one day, to the same two families.
  void remindTwice() {
    for (final (sendId, hour) in [(20, 9), (10, 5)]) {
      services.api.familyMessages.addAll([
        for (final (i, name) in ['Anu', 'Anitha'].indexed)
          FakeFamilyMessage(
            id: sendId + i,
            sendId: sendId,
            academyId: 1,
            studentName: name,
            trigger: 'assessment_reminder',
            triggerWords: 'Test reminder',
            about: 'Weekly 14',
            createdAt: DateTime.utc(2026, 12, 10, hour),
          ),
      ]);
    }
  }

  FakeFamilyMessage promotion() => FakeFamilyMessage(
        id: 1,
        academyId: 1,
        studentName: 'Kavin',
        trigger: 'promotion',
        triggerWords: 'Level change',
        about: 'Level 3',
      );

  Future<void> openMessages(WidgetTester tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Messages'));
    await tester.pumpAndSettle();
  }

  testWidgets('two Reminds on one day are two sends, each with its own families', (tester) async {
    remindTwice();
    await openMessages(tester);
    expect(find.text('2 families · Student app 2 delivered'), findsNWidgets(2));
    expect(find.textContaining('4 families'), findsNothing);
  });

  testWidgets('what the first part leaves out is one press away, and the kinds are all there', (tester) async {
    services.api.messageSendsAtOnce = 1;
    remindTwice();
    services.api.familyMessages.add(promotion());
    await openMessages(tester);
    expect(find.byKey(const Key('family-message-20')), findsOneWidget);
    expect(find.byKey(const Key('family-message-10')), findsNothing);

    await tester.tap(find.text('Show older messages'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('family-message-20')), findsOneWidget);
    expect(find.byKey(const Key('family-message-10')), findsOneWidget);
    await tester.tap(find.text('Show older messages'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('family-message-1')), findsOneWidget);
    expect(find.text('Show older messages'), findsNothing, reason: 'that was all');
  });

  testWidgets('a filter finds a message that was not on the screen yet', (tester) async {
    services.api.messageSendsAtOnce = 1;
    remindTwice();
    services.api.familyMessages.add(promotion());
    await openMessages(tester);
    await tester.tap(find.byKey(const Key('family-messages-kind')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Level change').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('family-message-1')), findsOneWidget);
    expect(find.byKey(const Key('family-message-20')), findsNothing);
  });
}
