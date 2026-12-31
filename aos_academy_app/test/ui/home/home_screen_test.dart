// AOS26: widget tests for A-05 Home tiles, the plan warning and the expired
// banner (ticket #6), run against the fake API client (seam 2).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  testWidgets('tiles show students used of the limit, credits left and the end date', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);

    expect(find.descendant(of: find.byKey(const Key('home-tile-students')), matching: find.text('12 / 50')),
        findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('home-tile-credits')), matching: find.text('165')),
        findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('home-tile-plan')), matching: find.text('ends 31 Jan')),
        findsOneWidget);
    expect(find.byKey(const Key('home-plan-warning')), findsNothing);
    expect(find.byKey(const Key('expired-banner')), findsNothing);
  });

  testWidgets('the plan warning shows when the server sends it, with Renew', (tester) async {
    services.api.academies.first.planWarning = 'Your plan ends in 3 days, on 31 Jan 2027.';
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);

    expect(find.text('Your plan ends in 3 days, on 31 Jan 2027.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('home-renew')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Renew plan'), findsOneWidget, reason: 'Renew opens Renew, as in the prototype');
  });

  testWidgets('expired: the banner with Renew shows on every tab', (tester) async {
    services.api.academies.first.standing = 'expired';
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);

    expect(find.byKey(const Key('expired-banner')), findsOneWidget);
    expect(find.textContaining('Your plan ended on 31 Jan 2027.'), findsOneWidget);
    for (final tab in ['Students', 'Tests', 'Competitions', 'Messages']) {
      await tester.tap(find.widgetWithText(NavigationDestination, tab));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('expired-banner')), findsOneWidget, reason: 'banner on $tab');
    }
    await tester.tap(find.byKey(const Key('expired-renew')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Renew plan'), findsOneWidget);
  });

  testWidgets('coming back to the app loads Home again', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    services.api.academies.first.creditsLeft = 140;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('home-tile-credits')), matching: find.text('140')),
        findsOneWidget);
  });

  testWidgets('the Students tile opens the Students tab', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.byKey(const Key('home-tile-students')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('students-search')), findsOneWidget);
  });

  testWidgets('Credits left and Plan ends open Plan and payments', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    for (final tile in ['home-tile-credits', 'home-tile-plan']) {
      await tester.tap(find.byKey(Key(tile)));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Plan and payments'), findsOneWidget, reason: '$tile opens the plan');
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('no internet: Try again loads the tiles', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    services.api.offline = true;
    await reopenAcademyApp(tester, services); // the saved login, server away
    services.api.offline = false;
    await tester.tap(find.byKey(const Key('offline-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-tile-students')), findsOneWidget);
  });

  testWidgets("another academy never sees the last one's tiles", (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await openProfile(tester);
    await tester.scrollUntilVisible(find.byKey(const Key('profile-logout')), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-logout')));
    await tester.pumpAndSettle();

    services.api.academies[1]
      ..studentsUsed = 3
      ..studentLimit = 10;
    await logIn(tester, 'star@abacus.test', 'star password');
    expect(find.text('3 / 10'), findsOneWidget);
    expect(find.text('12 / 50'), findsNothing);
  });
}
