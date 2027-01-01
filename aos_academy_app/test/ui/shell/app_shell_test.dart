// AOS26: widget tests for the app shell and staying logged in (ticket #3),
// run against the fake API client (seam 2).

import 'package:aos_academy_app/ui/shell/widgets/app_tab.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

const _onePixelPng =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  testWidgets('logs in and shows the 5 tabs and the profile icon', (tester) async {
    await pumpAcademyApp(tester, services);
    expect(find.text('Log in to your academy'), findsOneWidget);

    await logIn(tester, 'SRI@abacus.test', 'right password');

    for (final tab in appTabs) {
      expect(find.widgetWithText(NavigationDestination, tab.label), findsOneWidget);
    }
    expect(find.byKey(const Key('profile-icon')), findsOneWidget);
    expect(find.text('Sri Abacus'), findsOneWidget, reason: 'Home shows the academy name');
    expect(services.tokens.token, isNotNull, reason: 'the token is kept on the phone');
  });

  testWidgets('Home shows the academy logo beside the name when it has one', (tester) async {
    services.api.academies.first.logoUrl = _onePixelPng;
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);

    expect(find.byKey(const Key('home-logo')), findsOneWidget);
    expect(find.text('Sri Abacus'), findsOneWidget);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Students'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-logo')), findsNothing, reason: 'other tabs show their own title');

    await tester.tap(find.widgetWithText(NavigationDestination, 'Home'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-logo')), findsOneWidget);
    expect(services.api.logoCalls, 1, reason: 'the logo loads once per login, not on every refresh');
  });

  testWidgets('Home shows the name alone when the academy has no logo', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);

    expect(find.byKey(const Key('home-logo')), findsNothing);
    expect(find.text('Sri Abacus'), findsOneWidget);
  });

  testWidgets('Home shows an https logo beside the name', (tester) async {
    final pngBytes = UriData.parse(_onePixelPng).contentAsBytes();
    services.api.hostedFiles['https://cdn.example.test/sri.png'] = pngBytes;
    services.api.academies.first.logoUrl = 'https://cdn.example.test/sri.png';
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);

    expect(find.byKey(const Key('home-logo')), findsOneWidget);
    expect(find.text('Sri Abacus'), findsOneWidget);
  });

  testWidgets('Home shows the name alone with no blank space when logo bytes cannot be read', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    final nameXWithoutLogo = tester.getTopLeft(find.text('Sri Abacus')).dx;

    await tester.tap(find.byKey(const Key('profile-icon')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('profile-logout')), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-logout')));
    await tester.pumpAndSettle();

    services.api.academies.first.logoUrl = 'data:image/png;base64,bm90LWFuLWltYWdl'; // "not-an-image"
    await logInAsSri(tester);

    expect(find.text('Sri Abacus'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Sri Abacus')).dx,
      nameXWithoutLogo,
      reason: 'unreadable logo leaves no blank space before the academy name',
    );
  });

  testWidgets('each tab opens, and the profile icon is on all of them', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Students'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('students-search')), findsOneWidget);
    expect(find.byKey(const Key('profile-icon')), findsOneWidget);

    // Select opens multi-select mode on Students.
    await tester.tap(find.byKey(const Key('shell-select')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('students-selection')), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('students-change-level'))).onPressed,
      isNull,
      reason: 'nothing picked yet',
    );
    await tester.tap(find.byKey(const Key('students-selection-clear')));
    await tester.pumpAndSettle();

    // Promote by marks and tests still opens from Students (#142).
    await tester.tap(find.byKey(const Key('shell-promote')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('promote-marks')), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    for (final tab in ['Tests', 'Competitions', 'Messages', 'Home']) {
      await tester.tap(find.widgetWithText(NavigationDestination, tab));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile-icon')), findsOneWidget, reason: tab);
    }
  });

  testWidgets('stays logged in when the app opens again, until Log out', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);

    await reopenAcademyApp(tester, services);
    expect(find.byKey(const Key('profile-icon')), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile-icon')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('profile-logout')), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-logout')));
    await tester.pumpAndSettle();
    expect(find.text('Log in to your academy'), findsOneWidget);
    expect(find.text('Profile'), findsNothing, reason: 'the profile screen closes on Log out');
    expect(services.tokens.token, isNull);
  });

  testWidgets('a token the server has ended goes back to login', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    services.api.endAllSessions(); // e.g. Markitech sent a new password

    await reopenAcademyApp(tester, services);
    expect(find.text('Log in to your academy'), findsOneWidget);
    expect(services.tokens.token, isNull);
  });

  testWidgets('no internet with a saved login: Try again, and the login is kept', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    services.api.offline = true;

    await reopenAcademyApp(tester, services);
    expect(find.byKey(const Key('offline-retry')), findsOneWidget);
    expect(services.tokens.token, isNotNull);

    services.api.offline = false;
    await tester.tap(find.byKey(const Key('offline-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-icon')), findsOneWidget);
  });
}
