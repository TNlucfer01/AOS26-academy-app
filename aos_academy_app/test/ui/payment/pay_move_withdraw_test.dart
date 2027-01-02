// AOS26: widget tests for paying for entries, Waiting for payment / Paid,
// move slot and withdraw (ticket #15), against the fake API client (seam 2).

import 'package:aos_academy_app/domain/models/competition.dart';
import 'package:aos_academy_app/domain/models/payment.dart';
import 'package:aos_academy_app/ui/core/themes/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/models/fake_competitions.dart';
import '../../../testing/models/fake_students.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openCompetition(WidgetTester tester, int id) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Competitions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('competition-$id')));
    await tester.pumpAndSettle();
  }

  Future<void> entryMenu(WidgetTester tester, int regId, String item) async {
    await tester.tap(find.byKey(Key('entry-menu-$regId')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('$item-$regId')));
    await tester.pumpAndSettle();
  }

  // The Waiting for payment screen spins until the payment settles, so it
  // never "settles" for pumpAndSettle; pump a few frames instead.
  Future<void> pumpWaiting(WidgetTester tester) async {
    for (var i = 0; i < 5; i += 1) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('choosing whose exam time changes: square ticks that a screen reader reads out', (tester) async {
    await openCompetition(tester, 1);
    await tester.tap(find.byKey(const Key('competition-bulk-move')));
    await tester.pumpAndSettle();
    final semantics = tester.ensureSemantics();
    final entry = find.byKey(const Key('entry-1'));
    Matcher ticked(bool yes) => isSemantics(hasCheckedState: true, isChecked: yes, label: 'Anu\nLevel 1 · 09:00–10:00');
    expect(tester.getSemantics(entry), ticked(false));
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(entry), ticked(true));
    expect(find.text('1 selected'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('pay for chosen unpaid entries: the link opens, then Waiting for payment, then Paid', (tester) async {
    await openCompetition(tester, 1); // Anitha (entry 2) is unpaid
    await tester.tap(find.byKey(const Key('competition-pay')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pay-entry-1')), findsNothing, reason: "Anu's entry is already paid");
    expect(find.text('Pay ₹150'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pay-confirm')));
    await pumpWaiting(tester);
    expect(services.links.openedOverApp.single.toString(), 'https://rzp.io/i/fake500');
    expect(find.text('Waiting for payment'), findsOneWidget);
    expect(find.byKey(const Key('receipt-download')), findsNothing, reason: 'no receipt before it is paid');

    // Razorpay's webhook settles it; the screen sees it on its next check.
    services.api.settlePayment(500);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('payment-state')), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);

    await tester.tap(find.byKey(const Key('receipt-download')));
    await tester.pumpAndSettle();
    expect(services.savedFiles.saved.keys, ['MT-R-000500.pdf'], reason: 'AD-32');
    expect(find.byKey(const Key('receipt-open')), findsOneWidget);

    await tester.tap(find.byKey(const Key('payment-done')));
    await tester.pumpAndSettle();
    expect(find.text('Not paid'), findsNothing, reason: 'the competition reloaded with both entries paid');
    expect(find.byKey(const Key('competition-pay')), findsNothing);
  });

  testWidgets("paid on Razorpay's checkout: it closes and the app shows Paid at once", (tester) async {
    services.api.inAppCheckout = true;
    services.links.duringCheckout = () => services.api.settlePayment(500);
    await openCompetition(tester, 1);
    await tester.tap(find.byKey(const Key('competition-pay')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pay-confirm')));
    await tester.pumpAndSettle();
    expect(services.links.checkouts, ['order_500']);
    expect(services.links.openedOverApp, isEmpty, reason: 'no browser');
    expect(find.text('Paid'), findsOneWidget);
  });

  testWidgets('a checkout closed without paying can be opened again, and paid then', (tester) async {
    services.api.inAppCheckout = true;
    await openCompetition(tester, 1);
    await tester.tap(find.byKey(const Key('competition-pay')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pay-confirm')));
    await pumpWaiting(tester);
    expect(find.text('Waiting for payment'), findsOneWidget);

    services.links.duringCheckout = () => services.api.settlePayment(500);
    await tester.tap(find.byKey(const Key('payment-reopen')));
    await pumpWaiting(tester);
    expect(services.links.checkouts, ['order_500', 'order_500']);
    expect(find.text('Paid'), findsOneWidget);
  });

  testWidgets('Open payment link again opens the same link; Pay later goes back to the competition', (tester) async {
    await openCompetition(tester, 1);
    await tester.tap(find.byKey(const Key('competition-pay')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pay-confirm')));
    await pumpWaiting(tester);

    // The Razorpay page was closed before paying: the link still waits.
    await tester.tap(find.byKey(const Key('payment-reopen')));
    await pumpWaiting(tester);
    expect(services.links.openedOverApp.map((u) => u.toString()), ['https://rzp.io/i/fake500', 'https://rzp.io/i/fake500']);

    await tester.tap(find.byKey(const Key('payment-later')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('competition-pay')), findsOneWidget, reason: 'back on the competition, still unpaid');
  });

  testWidgets('a cancelled payment goes back to the competition', (tester) async {
    await openCompetition(tester, 1);
    await tester.tap(find.byKey(const Key('competition-pay')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pay-confirm')));
    await pumpWaiting(tester);

    services.api.settlePayment(500, state: PaymentState.failed);
    await tester.tap(find.byKey(const Key('payment-check')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('payment-reopen')), findsNothing, reason: 'a cancelled link cannot be paid');
    expect(find.text('Back to competition'), findsOneWidget);
    await tester.tap(find.byKey(const Key('payment-done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('competition-pay')), findsOneWidget);
  });

  testWidgets('with many unpaid entries the names scroll and Pay stays on the screen', (tester) async {
    for (var i = 0; i < 20; i += 1) {
      services.api.registrations.add(
        FakeRegistration(id: 100 + i, competitionId: 1, academyId: 1, studentId: 100 + i, studentName: 'Student $i'),
      );
    }
    await openCompetition(tester, 1);
    await tester.binding.setSurfaceSize(const Size(500, 640));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('competition-pay')));
    await tester.tap(find.byKey(const Key('competition-pay')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final pay = find.byKey(const Key('pay-confirm'));
    final box = find.descendant(of: pay, matching: find.byType(Material)).first;
    expect(tester.widget<Material>(box).color, AppColors.bgAccent, reason: 'amber: it takes money (AD-42)');
    expect(tester.getRect(pay).bottom, lessThanOrEqualTo(640));
    await tester.scrollUntilVisible(
      find.byKey(const Key('pay-entry-119')),
      200,
      scrollable: find.descendant(of: find.byKey(const Key('pay-sheet')), matching: find.byType(Scrollable)),
    );
    expect(tester.getRect(pay).bottom, lessThanOrEqualTo(640), reason: 'Pay does not scroll away');

    await tester.tap(pay);
    await pumpWaiting(tester);
    expect(services.links.openedOverApp, hasLength(1));
  });

  testWidgets('with the phone sideways the payment page scrolls to its last button', (tester) async {
    await openCompetition(tester, 1);
    await tester.tap(find.byKey(const Key('competition-pay')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pay-confirm')));
    await pumpWaiting(tester);

    await tester.binding.setSurfaceSize(const Size(800, 360));
    await pumpWaiting(tester);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const Key('payment-later')));
    await pumpWaiting(tester);
    await tester.tap(find.byKey(const Key('payment-later')));
    await tester.pumpAndSettle();
    expect(find.text('Payment'), findsNothing, reason: 'back on the competition');
  });

  testWidgets('Check now asks again without waiting', (tester) async {
    await openCompetition(tester, 1);
    await tester.tap(find.byKey(const Key('competition-pay')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pay-confirm')));
    await pumpWaiting(tester);
    services.api.settlePayment(500);
    await tester.tap(find.byKey(const Key('payment-check')));
    await tester.pumpAndSettle();
    expect(find.text('Paid'), findsOneWidget);
  });

  testWidgets('a payment cancelled on the way says nothing was taken', (tester) async {
    await openCompetition(tester, 1);
    await tester.tap(find.byKey(const Key('competition-pay')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pay-confirm')));
    await pumpWaiting(tester);
    services.api.settlePayment(500, state: PaymentState.failed);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('This payment was cancelled. Nothing was taken for it.'), findsOneWidget);
  });

  testWidgets("when online payment isn't set up, the server's words show", (tester) async {
    services.api.refuseNoRazorpay('POST /competitions/1/pay');
    await openCompetition(tester, 1);
    await tester.tap(find.byKey(const Key('competition-pay')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pay-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Online payment is not set up.'), findsOneWidget);
    expect(services.links.openedOverApp, isEmpty);
  });

  testWidgets('move slot changes the entry', (tester) async {
    await openCompetition(tester, 1);
    await entryMenu(tester, 2, 'entry-move');
    await tester.tap(find.byKey(const Key('move-to-14')));
    await tester.pumpAndSettle();
    expect(find.text('Exam time changed for Anitha.'), findsOneWidget);
    expect(find.text('Level 2 · 14:00–15:00'), findsOneWidget);
  });

  testWidgets('withdraw an unpaid entry; a paid one has no Withdraw', (tester) async {
    await openCompetition(tester, 1);
    await tester.tap(find.byKey(const Key('entry-menu-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('entry-withdraw-1')), findsNothing, reason: "paid entries can't be withdrawn");
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await entryMenu(tester, 2, 'entry-withdraw');
    await tester.tap(find.byKey(const Key('withdraw-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Anitha is removed from the competition.'), findsOneWidget);
    expect(find.byKey(const Key('entry-2')), findsNothing);
  });

  testWidgets('after registration closes, move and withdraw stay and the server says why not (AD-18)', (tester) async {
    services.api.competitions.first.status = CompetitionStatus.marked;
    const move = "Registration has closed, so the exam time can't be changed now.";
    const withdraw = "Registration has closed, so students can't be removed now.";
    services.api
      ..refuse('PUT /competitions/1/registrations/2', code: 'CLOSED', message: move)
      ..refuse('DELETE /competitions/1/registrations/2', code: 'CLOSED', message: withdraw);
    await openCompetition(tester, 1);
    expect(find.byKey(const Key('competition-pay')), findsNothing);
    await entryMenu(tester, 2, 'entry-move');
    await tester.tap(find.byKey(const Key('move-to-14')));
    await tester.pumpAndSettle();
    expect(find.text(move), findsOneWidget);
    await entryMenu(tester, 2, 'entry-withdraw');
    await tester.tap(find.byKey(const Key('withdraw-confirm')));
    await tester.pumpAndSettle();
    expect(find.text(withdraw), findsOneWidget);
  });

  testWidgets('once the results are out, move and withdraw are gone', (tester) async {
    services.api.competitions.first.status = CompetitionStatus.resultsReleased;
    await openCompetition(tester, 1);
    expect(find.byKey(const Key('entry-menu-2')), findsNothing);
  });

  testWidgets('a full competition does not offer Register', (tester) async {
    final cup = services.api.competitions.first;
    cup.seats = services.api.registrations.where((r) => r.competitionId == cup.id).length;
    await openCompetition(tester, 1);
    expect(find.textContaining('0 seats left'), findsOneWidget);
    expect(find.byKey(const Key('competition-register')), findsNothing);
  });

  testWidgets('single-slot competition hides Move slot but keeps Withdraw for unpaid entries', (tester) async {
    final first = services.api.competitions.first;
    services.api.competitions[0] = FakeCompetition(
      id: first.id,
      name: first.name,
      feePerStudentPaise: first.feePerStudentPaise,
      seats: first.seats,
      fromHour: 9,
      toHour: 10,
      examOpensAt: first.examOpensAt,
    );
    await openCompetition(tester, 1);
    await tester.tap(find.byKey(const Key('entry-menu-2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('entry-move-2')), findsNothing);
    expect(find.byKey(const Key('entry-withdraw-2')), findsOneWidget);
  });

  testWidgets('Register and pay goes straight to the payment for the new entries', (tester) async {
    services.api.students.add(FakeStudent(1, fakeStudent(14, 'Bala', 2)));
    await openCompetition(tester, 1);
    await tester.tap(find.byKey(const Key('competition-register')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('register-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('register-student-14')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('register-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('register-pay')));
    await tester.pumpAndSettle();
    expect(find.text('1 student · ₹150 in total.\nThe payment link opens next.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('register-pay-confirm')));
    await pumpWaiting(tester);

    expect(find.text('Waiting for payment'), findsOneWidget);
    final payment = services.api.payments.values.single;
    expect(payment.amountPaise, 15000);
    expect(payment.registrationIds.length, 1, reason: 'only the new entry, not Anitha');

    services.api.settlePayment(500);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('payment-done')));
    await tester.pumpAndSettle();
    expect(find.text('Bala'), findsOneWidget, reason: 'back on the competition');
  });
}
