// AOS26: widget tests for A-01 Login and the app shell (ticket #3), run
// against the fake academy API (seam 2).

import 'package:aos_academy_app/app.dart';
import 'package:aos_academy_app/screens/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes/fake_academy_api.dart';
import 'fakes/memory_token_store.dart';

void main() {
  late FakeAcademyApi api;
  late MemoryTokenStore tokens;
  late List<Uri> opened;

  setUp(() {
    api = FakeAcademyApi();
    tokens = MemoryTokenStore();
    opened = [];
  });

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(
      AcademyApp(
        api: api,
        tokens: tokens,
        openUrl: (url) async {
          opened.add(url);
          return true;
        },
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> logIn(WidgetTester tester, String email, String password) async {
    await tester.enterText(find.byKey(const Key('login-email')), email);
    await tester.enterText(find.byKey(const Key('login-password')), password);
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
  }

  testWidgets('logs in and shows the 5 tabs and the profile icon', (tester) async {
    await openApp(tester);
    expect(find.text('Academy login'), findsOneWidget);

    await logIn(tester, 'SRI@abacus.test', 'right password');

    for (final tab in appTabs) {
      expect(find.widgetWithText(NavigationDestination, tab.label), findsOneWidget);
    }
    expect(find.byKey(const Key('profile-icon')), findsOneWidget);
    expect(find.text('Sri Abacus'), findsOneWidget, reason: 'Home shows the academy name');
    expect(tokens.token, isNotNull, reason: 'the token is kept on the phone');
  });

  testWidgets('each tab opens; the profile icon is on Home only', (tester) async {
    await openApp(tester);
    await logIn(tester, 'sri@abacus.test', 'right password');

    await tester.tap(find.widgetWithText(NavigationDestination, 'Students'));
    await tester.pumpAndSettle();
    expect(find.text('Students will show here.'), findsOneWidget);
    expect(find.byKey(const Key('profile-icon')), findsNothing);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Promote'));
    await tester.pumpAndSettle();
    expect(find.text('Promote will show here.'), findsOneWidget);
  });

  testWidgets('wrong password shows the server words and stays on login', (tester) async {
    await openApp(tester);
    await logIn(tester, 'sri@abacus.test', 'not it');
    expect(find.text('Wrong email or password.'), findsOneWidget);
    expect(find.byKey(const Key('profile-icon')), findsNothing);
    expect(tokens.token, isNull);
  });

  testWidgets('empty fields are checked before asking the server', (tester) async {
    await openApp(tester);
    await logIn(tester, '', '');
    expect(find.text('Enter your email.'), findsOneWidget);
    expect(api.loginCalls, 0);
  });

  testWidgets('5 wrong passwords: paused for 15 minutes, with the time left', (tester) async {
    await openApp(tester);
    for (var i = 0; i < 5; i++) {
      await logIn(tester, 'sri@abacus.test', 'not it');
    }
    expect(find.text('Too many tries. Try again in 15 minutes.'), findsOneWidget);

    await logIn(tester, 'sri@abacus.test', 'right password');
    expect(find.text('Too many tries. Try again in 14 minutes.'), findsOneWidget);
  });

  testWidgets('a paused academy sees the reason and a WhatsApp Markitech link', (tester) async {
    api.academies.first.pausedReason = 'Fees not received';
    await openApp(tester);
    await logIn(tester, 'sri@abacus.test', 'right password');

    expect(find.byKey(const Key('login-paused')), findsOneWidget);
    expect(find.text('Markitech has paused this login.'), findsOneWidget);
    expect(find.text('Reason: Fees not received'), findsOneWidget);

    await tester.tap(find.byKey(const Key('login-whatsapp')));
    expect(opened, [Uri.parse('https://wa.me/919876543210')]);
    expect(tokens.token, isNull);
  });

  testWidgets('a not-paid academy cannot log in', (tester) async {
    api.academies.first.paidYet = false;
    await openApp(tester);
    await logIn(tester, 'sri@abacus.test', 'right password');
    expect(
      find.text("This academy hasn't paid for its first plan yet. Please contact Markitech."),
      findsOneWidget,
    );
    expect(find.byKey(const Key('profile-icon')), findsNothing);
  });

  testWidgets('an expired academy can log in', (tester) async {
    api.academies.first.standing = 'expired';
    await openApp(tester);
    await logIn(tester, 'sri@abacus.test', 'right password');
    expect(find.byKey(const Key('profile-icon')), findsOneWidget);
  });

  testWidgets('stays logged in when the app opens again, until Log out', (tester) async {
    await openApp(tester);
    await logIn(tester, 'sri@abacus.test', 'right password');

    // The app is closed and opened again: the saved token still works.
    await tester.pumpWidget(const SizedBox());
    await openApp(tester);
    expect(find.byKey(const Key('profile-icon')), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile-icon')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-logout')));
    await tester.pumpAndSettle();
    expect(find.text('Academy login'), findsOneWidget);
    expect(tokens.token, isNull);
  });

  testWidgets('a token the server has ended goes back to login', (tester) async {
    await openApp(tester);
    await logIn(tester, 'sri@abacus.test', 'right password');
    api.endAllSessions(); // e.g. Markitech sent a new password

    await tester.pumpWidget(const SizedBox());
    await openApp(tester);
    expect(find.text('Academy login'), findsOneWidget);
    expect(tokens.token, isNull);
  });

  testWidgets('no internet with a saved login: Try again, and the login is kept', (tester) async {
    await openApp(tester);
    await logIn(tester, 'sri@abacus.test', 'right password');
    api.offline = true;

    await tester.pumpWidget(const SizedBox());
    await openApp(tester);
    expect(find.byKey(const Key('offline-retry')), findsOneWidget);
    expect(tokens.token, isNotNull);

    api.offline = false;
    await tester.tap(find.byKey(const Key('offline-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-icon')), findsOneWidget);
  });
}
