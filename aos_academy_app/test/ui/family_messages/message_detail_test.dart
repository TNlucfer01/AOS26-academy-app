// AOS26: tapping a message on the Messages tab opens what was sent, to whom,
// when and how, with the text exactly as the family got it.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/fakes/services/fake_api_client.dart';

void main() {
  late FakeServices services;

  setUp(() {
    services = FakeServices();
    services.api.familyMessages.addAll([
      FakeFamilyMessage(
        id: 1,
        academyId: 1,
        studentName: 'Ravi S.',
        triggerWords: 'Assessment sent',
        about: 'Weekly 14',
        subject: 'Weekly 14: a test for Ravi S.',
        text: 'Hello,\n\nSri Abacus has sent Ravi S. a test: Weekly 14 (10 minutes).',
      ),
      FakeFamilyMessage(
        id: 2,
        academyId: 1,
        studentName: 'Asha K.',
        triggerWords: 'Student login',
        trigger: 'login_details',
        channel: 'email',
        recipient: 'asha.p@gmail.com',
      ),
    ]);
  });

  Future<void> openMessages(WidgetTester tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Messages'));
    await tester.pumpAndSettle();
  }

  testWidgets('a message opens with who it went to, how, when and its full text', (tester) async {
    await openMessages(tester);
    await tester.tap(find.byKey(const Key('family-message-1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('message-detail')), findsOneWidget);
    expect(find.text("Ravi S.'s family, in the Student app"), findsOneWidget);
    expect(find.text('Weekly 14: a test for Ravi S.'), findsOneWidget);
    expect(find.text('Hello,\n\nSri Abacus has sent Ravi S. a test: Weekly 14 (10 minutes).'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('message-detail-delivery'))).data, startsWith('Student app'));
  });

  testWidgets("a login says its text isn't kept, and names the address", (tester) async {
    await openMessages(tester);
    await tester.tap(find.byKey(const Key('family-message-2')));
    await tester.pumpAndSettle();

    expect(find.text('asha.p@gmail.com'), findsWidgets);
    expect(find.text("A login's text isn't kept, because it holds the password."), findsOneWidget);
  });
}
