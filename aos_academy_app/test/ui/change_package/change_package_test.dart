// AOS26: widget tests for Change package and Buy add-ons (ticket #24), from
// Plan and payments through the Quote, the payment link and the Waiting /
// Paid screen, against the fake API (seam 2).

import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/ui/core/themes/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openPlan(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await openProfile(tester);
    await tester.tap(find.byKey(const Key('profile-plan')));
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, String key) async {
    await openPlan(tester);
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  // The Waiting for payment screen spins until the payment settles, so it
  // never "settles" for pumpAndSettle; pump a few frames instead.
  Future<void> pumpWaiting(WidgetTester tester) async {
    for (var i = 0; i < 5; i += 1) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  String textOf(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(Key(key))).data!;

  group('Change package', () {
    testWidgets('each package shows its Quote for the days left; the end date stays', (tester) async {
      await open(tester, 'plan-change-package');

      expect(find.byKey(const Key('change-package-current')), findsNothing, reason: 'the card says Current');
      expect(find.text('The new limits start at once and your plan still ends on 31 Jan 2027.'), findsOneWidget);
      expect(
        find.text('₹1,180 (₹1,000 + ₹180 GST) · +300 credits'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('change-package-1')), findsNothing, reason: 'the current package is not offered');
    });

    testWidgets('a limit below the students now warns, and that package cannot be picked', (tester) async {
      await open(tester, 'plan-change-package');

      expect(
        find.descendant(
          of: find.byKey(const Key('change-package-warning-2')),
          matching: find.textContaining('You have 12 students and Starter allows 10.'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('change-package-2')));
      await tester.pumpAndSettle();
      expect(find.text('Change package'), findsWidgets, reason: 'nothing was picked');
      expect(find.textContaining('Change to Starter'), findsNothing);
    });

    testWidgets('changing up opens the link; once paid the new limits show, same end date', (tester) async {
      await open(tester, 'plan-change-package');
      await tester.tap(find.byKey(const Key('change-package-3')));
      await tester.pumpAndSettle();
      expect(find.text('Pay ₹1,180'), findsOneWidget);

      await tester.tap(find.byKey(const Key('change-package-confirm')));
      await pumpWaiting(tester);
      expect(services.api.changeCalls.single, (packageId: 3, expectedAmountPaise: 118000));
      expect(services.links.openedOverApp.single.toString(), 'https://rzp.io/i/fake600');
      expect(find.text('Waiting for payment'), findsOneWidget);

      services.api.settlePackageChange(600);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('payment-done')));
      await tester.pumpAndSettle();

      expect(textOf(tester, 'plan-package'), 'Pro');
      expect(textOf(tester, 'plan-students'), '12 of 200');
      expect(textOf(tester, 'plan-credits'), '465 of 500');
      expect(textOf(tester, 'plan-ends'), startsWith('Ends 31 Jan 2027'), reason: 'the end date stays');
    });

    testWidgets('changing down with nothing to pay happens at once', (tester) async {
      services.api.academies.first.studentsUsed = 8;
      await open(tester, 'plan-change-package');
      await tester.tap(find.byKey(const Key('change-package-2')));
      await tester.pumpAndSettle();
      expect(find.text('Change to Starter'), findsOneWidget);

      await tester.tap(find.byKey(const Key('change-package-confirm')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lose-credits-confirm')));
      await tester.pumpAndSettle();

      expect(find.text('Package changed to Starter.'), findsOneWidget);
      expect(services.links.openedOverApp, isEmpty);
      expect(textOf(tester, 'plan-package'), 'Starter');
      expect(textOf(tester, 'plan-students'), '8 of 10');
    });

    testWidgets('Back while a change with nothing to pay runs: only its own page closes', (tester) async {
      services.api.academies.first.studentsUsed = 8;
      await open(tester, 'plan-change-package');
      await tester.tap(find.byKey(const Key('change-package-2')));
      await tester.pumpAndSettle();
      final gate = services.api.hold('POST /plan/change-package');
      await tester.tap(find.byKey(const Key('change-package-confirm')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lose-credits-confirm')));
      await tester.pump(const Duration(seconds: 1));
      await tester.pageBack();
      await tester.pump(const Duration(seconds: 1));
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('plan-change-package')), findsOneWidget);
    });

    testWidgets("with an ended plan the server's reason shows with Renew", (tester) async {
      services.api.academies.first.standing = 'expired';
      services.api.refusePlanEnded('POST /plan/change-package', 'change package now');
      await open(tester, 'plan-change-package');
      await tester.tap(find.byKey(const Key('change-package-3')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('change-package-confirm')));
      await tester.pumpAndSettle();

      expect(find.textContaining("you can't change package now"), findsOneWidget);
      expect(find.byKey(const Key('offer-renew')), findsOneWidget);
    });
  });

  /// The colour the button [key] is painted in.
  Color? colourOf(WidgetTester tester, String key) => tester
      .widget<Material>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(Material)).first)
      .color;

  /// On a short phone: the button shows without scrolling.
  Future<void> expectFixedAtBottom(WidgetTester tester, String key) async {
    await tester.binding.setSurfaceSize(const Size(400, 400));
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.byKey(Key(key))).dy, inInclusiveRange(350, 400));
  }

  group('The button (AD-42)', () {
    testWidgets('Change package: grey with a line until one is picked, amber to pay, blue when free', (tester) async {
      services.api.academies.first.studentsUsed = 8;
      await open(tester, 'plan-change-package');
      final grey = colourOf(tester, 'change-package-confirm');
      expect(grey, isNot(anyOf(AppColors.bgAccent, AppColors.bgBrand)));
      expect(find.text('Choose a package'), findsOneWidget);

      await tester.tap(find.byKey(const Key('change-package-3')));
      await tester.pumpAndSettle();
      expect(find.text('Choose a package'), findsNothing);
      expect(find.text('Pay ₹1,180'), findsOneWidget);
      expect(colourOf(tester, 'change-package-confirm'), AppColors.bgAccent);

      await tester.tap(find.byKey(const Key('change-package-2')));
      await tester.pumpAndSettle();
      expect(find.text('Change to Starter'), findsOneWidget);
      expect(colourOf(tester, 'change-package-confirm'), AppColors.bgBrand);
      await expectFixedAtBottom(tester, 'change-package-confirm');
    });

    testWidgets('Buy extras: grey with a line until one is picked, then amber', (tester) async {
      await open(tester, 'plan-addons');
      expect(colourOf(tester, 'addons-pay'), isNot(AppColors.bgAccent));
      expect(find.text('Choose what to buy'), findsOneWidget);

      await tester.tap(find.byKey(const Key('addon-1')));
      await tester.pumpAndSettle();
      expect(find.text('Choose what to buy'), findsNothing);
      final semantics = tester.ensureSemantics();
      Matcher picked(bool yes) => isSemantics(isSelected: yes, isButton: true);
      expect(tester.getSemantics(find.byKey(const Key('addon-1'))), picked(true));
      expect(tester.getSemantics(find.byKey(const Key('addon-2'))), picked(false));
      semantics.dispose();
      expect(colourOf(tester, 'addons-pay'), AppColors.bgAccent);
      await expectFixedAtBottom(tester, 'addons-pay');
    });

    testWidgets('a refusal shows above the button, also with 2x text on a 320 px phone', (tester) async {
      services.api.refusePlanEnded('POST /plan/change-package', 'change package now');
      await open(tester, 'plan-change-package');
      await tester.tap(find.byKey(const Key('change-package-3')));
      await tester.pumpAndSettle();
      await tester.binding.setSurfaceSize(const Size(320, 640));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('change-package-confirm')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const Key('offer-renew')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('offer-renew')).hitTestable(), findsOneWidget);
      expect(find.byKey(const Key('change-package-confirm')).hitTestable(), findsOneWidget);
    });
  });

  testWidgets('every package card has a radio circle, except the current one', (tester) async {
    await open(tester, 'plan-change-package');
    Finder circle(String card, IconData icon) =>
        find.descendant(of: find.byKey(Key(card)), matching: find.byIcon(icon));
    expect(circle('change-package-2', Icons.radio_button_unchecked), findsOneWidget);
    expect(circle('change-package-3', Icons.radio_button_unchecked), findsOneWidget);
    expect(circle('change-package-current-card', Icons.radio_button_unchecked), findsNothing);

    await tester.tap(find.byKey(const Key('change-package-3')));
    await tester.pumpAndSettle();
    expect(circle('change-package-3', Icons.radio_button_checked), findsOneWidget);
  });

  group('A change that takes credits away', () {
    Future<void> pressChange(WidgetTester tester, String id) async {
      await tester.tap(find.byKey(Key('change-package-$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('change-package-confirm')));
      await pumpWaiting(tester);
    }

    testWidgets('asks first, with the credits before and after; Cancel changes nothing', (tester) async {
      services.api.academies.first
        ..studentsUsed = 8
        ..creditsLeft = 22;
      services.api.packages.first.creditsChange = -22;
      await open(tester, 'plan-change-package');
      expect(find.text('Nothing to pay · -22 credits'), findsOneWidget);
      await pressChange(tester, '2');
      expect(find.text('Change to Starter?'), findsOneWidget);
      expect(find.text('Your credits go from 22 to 0.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('lose-credits-cancel')));
      await tester.pumpAndSettle();
      expect(services.api.changeCalls, isEmpty);
      expect(find.text('Change to Starter'), findsOneWidget, reason: 'still on the screen, still picked');
    });

    testWidgets('an older server sends no credits left: no numbers for the loss', (tester) async {
      services.api.sendCreditsLeft = false;
      services.api.academies.first
        ..studentsUsed = 8
        ..creditsLeft = 22;
      await open(tester, 'plan-change-package');
      expect(find.text('Nothing to pay · You may lose credits'), findsOneWidget);
      expect(find.textContaining('-150'), findsNothing);
      await pressChange(tester, '2');
      expect(find.text('You may lose credits.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('lose-credits-confirm')));
      await tester.pumpAndSettle();
      expect(services.api.changeCalls, hasLength(1));
    });

    testWidgets('a change that adds credits does not ask', (tester) async {
      await open(tester, 'plan-change-package');
      await pressChange(tester, '3');
      expect(find.byKey(const Key('lose-credits-dialog')), findsNothing);
      expect(services.api.changeCalls, hasLength(1));
    });
  });

  group('Buy extras', () {
    testWidgets('each add-on shows what it gives and its price before paying', (tester) async {
      await open(tester, 'plan-addons');
      expect(find.text('+500 credits · ₹590'), findsOneWidget);
      expect(find.text('+500 credits · ₹500 + ₹90 GST'), findsOneWidget);
      expect(find.text('+20 students · ₹472'), findsOneWidget);
      expect(find.text('+20 students · ₹400 + ₹72 GST'), findsOneWidget);
    });

    testWidgets('buying opens the link; once paid the extra students show on the plan', (tester) async {
      await open(tester, 'plan-addons');
      await tester.tap(find.byKey(const Key('addon-2')));
      await tester.pumpAndSettle();
      expect(find.text('Pay ₹472'), findsOneWidget);

      await tester.tap(find.byKey(const Key('addons-pay')));
      await pumpWaiting(tester);
      expect(services.api.addonCalls.single, (addonId: 2, expectedAmountPaise: 47200));
      expect(find.text('Waiting for payment'), findsOneWidget);

      services.api.settleAddon(600);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('payment-done')));
      await tester.pumpAndSettle();
      expect(textOf(tester, 'plan-students'), '12 of 70');
      expect(find.text('Add-on · +20 students'), findsOneWidget, reason: 'in the payments list');
    });

    testWidgets('Back while Pay runs: the answer leaves the page underneath alone', (tester) async {
      await open(tester, 'plan-addons');
      await tester.tap(find.byKey(const Key('addon-1')));
      await tester.pumpAndSettle();
      final gate = services.api.hold('POST /plan/addons');
      await tester.tap(find.byKey(const Key('addons-pay')));
      await tester.pump();
      await tester.pageBack();
      await tester.pump(const Duration(seconds: 1));
      gate.complete();
      await pumpWaiting(tester);
      expect(find.byKey(const Key('plan-addons')), findsOneWidget);
      expect(find.byKey(const Key('payment-state')), findsNothing, reason: 'the payment page');
    });

    testWidgets('a changed price is refused and the new price shows', (tester) async {
      await open(tester, 'plan-addons');
      await tester.tap(find.byKey(const Key('addon-1')));
      await tester.pumpAndSettle();
      services.api.addons.first.pricePaise = 60000;
      services.api.refuse(
        'POST /plan/addons',
        code: ApiErrorCodes.priceChanged,
        message: 'The price changed, check it again.',
        field: 'expectedAmountPaise',
      );
      await tester.tap(find.byKey(const Key('addons-pay')));
      await tester.pumpAndSettle();

      expect(find.text('The price changed, check it again.'), findsOneWidget);
      expect(find.text('Pay ₹708'), findsOneWidget);
      expect(services.links.openedOverApp, isEmpty);
    });
  });
}
