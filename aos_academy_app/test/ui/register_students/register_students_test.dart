// AOS26: widget tests for Register students in a competition (ticket #14),
// against the fake API client (seam 2).

import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/ui/core/themes/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/models/fake_students.dart';

void main() {
  late FakeServices services;

  setUp(() {
    services = FakeServices();
    // Anu and Anitha are already in the Spring Cup; Bala and Chitra aren't.
    services.api.students.addAll([
      FakeStudent(1, fakeStudent(14, 'Bala', 2)),
      FakeStudent(1, fakeStudent(15, 'Chitra', 3)),
    ]);
  });

  Future<void> openRegister(WidgetTester tester, int competitionId) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Competitions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('competition-$competitionId')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-register')));
    await tester.pumpAndSettle();
  }

  Future<void> nextStep(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('register-next')));
    await tester.pumpAndSettle();
  }

  Future<void> tick(WidgetTester tester, int studentId) async {
    await tester.tap(find.byKey(Key('register-student-$studentId')));
    await tester.pumpAndSettle();
  }

  testWidgets('already registered students show Registered badge and can not be ticked', (tester) async {
    await openRegister(tester, 1);
    await nextStep(tester);
    final anuRow = find.byKey(const Key('register-student-11'));
    expect(find.descendant(of: anuRow, matching: find.text('Registered')), findsOneWidget);
    expect(find.byKey(const Key('register-student-12')), findsNothing, reason: 'Kavin is waiting approval');

    await tick(tester, 11);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('one slot for all with a change per student; Pay later leaves them unpaid', (tester) async {
    await openRegister(tester, 1);
    await tester.tap(find.byKey(const Key('register-slot-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('11:00–12:00').last);
    await tester.pumpAndSettle();
    await nextStep(tester);

    await tick(tester, 14);
    await tick(tester, 15);

    expect(
      find.descendant(of: find.byKey(const Key('register-slot-15')), matching: find.byIcon(Icons.expand_more)),
      findsOneWidget,
      reason: 'an arrow says the time can be changed',
    );
    await tester.tap(find.byKey(const Key('register-slot-15')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15:00').last);
    await tester.pumpAndSettle();

    await nextStep(tester);
    expect(find.text('2 students · ₹150 x 2 = ₹300'), findsOneWidget);

    await tester.tap(find.byKey(const Key('register-save')));
    await tester.pumpAndSettle();

    expect(
      services.api.registerCalls.single.entries,
      [(studentId: 14, slot: 11), (studentId: 15, slot: 15)],
    );
    expect(find.textContaining('2 students registered.'), findsOneWidget);
    // Back on the competition, which reloaded with the new entries.
    expect(find.text('Bala'), findsOneWidget);
    expect(find.text('Level 3 · 15:00–16:00'), findsOneWidget);
    expect(find.text('Not paid'), findsNWidgets(3));
  });

  testWidgets('the level filter keeps one level, and ticks stay when it changes', (tester) async {
    await openRegister(tester, 1);
    await nextStep(tester);
    await tick(tester, 15);
    await tester.tap(find.byKey(const Key('register-back')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('register-level-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('register-level-menu-2')).last);
    await tester.pumpAndSettle();
    await nextStep(tester);
    expect(find.byKey(const Key('register-student-15')), findsNothing);
    expect(find.byKey(const Key('register-student-14')), findsOneWidget);
    expect(find.text('Next: pay ₹150'), findsOneWidget);
  });

  testWidgets('the last button is amber when it takes money, blue when it is free (AD-42)', (tester) async {
    Color? colourOf(String key) => tester
        .widget<Material>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(Material)).first)
        .color;
    await openRegister(tester, 1);
    await nextStep(tester);
    await tick(tester, 14);
    await nextStep(tester);
    expect(colourOf('register-pay'), AppColors.bgAccent);
    await tester.tap(find.byKey(const Key('register-pay')));
    await tester.pumpAndSettle();
    expect(colourOf('register-pay-confirm'), AppColors.bgAccent);

    services = FakeServices();
    await tester.pumpWidget(const SizedBox());
    await openRegister(tester, 2);
    await nextStep(tester);
    await tick(tester, 11);
    await nextStep(tester);
    expect(colourOf('register-save'), AppColors.bgBrand);
  });

  testWidgets('fee 0 registers as paid, with no payment step', (tester) async {
    await openRegister(tester, 2);
    await nextStep(tester);
    await tick(tester, 14);
    await nextStep(tester);
    expect(find.text('1 student · Free'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Register'), findsOneWidget);
    await tester.tap(find.byKey(const Key('register-save')));
    await tester.pumpAndSettle();
    expect(find.text('1 student registered.'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
  });

  testWidgets('when seats run out, the server says how many are left', (tester) async {
    services.api.refuse(
      'POST /competitions/1/registrations',
      code: ApiErrorCodes.seatsFull,
      message: 'Only 1 seat left. Untick some students to register the rest.',
      details: const {'seatsLeft': 1},
    );
    await openRegister(tester, 1);
    await nextStep(tester);
    await tick(tester, 14);
    await tick(tester, 15);
    await nextStep(tester);
    await tester.tap(find.byKey(const Key('register-save')));
    await tester.pumpAndSettle();

    expect(find.text('Only 1 seat left. Untick some students to register the rest.'), findsOneWidget);
    expect(find.byKey(const Key('register-save')), findsOneWidget, reason: 'still on the Register screen');
    services.api.allow('POST /competitions/1/registrations');

    await tester.tap(find.byKey(const Key('register-back')));
    await tester.pumpAndSettle();
    await tick(tester, 15);
    await nextStep(tester);
    await tester.tap(find.byKey(const Key('register-save')));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 student registered.'), findsOneWidget);
  });

  testWidgets('works with an expired plan (D-64)', (tester) async {
    services.api.academies.first.standing = 'expired';
    await openRegister(tester, 1);
    await nextStep(tester);
    await tick(tester, 14);
    await nextStep(tester);
    await tester.tap(find.byKey(const Key('register-save')));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 student registered.'), findsOneWidget);
  });

  testWidgets('after registration closes there is no Register button', (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Competitions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-3')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('competition-register')), findsNothing);
  });

  testWidgets('Select all shown ticks everyone at once, never one already registered', (tester) async {
    await openRegister(tester, 1);
    await nextStep(tester);
    await tester.tap(find.byKey(const Key('register-pick-all')));
    await tester.pumpAndSettle();
    expect(find.text('Next: pay ₹300'), findsOneWidget, reason: 'Bala and Chitra: Anu is registered');
    expect(find.text('Clear all shown'), findsOneWidget);
    await tester.tap(find.byKey(const Key('register-pick-all')));
    await tester.pumpAndSettle();
    expect(find.text('Next: pay ₹300'), findsNothing);
  });

  testWidgets('search filters by name or roll no and keeps ticks', (tester) async {
    await openRegister(tester, 1);
    await nextStep(tester);
    await tick(tester, 14);
    expect(find.textContaining('1 student'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('register-search')), 'R-11');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('register-student-14')), findsNothing);
    expect(find.byKey(const Key('register-student-11')), findsOneWidget);
    expect(find.textContaining('1 student'), findsOneWidget, reason: 'tick survives search');

    await tester.tap(find.byKey(const Key('register-search-clear')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('register-student-14')), findsOneWidget);
    expect(find.textContaining('1 student'), findsOneWidget);
  });
}
