// AOS26: widget tests for A-15 Plan and payments (ticket #22), opened from
// Profile, against the fake API (seam 2).

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/fakes/services/fake_api_client.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openPlan(WidgetTester tester, {String email = 'sri@abacus.test', String password = 'right password'}) async {
    await tester.binding.setSurfaceSize(const Size(500, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logIn(tester, email, password);
    await openProfile(tester);
    await tester.tap(find.byKey(const Key('profile-plan')));
    await tester.pumpAndSettle();
  }

  String textOf(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(Key(key))).data!;

  testWidgets('shows the package, end date, students used and limit, and credits', (tester) async {
    services.api.academies.first.creditsHeld = 5;
    await openPlan(tester);

    expect(find.text('Plan and payments'), findsOneWidget);
    expect(textOf(tester, 'plan-package'), 'Standard');
    expect(textOf(tester, 'plan-ends'), startsWith('Ends 31 Jan 2027 · '));
    expect(textOf(tester, 'plan-ends'), endsWith(' left'), reason: 'days left show beside the date (#134)');
    expect(find.byKey(const Key('plan-students-bar')), findsOneWidget, reason: 'usage bars (#134)');
    expect(find.byKey(const Key('plan-credits-bar')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('plan-status')), matching: find.text('Active')), findsOneWidget);
    expect(textOf(tester, 'plan-students'), '12 of 50');
    expect(textOf(tester, 'plan-credits'), '165 of 200');
    expect(find.byKey(const Key('plan-credits-used')), findsNothing, reason: 'the design has no used/held line');
    expect(find.byKey(const Key('plan-warning')), findsNothing);
  });

  testWidgets('lists the credit history and each payment with purpose, amount and status', (tester) async {
    services.api.planPayments.insert(
      0,
      FakePlanPayment(
        id: 42,
        academyId: 1,
        description: 'Add-on · +500 credits',
        amountPaise: 59000,
        status: 'pending',
        createdAt: DateTime.utc(2026, 12, 12, 5),
      ),
    );
    await openPlan(tester);

    expect(find.text('Assessment: Weekly 12'), findsOneWidget);
    expect(find.text('-35'), findsOneWidget);
    expect(find.text('Plan started'), findsOneWidget);
    expect(find.text('+200'), findsOneWidget);

    expect(find.text('Renew · Standard'), findsOneWidget);
    expect(find.text('1 Dec 2026 · ₹1,180'), findsOneWidget);
    expect(find.text('Paid'), findsWidgets, reason: 'the status is a badge (#134)');
    expect(find.text('Add-on · +500 credits'), findsOneWidget);
    expect(find.text('12 Dec 2026 · ₹590'), findsOneWidget);
    expect(find.text('Waiting for payment'), findsOneWidget);
  });

  testWidgets('another academy sees only its own plan and payments', (tester) async {
    services.api.academies[1]
      ..packageName = 'Starter'
      ..studentsUsed = 3
      ..studentLimit = 10;
    await openPlan(tester, email: 'star@abacus.test', password: 'star password');

    expect(textOf(tester, 'plan-package'), 'Starter');
    expect(textOf(tester, 'plan-students'), '3 of 10');
    expect(find.text('New · Starter'), findsOneWidget);
    expect(find.text('Renew · Standard'), findsNothing, reason: "Sri Abacus's payment");
    expect(find.text('Assessment: Weekly 12'), findsNothing);
  });

  testWidgets('an ended plan says when it ended and how to go on', (tester) async {
    services.api.academies.first.standing = 'expired';
    await openPlan(tester);

    expect(textOf(tester, 'plan-ends'), 'Ended on 31 Jan 2027');
    expect(find.descendant(of: find.byKey(const Key('plan-warning')), matching: find.textContaining('Your plan ended')), findsOneWidget);
  });

  testWidgets('with no payments yet the list says so', (tester) async {
    services.api.planPayments.clear();
    services.api.creditChanges.clear();
    await openPlan(tester);
    expect(find.byKey(const Key('plan-payments-empty')), findsOneWidget);
    expect(find.byKey(const Key('plan-credits-empty')), findsOneWidget);
  });

  Future<void> openPayment(WidgetTester tester, int id) async {
    await tester.tap(find.byKey(Key('plan-payment-$id')));
    await tester.pumpAndSettle();
  }

  testWidgets('a paid payment has Download receipt, saved without leaving the app, then opened (AD-32)', (tester) async {
    await openPlan(tester);
    await openPayment(tester, 41);
    await tester.tap(find.byKey(const Key('receipt-download')));
    await tester.pumpAndSettle();

    expect(utf8.decode(services.savedFiles.saved['MT-R-000041.pdf']!), '%PDF-1.3 MT-R-000041');
    expect(services.links.opened, isEmpty, reason: 'no browser');
    expect(textOf(tester, 'receipt-saved'), 'Receipt saved in Downloads.');
    expect(find.byKey(const Key('receipt-download')), findsNothing, reason: 'it is saved already');

    await tester.tap(find.byKey(const Key('receipt-open')));
    await tester.pumpAndSettle();
    expect(services.savedFiles.opened, [Uri.parse('content://saved/MT-R-000041.pdf')]);
    expect(find.byKey(const Key('receipt-error')), findsNothing);
  });

  testWidgets('on an older phone the academy chooses the place, and may go back', (tester) async {
    services.savedFiles
      ..inDownloads = false
      ..goesBack = true;
    await openPlan(tester);
    await openPayment(tester, 41);
    await tester.tap(find.byKey(const Key('receipt-download')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('receipt-saved')), findsNothing);
    expect(find.byKey(const Key('receipt-error')), findsNothing, reason: 'going back is not an error');

    services.savedFiles.goesBack = false;
    await tester.tap(find.byKey(const Key('receipt-download')));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'receipt-saved'), 'Receipt saved.');
  });

  testWidgets('a phone with no PDF app says so, and keeps the receipt', (tester) async {
    services.savedFiles.opens = false;
    await openPlan(tester);
    await openPayment(tester, 41);
    await tester.tap(find.byKey(const Key('receipt-download')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('receipt-open')));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'receipt-error'), 'No app on this phone could open the PDF. The receipt is still saved.');
    expect(find.byKey(const Key('receipt-saved')), findsOneWidget);
  });

  testWidgets('a waiting or failed payment has no receipt', (tester) async {
    for (final (id, status) in [(42, 'pending'), (44, 'failed')]) {
      services.api.planPayments.add(
        FakePlanPayment(id: id, academyId: 1, description: 'Add-on $id', amountPaise: 59000, status: status),
      );
    }
    await openPlan(tester);
    for (final id in [42, 44]) {
      await openPayment(tester, id);
      expect(find.byKey(const Key('payment-Status')), findsOneWidget);
      expect(find.byKey(const Key('receipt-download')), findsNothing);
      Navigator.of(tester.element(find.byKey(const Key('list-sheet')))).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a receipt that fails says why in the sheet, and not again on the next payment', (tester) async {
    services.api.planPayments.add(
      FakePlanPayment(id: 45, academyId: 1, description: 'Add-on · +20 students', amountPaise: 47200),
    );
    services.api.refuse('GET /payments/41/receipt', code: 'NO_RECEIPT', message: "This payment isn't paid, so it has no receipt.");
    await openPlan(tester);
    await openPayment(tester, 41);
    await tester.tap(find.byKey(const Key('receipt-download')));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'receipt-error'), "This payment isn't paid, so it has no receipt.");
    expect(services.savedFiles.saved, isEmpty);
    Navigator.of(tester.element(find.byKey(const Key('list-sheet')))).pop();
    await tester.pumpAndSettle();

    await openPayment(tester, 45);
    expect(find.byKey(const Key('receipt-error')), findsNothing);
    services.savedFiles.failure = PlatformException(code: 'NOT_SAVED');
    await tester.tap(find.byKey(const Key('receipt-download')));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'receipt-error'), "The receipt couldn't be saved. Check that this phone has free space and try again.");

    services.savedFiles.failure = null;
    await tester.tap(find.byKey(const Key('receipt-download')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('receipt-error')), findsNothing);
    expect(services.savedFiles.saved.keys, ['MT-R-000045.pdf']);
  });

  testWidgets('payments show without a search box, as in the design', (tester) async {
    await openPlan(tester);
    expect(find.text('Renew · Standard'), findsOneWidget);
    expect(find.byKey(const Key('plan-payments-search')), findsNothing);
  });
}
