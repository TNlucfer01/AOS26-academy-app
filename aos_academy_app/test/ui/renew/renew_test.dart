// AOS26: widget tests for Renew the plan (ticket #23), from Plan and
// payments through the payment link and the Waiting / Paid screen, against
// the fake API (seam 2).

import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/ui/core/themes/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openRenew(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await openProfile(tester);
    await tester.tap(find.byKey(const Key('profile-plan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plan-renew')));
    await tester.pumpAndSettle();
  }

  // The Waiting for payment screen spins until the payment settles, so it
  // never "settles" for pumpAndSettle; pump a few frames instead.
  Future<void> pumpWaiting(WidgetTester tester) async {
    for (var i = 0; i < 5; i += 1) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('the Quote for 1, 3, 6 and 12 months: price x months + 18% GST', (tester) async {
    await openRenew(tester);

    expect(find.text('Standard package. Prices include 18% GST.'), findsOneWidget);
    expect(find.text('1 month'), findsOneWidget);
    expect(find.text('₹1,180'), findsWidgets);
    expect(find.textContaining('₹3,540'), findsWidgets);
    expect(find.textContaining('₹7,080'), findsWidgets);
    expect(find.textContaining('₹14,160'), findsWidgets);
    expect(find.text('Pay ₹1,180'), findsOneWidget, reason: '1 month is picked first');
  });

  testWidgets('starts on the length taken last time (AD-40)', (tester) async {
    services.api.lastRenewMonths = 6;
    await openRenew(tester);
    expect(find.text('Pay ₹7,080'), findsOneWidget);
  });

  testWidgets('an early renewal warns that credits left will end; days left carry over', (tester) async {
    services.api.sendRenewDates = false; // an older server: no dates, so the days line shows
    await openRenew(tester);
    expect(find.text('Your 165 credits left will end when the new plan starts.'), findsOneWidget);
    expect(find.text('Your 30 days left carry over to the new plan.'), findsOneWidget);
    expect(find.byKey(const Key('renew-dates')), findsNothing);
  });

  testWidgets('the picked choice says when the plan runs, with the days left added', (tester) async {
    await openRenew(tester);
    expect(find.text('Your plan runs from 1 Jan 2027 to 3 Mar 2027.'), findsOneWidget, reason: '1 month + 30 days');
    for (final circle in tester.widgetList<Icon>(find.byIcon(Icons.radio_button_unchecked))) {
      expect(circle.color, AppColors.borderInput, reason: 'the unpicked circles are easy to see');
    }
    expect(find.text('Your 30 days left carry over to the new plan.'), findsNothing);

    await tester.tap(find.byKey(const Key('renew-months-3')));
    await tester.pumpAndSettle();
    expect(find.text('Your plan runs from 1 Jan 2027 to 1 May 2027.'), findsOneWidget, reason: '3 months + 30 days');
  });

  // The answer can come long after Back, or while the page is still sliding away.
  for (final wait in const [Duration(seconds: 1), Duration(milliseconds: 50)]) {
    testWidgets('Back while Pay runs: the answer leaves the page underneath alone ($wait)', (tester) async {
      await openRenew(tester);
      final gate = services.api.hold('POST /plan/renew');
      await tester.tap(find.byKey(const Key('renew-pay')));
      await tester.pump();
      await tester.pageBack();
      await tester.pump();
      await tester.pump(wait);
      gate.complete();
      await pumpWaiting(tester);
      expect(find.byKey(const Key('plan-renew')), findsOneWidget);
      expect(find.byKey(const Key('payment-state')), findsNothing, reason: 'the payment page');
    });
  }

  testWidgets('Pay opens the link, then Waiting for payment, then Paid; the plan shows the new end', (tester) async {
    await openRenew(tester);
    await tester.tap(find.byKey(const Key('renew-months-3')));
    await tester.pumpAndSettle();
    expect(find.text('Pay ₹3,540'), findsOneWidget);
    final button = find.descendant(of: find.byKey(const Key('renew-pay')), matching: find.byType(Material)).first;
    expect(tester.widget<Material>(button).color, AppColors.bgAccent, reason: 'it takes money');
    expect(tester.getBottomLeft(button).dy, greaterThan(1750), reason: 'fixed at the bottom');

    await tester.tap(find.byKey(const Key('renew-pay')));
    await pumpWaiting(tester);
    expect(services.api.renewCalls.single, (months: 3, expectedAmountPaise: 354000));
    expect(services.links.openedOverApp.single.toString(), 'https://rzp.io/i/fake600');
    expect(find.text('Waiting for payment'), findsOneWidget);

    // Razorpay's webhook settles it; the screen sees it on its next check.
    services.api.settleRenewal(600);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Paid'), findsOneWidget);

    await tester.tap(find.byKey(const Key('payment-done')));
    await tester.pumpAndSettle();
    expect(find.text('Plan and payments'), findsOneWidget, reason: 'back on Plan and payments');
    expect(find.textContaining('Ends 1 May 2027'), findsOneWidget, reason: 'the 30 days left carried over');
    expect(find.text('600 of 600'), findsOneWidget, reason: "the new plan's credits");
    expect(find.textContaining('10 Jan 2027 · ₹'), findsWidgets, reason: 'the renewal in the payments list');
  });

  testWidgets('a changed price is refused, and the new total shows', (tester) async {
    await openRenew(tester);
    services.api.academies.first.pricePerMonthPaise = 120000;
    services.api.refuse(
      'POST /plan/renew',
      code: ApiErrorCodes.priceChanged,
      message: 'The price changed, check it again.',
      field: 'expectedAmountPaise',
    );
    await tester.tap(find.byKey(const Key('renew-pay')));
    await tester.pumpAndSettle();

    expect(find.text('The price changed, check it again.'), findsOneWidget);
    expect(services.links.openedOverApp, isEmpty);
    expect(find.text('Pay ₹1,416'), findsOneWidget, reason: 'the Quote was read again');
  });

  testWidgets('renew works with an ended plan, with no credits warning', (tester) async {
    services.api.academies.first.standing = 'expired';
    await openRenew(tester);
    expect(find.byKey(const Key('renew-credits-warning')), findsNothing);
    expect(find.byKey(const Key('renew-days')), findsNothing);

    await tester.tap(find.byKey(const Key('renew-pay')));
    await pumpWaiting(tester);
    expect(find.text('Waiting for payment'), findsOneWidget);
    expect(services.links.openedOverApp, hasLength(1));
  });

  testWidgets("when online payment isn't set up, the server's words show", (tester) async {
    services.api.refuseNoRazorpay('POST /plan/renew');
    await openRenew(tester);
    await tester.tap(find.byKey(const Key('renew-pay')));
    await tester.pumpAndSettle();
    expect(find.text('Online payment is not set up.'), findsOneWidget);
    expect(services.links.openedOverApp, isEmpty);
  });
}
