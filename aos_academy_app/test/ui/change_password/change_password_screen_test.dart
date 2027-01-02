// AOS26: widget tests for Change password (ticket #5), run against the fake
// API client (seam 2).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openChangePassword(WidgetTester tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await openProfile(tester);
    await tester.tap(find.byKey(const Key('profile-change-password')));
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, {required String current, required String next, String? repeat}) async {
    await tester.enterText(find.byKey(const Key('change-current')), current);
    await tester.enterText(find.byKey(const Key('change-new')), next);
    await tester.enterText(find.byKey(const Key('change-repeat')), repeat ?? next);
    await tester.tap(find.byKey(const Key('change-save')));
    await tester.pumpAndSettle();
  }

  testWidgets('needs the current password; other phones end and this one stays', (tester) async {
    final otherPhone = services.api.loginOnAnotherPhone(1);
    await openChangePassword(tester);

    await fill(tester, current: 'right password', next: 'my new password 1');

    expect(find.text('Password changed. Your other phones are logged out.'), findsOneWidget);
    expect(find.byKey(const Key('profile-details')), findsOneWidget, reason: 'back on Profile, still logged in');
    expect(services.api.isTokenActive(otherPhone), isFalse);
    expect(services.api.isTokenActive(services.tokens.token!), isTrue, reason: 'this phone kept a fresh token');

    // The app opens again later: still logged in with the fresh token.
    await reopenAcademyApp(tester, services);
    expect(find.byKey(const Key('profile-icon')), findsOneWidget);
  });

  testWidgets('a wrong current password is shown on its field and nothing changes', (tester) async {
    await openChangePassword(tester);
    await fill(tester, current: 'not it', next: 'my new password 1');
    expect(find.text("That isn't your current password."), findsOneWidget);
    expect(services.api.academies.first.password, 'right password');
  });

  testWidgets('the two new passwords must match, checked before asking the server', (tester) async {
    await openChangePassword(tester);
    await fill(tester, current: 'right password', next: 'my new password 1', repeat: 'something else');
    expect(find.text("The two passwords don't match."), findsOneWidget);
    expect(services.api.academies.first.password, 'right password');
  });

  testWidgets('a blank form shows every missing field at once', (tester) async {
    await openChangePassword(tester);
    await fill(tester, current: '', next: '');
    expect(find.text('Enter your current password.'), findsOneWidget);
    expect(find.text('Enter a new password.'), findsOneWidget);
  });

  testWidgets('each box has its own show/hide eye', (tester) async {
    await openChangePassword(tester);
    bool hidden(String key) => tester
        .widget<EditableText>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(EditableText)))
        .obscureText;
    const keys = ['change-current', 'change-new', 'change-repeat'];
    for (final key in keys) {
      expect(keys.map(hidden), everyElement(isTrue));
      await tester.tap(find.descendant(of: find.byKey(Key(key)), matching: find.byTooltip('Show password')));
      await tester.pumpAndSettle();
      expect([for (final k in keys) if (!hidden(k)) k], [key], reason: 'only this box shows its words');
      await tester.tap(find.byTooltip('Hide password'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets("a short password gets the server's rule", (tester) async {
    await openChangePassword(tester);
    await fill(tester, current: 'right password', next: 'short');
    expect(find.text('Use at least 10 characters.'), findsOneWidget);
  });
}
