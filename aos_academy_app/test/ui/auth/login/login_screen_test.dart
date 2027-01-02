// AOS26: widget tests for A-01 Login (ticket #3), run against the fake API
// client (seam 2).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../testing/actions.dart';
import '../../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  testWidgets('wrong password shows the server words and stays on login', (tester) async {
    await pumpAcademyApp(tester, services);
    await logIn(tester, 'sri@abacus.test', 'not it');
    expect(find.text('Wrong email or password.'), findsOneWidget);
    expect(find.byKey(const Key('profile-icon')), findsNothing);
    expect(services.tokens.token, isNull);
  });

  testWidgets('a crash while logging in says so instead of nothing', (tester) async {
    await pumpAcademyApp(tester, services);
    final answer = services.api.hold('POST /auth/login');
    await tester.enterText(find.byKey(const Key('login-email')), 'sri@abacus.test');
    await tester.enterText(find.byKey(const Key('login-password')), 'right password');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pump();
    answer.completeError(RangeError('a bug'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isRangeError, reason: 'still reported for developers');
    expect(find.text('Something went wrong. Please try again.'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget, reason: 'the button can be pressed again');
  });

  testWidgets('a screen reader hears what each box is for', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpAcademyApp(tester, services);
    for (final (key, label) in [('login-email', 'Email'), ('login-password', 'Password')]) {
      final box = find.descendant(of: find.byKey(Key(key)), matching: find.byType(EditableText));
      expect(tester.getSemantics(box).label, startsWith(label));
    }
    handle.dispose();
  });

  testWidgets('empty fields are checked before asking the server', (tester) async {
    await pumpAcademyApp(tester, services);
    await logIn(tester, '', '');
    expect(find.text('Enter your email.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget, reason: 'both boxes are marked at once');
    await logIn(tester, 'sri@abacus.test', '');
    expect(find.text('Enter your email.'), findsNothing);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(services.api.loginCalls, 0);
  });

  testWidgets('an empty box after a wrong password drops the old answer', (tester) async {
    await pumpAcademyApp(tester, services);
    await logIn(tester, 'sri@abacus.test', 'not it');
    await logIn(tester, 'sri@abacus.test', '');
    expect(find.text('Wrong email or password.'), findsNothing);
    expect(find.text('Enter your password.'), findsOneWidget);
  });

  testWidgets('labels sit inside the boxes', (tester) async {
    await pumpAcademyApp(tester, services);
    for (final (key, label) in [('login-email', 'Email'), ('login-password', 'Password')]) {
      expect(find.descendant(of: find.byKey(Key(key)), matching: find.text(label)), findsOneWidget);
      expect(find.text(label), findsOneWidget, reason: 'and not above it too');
    }
  });

  testWidgets('5 wrong passwords: paused for 15 minutes, with the time left', (tester) async {
    await pumpAcademyApp(tester, services);
    for (var i = 0; i < 5; i++) {
      await logIn(tester, 'sri@abacus.test', 'not it');
    }
    expect(find.text('Too many tries. Try again in 15 minutes.'), findsOneWidget);

    await logIn(tester, 'sri@abacus.test', 'right password');
    expect(find.text('Too many tries. Try again in 14 minutes.'), findsOneWidget);
  });

  testWidgets('a paused academy sees the reason and a WhatsApp Markitech link', (tester) async {
    services.api.academies.first.pausedReason = 'Fees not received';
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);

    expect(find.byKey(const Key('login-paused')), findsOneWidget);
    expect(find.text('Markitech has paused this login.'), findsOneWidget);
    expect(find.text('Reason: Fees not received'), findsOneWidget);

    await tester.tap(find.byKey(const Key('login-whatsapp')));
    await tester.pump();
    expect(services.links.opened, [Uri.parse('https://wa.me/919876543210')]);
    expect(services.tokens.token, isNull);
  });

  testWidgets('no WhatsApp on this phone: the paused login says so', (tester) async {
    services.links.opens = false;
    services.api.academies.first.pausedReason = 'Fees not received';
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.byKey(const Key('login-whatsapp')));
    await tester.pumpAndSettle();
    expect(find.textContaining("WhatsApp didn't open"), findsOneWidget);
  });

  testWidgets('a not-paid academy cannot log in', (tester) async {
    services.api.academies.first.paidYet = false;
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    expect(
      find.text("This academy hasn't paid for its first plan yet. Please contact Markitech."),
      findsOneWidget,
    );
    expect(find.byKey(const Key('profile-icon')), findsNothing);
  });

  testWidgets('an expired academy can log in', (tester) async {
    services.api.academies.first.standing = 'expired';
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    expect(find.byKey(const Key('profile-icon')), findsOneWidget);
  });
}
