// AOS26: every delivery says channel · destination · result (#116), the same
// on Messages sent, the student page and the one-time login view.

import 'package:aos_academy_app/domain/models/delivery.dart';
import 'package:aos_academy_app/domain/models/promote.dart';
import 'package:aos_academy_app/domain/models/student.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/fakes/services/fake_api_client.dart';

void main() {
  group('deliveryLine', () {
    test('a reason that already says Not sent is not said twice', () {
      expect(
        deliveryLine(channel: 'whatsapp', to: '9876543210', status: 'failed', error: "Not sent: WhatsApp isn't set up yet."),
        "WhatsApp · 98765 43210 · Not sent: WhatsApp isn't set up yet.",
      );
    });

    test('a sent email names its address', () {
      expect(deliveryLine(channel: 'email', to: 'parent@x.com', status: 'sent'), 'Email · parent@x.com · Sent');
    });

    test('an email with no address says so', () {
      expect(deliveryLine(channel: 'email', to: null, status: 'failed'), 'Email · Not sent: no address on file');
    });

    test('a failed WhatsApp names the number and the reason', () {
      expect(
        deliveryLine(channel: 'whatsapp', to: '98765 43210', status: 'failed', error: 'number not on WhatsApp'),
        'WhatsApp · 98765 43210 · Not sent: number not on WhatsApp',
      );
    });

    test('in-app says when it was seen, or that it is not seen yet', () {
      expect(deliveryLine(channel: 'in_app', seenAt: DateTime.utc(2026, 12, 19, 5)), 'Student app · Seen 19 Dec');
      expect(deliveryLine(channel: 'in_app'), 'Student app · Not seen yet');
    });

    test('never null and never an empty destination', () {
      for (final line in [
        deliveryLine(channel: 'email', to: '', status: 'sent'),
        deliveryLine(channel: 'whatsapp', to: '  ', status: 'failed'),
        deliveryLine(channel: 'email', to: null, status: null),
      ]) {
        expect(line, isNot(contains('null')));
        expect(line, isNot(contains('·  ·')));
        expect(line, isNot(contains(' ·  ')));
      }
    });

    test('a message knows its kind from the code, however it is worded', () {
      FamilyMessageKind kind(String? trigger) => FamilyMessage.fromJson({
            'id': 1,
            'studentName': 'Asha',
            'trigger': trigger,
            'triggerWords': 'Any words',
            'channel': 'email',
            'status': 'sent',
            'createdAt': '2026-12-10T05:00:00Z',
          }).kind;
      expect(kind('login_details'), FamilyMessageKind.login);
      expect(kind('promotion'), FamilyMessageKind.levelChange);
      expect(kind('days_7'), FamilyMessageKind.plan);
      expect(kind('assessment_sent'), FamilyMessageKind.other);
      expect(kind(null), FamilyMessageKind.other);
    });

    test('the one-time login view uses the same words', () {
      final login = StudentLogin.fromJson({
        'username': 'stu01',
        'password': 'secret',
        'sent': [
          {'channel': 'email', 'to': 'asha.p@gmail.com', 'status': 'sent'},
          {'channel': 'whatsapp', 'to': '98765 43210', 'status': 'failed', 'error': 'number not on WhatsApp'},
        ],
      });
      expect(login.sentTo.map((d) => d.words), [
        'Email · asha.p@gmail.com · Sent',
        'WhatsApp · 98765 43210 · Not sent: number not on WhatsApp',
      ]);
    });
  });

  testWidgets('Messages sent shows a sent email, a failed WhatsApp and a seen in-app message', (tester) async {
    final services = FakeServices();
    services.api.familyMessages.addAll([
      FakeFamilyMessage(
        id: 1,
        academyId: 1,
        studentName: 'Asha K.',
        triggerWords: 'Student login',
        trigger: 'login_details',
        channel: 'email',
        recipient: 'asha.p@gmail.com',
      ),
      FakeFamilyMessage(
        id: 2,
        academyId: 1,
        studentName: 'Asha K.',
        triggerWords: 'Student login',
        trigger: 'login_details',
        channel: 'whatsapp',
        recipient: '98765 43210',
        status: 'failed',
        error: 'number not on WhatsApp',
      ),
      FakeFamilyMessage(
        id: 3,
        academyId: 1,
        studentName: 'Ravi S.',
        triggerWords: 'Assessment sent',
        about: 'Weekly 14',
        seenAt: DateTime.utc(2026, 12, 19, 5),
      ),
    ]);
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Messages')); // the fifth tab (#142)
    await tester.pumpAndSettle();

    String delivery(int id) => tester.widget<Text>(find.byKey(Key('family-message-delivery-$id'))).data!;
    expect(delivery(1), 'Email · asha.p@gmail.com · Sent');
    expect(delivery(2), 'WhatsApp · 98765 43210 · Not sent: number not on WhatsApp');
    expect(delivery(3), 'Student app · Seen 19 Dec');
    expect(find.textContaining('null'), findsNothing);
  });

  testWidgets('a group says which channels it used and how many really went', (tester) async {
    final services = FakeServices();
    FakeFamilyMessage message(int id, String channel, String status) => FakeFamilyMessage(
          id: id,
          academyId: 1,
          sendId: 1,
          studentName: 'Student $id',
          triggerWords: 'Assessment sent',
          about: 'Weekly 14',
          channel: channel,
          status: status,
        );
    services.api.familyMessages.addAll([
      message(1, 'email', 'sent'),
      message(2, 'in_app', 'sending'),
      message(3, 'in_app', 'failed'),
    ]);
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Messages'));
    await tester.pumpAndSettle();
    expect(find.text('3 families · Email, Student app 1 delivered'), findsOneWidget);
  });
}
