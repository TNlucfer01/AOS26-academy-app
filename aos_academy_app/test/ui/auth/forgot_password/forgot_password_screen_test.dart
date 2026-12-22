// AOS26: widget tests for A-02 Forgot password (ticket #4), run against the
// fake API client (seam 2).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../testing/actions.dart';
import '../../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openForgot(WidgetTester tester, {String typedEmail = ''}) async {
    await pumpAcademyApp(tester, services);
    if (typedEmail.isNotEmpty) await tester.enterText(find.byKey(const Key('login-email')), typedEmail);
    await tester.tap(find.byKey(const Key('login-forgot')));
    await tester.pumpAndSettle();
  }

  testWidgets('starts with the email typed on login and sends the link', (tester) async {
    await openForgot(tester, typedEmail: 'sri@abacus.test');
    expect(find.widgetWithText(TextField, 'sri@abacus.test'), findsOneWidget);

    await tester.tap(find.byKey(const Key('forgot-send')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('forgot-sent')), findsOneWidget);
    expect(services.api.resetRequests, ['sri@abacus.test']);
  });

  testWidgets('an unknown email gets the same answer', (tester) async {
    await openForgot(tester);
    await tester.enterText(find.byKey(const Key('forgot-email')), 'nobody@abacus.test');
    await tester.tap(find.byKey(const Key('forgot-send')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('forgot-sent')), findsOneWidget);
  });

  testWidgets('an empty email is checked before asking the server', (tester) async {
    await openForgot(tester);
    await tester.tap(find.byKey(const Key('forgot-send')));
    await tester.pumpAndSettle();
    expect(find.text('Enter your email.'), findsOneWidget);
    expect(services.api.resetRequests, isEmpty);
  });

  testWidgets('no internet shows the offline words and the email stays', (tester) async {
    services.api.offline = true;
    await openForgot(tester, typedEmail: 'sri@abacus.test');
    await tester.tap(find.byKey(const Key('forgot-send')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('forgot-error')), findsOneWidget);
    expect(find.widgetWithText(TextField, 'sri@abacus.test'), findsOneWidget);
  });

  testWidgets('Back to log in, then the new password works and the old login has ended', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    services.api.resetPasswordByLink(1, 'new password 123');

    await reopenAcademyApp(tester, services);
    expect(find.text('Log in to your academy'), findsOneWidget, reason: 'the old token was ended');

    await tester.tap(find.byKey(const Key('login-forgot')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('forgot-email')), 'sri@abacus.test');
    await tester.tap(find.byKey(const Key('forgot-send')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('forgot-back')));
    await tester.pumpAndSettle();

    await logIn(tester, 'sri@abacus.test', 'new password 123');
    expect(find.byKey(const Key('profile-icon')), findsOneWidget);
  });
}
