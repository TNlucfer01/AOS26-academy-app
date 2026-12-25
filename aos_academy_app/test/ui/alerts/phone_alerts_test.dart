// AOS26: Phone alerts (#184), the whole app on the fake server and a fake Firebase.

import 'dart:async';

import 'package:aos_academy_app/ui/competition_results/widgets/competition_results_screen.dart';
import 'package:aos_academy_app/ui/competitions/widgets/competition_screen.dart';
import 'package:aos_academy_app/ui/plan/widgets/plan_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/models/fake_academy.dart';

void main() {
  late FakeServices services;
  late FakeAcademy sri;
  late FakeAcademy other;

  setUp(() {
    services = FakeServices();
    [sri, other, ...] = services.api.academies;
  });

  Future<void> logInAsOther(WidgetTester tester) => logIn(tester, other.email, other.password);

  Future<void> logOut(WidgetTester tester) async {
    await openProfile(tester);
    await tester.scrollUntilVisible(find.byKey(const Key('profile-logout')), 200);
    await tester.tap(find.byKey(const Key('profile-logout')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-submit')), findsOneWidget);
  }

  /// The academy whose alerts reach this phone, or null.
  int? alertsHere() => services.api.alertsOn(services.alerts.live);

  Future<void> comeBack(WidgetTester tester) async {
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
  }

  Future<void> pressAlert(WidgetTester tester, Map<String, dynamic> data) async {
    services.alerts.press(data);
    await tester.pumpAndSettle();
  }

  final home = find.byKey(const Key('bottom-tabs'));

  testWidgets('login asks for permission and turns this phone on', (tester) async {
    await pumpAcademyApp(tester, services);
    expect(services.alerts.timesAsked, 0); // not before we know who it is for
    await logInAsSri(tester);
    expect(services.alerts.timesAsked, 1);
    expect(alertsHere(), sri.id);
  });

  testWidgets('without Google on the phone the app still works; the phone is turned on later', (tester) async {
    services.alerts.broken = true;
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    expect(home, findsOneWidget);
    expect(alertsHere(), isNull);
    services.alerts.broken = false;
    await comeBack(tester);
    expect(alertsHere(), sri.id);
  });

  testWidgets('a server that refused the phone is asked again when the academy comes back', (tester) async {
    services.api.refuse('PUT /phone', status: 500, code: 'SERVER_ERROR', message: 'Something went wrong.');
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    expect(home, findsOneWidget);
    expect(alertsHere(), isNull);
    services.api.allow('PUT /phone');
    await comeBack(tester);
    expect(alertsHere(), sri.id);
  });

  testWidgets('Log out stops alerts, and the next academy gets its own', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    services.alerts.shown = 2;
    await logOut(tester);
    expect(services.alerts.shown, 0);
    expect(alertsHere(), isNull);
    await logInAsOther(tester);
    expect(alertsHere(), other.id);
  });

  testWidgets('Log out without internet: alerts stop as soon as there is', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    services.alerts
      ..broken = true
      ..shown = 2;
    await logOut(tester);
    expect(services.alerts.shown, 0); // the next person must not see them
    expect(services.alerts.live, isNotNull); // nothing can be done without internet
    services.alerts.broken = false;
    await comeBack(tester);
    expect(services.alerts.live, isNull);
  });

  testWidgets('a slow Log out never turns off the next academy', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    final held = services.alerts.endHeld = Completer<void>();
    await logOut(tester);
    await logInAsOther(tester);
    held.complete();
    await tester.pumpAndSettle();
    expect(alertsHere(), other.id);
  });

  testWidgets('after a password change this phone keeps its alerts, and is not asked again', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await openProfile(tester);
    await tester.scrollUntilVisible(find.byKey(const Key('profile-change-password')), 200);
    await tester.tap(find.byKey(const Key('profile-change-password')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('change-current')), 'right password');
    await tester.enterText(find.byKey(const Key('change-new')), 'my new password 1');
    await tester.enterText(find.byKey(const Key('change-repeat')), 'my new password 1');
    await tester.tap(find.byKey(const Key('change-save')));
    await tester.pumpAndSettle();
    expect(sri.password, 'my new password 1');
    expect(alertsHere(), sri.id);
    expect(services.alerts.timesAsked, 1);
  });

  testWidgets('each kind of alert opens its page', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    for (final (data, page) in [
      ({'page': 'plan'}, PlanScreen),
      ({'page': 'competition', 'competitionId': '1'}, CompetitionScreen),
      ({'page': 'competition_results', 'competitionId': '3'}, CompetitionResultsScreen),
    ]) {
      await pressAlert(tester, data);
      expect(find.byType(page), findsOneWidget, reason: '$data');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(home, findsOneWidget);
    }
  });

  testWidgets('an alert with an unknown kind or a bad id opens nothing', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    for (final data in <Map<String, dynamic>>[
      {},
      {'page': 'something new'},
      {'page': 'competition'},
      {'page': 'competition', 'competitionId': '1/register'},
      {'page': 'competition_results', 'competitionId': '-3'},
    ]) {
      await pressAlert(tester, data);
      expect(home, findsOneWidget, reason: '$data');
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('an alert that opens the closed app opens its page, once', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    services.alerts.openedBy = {'page': 'plan'};
    await reopenAcademyApp(tester, services);
    expect(find.byType(PlanScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await comeBack(tester);
    expect(home, findsOneWidget);
  });

  testWidgets('an alert pressed after Log out opens nothing, also after the next login', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await logOut(tester);
    await pressAlert(tester, {'page': 'plan'});
    expect(find.byKey(const Key('login-submit')), findsOneWidget);
    services.alerts.openedBy = {'page': 'plan'};
    await reopenAcademyApp(tester, services);
    await logInAsOther(tester);
    expect(home, findsOneWidget);
    expect(find.byType(PlanScreen), findsNothing);
  });
}
