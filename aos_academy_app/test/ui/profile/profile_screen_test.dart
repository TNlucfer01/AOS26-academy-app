// AOS26: widget tests for A-04 Profile (ticket #5), run against the fake API
// client (seam 2).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  testWidgets("shows the academy's details from the server", (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await openProfile(tester);

    expect(find.byKey(const Key('profile-details')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('profile-details')), matching: find.text('Sri Abacus')),
        findsOneWidget);
    expect(find.textContaining('98765 01234'), findsWidgets);
    // As in the design: the card shows name and contact, not the owner or address.
    expect(find.text('Lakshmi R'), findsNothing);
    expect(find.text('12 Gandhi Road, Madurai'), findsNothing);
    expect(find.text('Ravi K'), findsNothing, reason: "never another academy's details");
  });

  testWidgets('Help opens WhatsApp to Markitech', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await openProfile(tester);

    await tester.tap(find.byKey(const Key('profile-help')));
    await tester.pump();
    expect(services.links.opened, [Uri.parse('https://wa.me/919876543210')]);
  });

  testWidgets('Log out removes the token from the device and returns to login', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await openProfile(tester);

    await tester.scrollUntilVisible(find.byKey(const Key('profile-logout')), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-logout')));
    await tester.pumpAndSettle();
    expect(find.text('Log in to your academy'), findsOneWidget);
    expect(services.tokens.token, isNull);
  });

  testWidgets('no internet: the details show Try again, and work after it', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    services.api.offline = true;
    await openProfile(tester);
    expect(find.byKey(const Key('profile-retry')), findsOneWidget);

    services.api.offline = false;
    await tester.tap(find.byKey(const Key('profile-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-details')), findsOneWidget);
  });

  testWidgets('a login ended on another phone goes back to the login screen', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    services.api.endAllSessions();

    await openProfile(tester);
    expect(find.text('Log in to your academy'), findsOneWidget);
    expect(services.tokens.token, isNull);
    expect(find.text('Your session has ended. Please log in again.'), findsOneWidget, reason: 'it says why');
  });

  testWidgets('no WhatsApp on this phone: Help says so', (tester) async {
    services.links.opens = false;
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await openProfile(tester);
    await tester.tap(find.byKey(const Key('profile-help')));
    await tester.pumpAndSettle();
    expect(find.textContaining("WhatsApp didn't open"), findsOneWidget);
  });
}
