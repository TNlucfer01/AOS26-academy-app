// AOS26: widget tests for Home activity (ticket #7), run against the fake API
// client (seam 2).

import 'package:aos_academy_app/domain/models/home_activity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/models/fake_home_activity.dart';

void main() {
  late FakeServices services;

  setUp(() {
    services = FakeServices();
    services.api.academies.first.activity = busyHomeActivity;
  });

  Future<void> openHome(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 2400)); // the whole Home at once
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
  }

  testWidgets('Needs you lists waiting students and unpaid entries, each tappable', (tester) async {
    await openHome(tester);
    expect(find.text('Kavin'), findsOneWidget);
    expect(find.text('Level 2 · Waiting approval'), findsOneWidget);
    expect(find.text('3 unpaid entries · ₹750'), findsOneWidget);

    await tester.tap(find.byKey(const Key('needs-student-31')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('students-search')), findsOneWidget, reason: 'opens the Students tab');

    await tester.tap(find.widgetWithText(NavigationDestination, 'Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('needs-competition-4')));
    await tester.pumpAndSettle();
    expect(find.text('Winter Cup'), findsWidgets, reason: "opens that competition's entries");
  });

  testWidgets('the last test by level and the top student per level', (tester) async {
    await openHome(tester);
    expect(find.text('Weekly test 6'), findsWidgets);
    expect(find.text('82.4% · 5'), findsOneWidget);
    expect(find.text('71% · 3'), findsOneWidget);
    expect(find.text('Anu'), findsOneWidget);
    expect(find.text('Level 1 · 96.5% over 4 tests'), findsOneWidget);
  });

  testWidgets('recent assessments: running first, took count, average and server words', (tester) async {
    await openHome(tester);
    final first = tester.getTopLeft(find.byKey(const Key('recent-10'))).dy;
    final second = tester.getTopLeft(find.byKey(const Key('recent-9'))).dy;
    expect(first, lessThan(second));
    expect(find.text('2 of 8 took it · average 18.5'), findsOneWidget);
    expect(find.text('Running'), findsOneWidget);
    expect(find.text('Closed'), findsOneWidget);
  });

  testWidgets('Add student opens Add student; New assessment opens its first step', (tester) async {
    await openHome(tester);
    await tester.tap(find.byKey(const Key('home-new-assessment')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('new-name')), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('home-add-student')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('add-approve')), findsOneWidget);
  });

  testWidgets('a new academy sees empty parts and no Needs you', (tester) async {
    services.api.academies.first.activity = const HomeActivity();
    await openHome(tester);
    expect(find.byKey(const Key('home-needs-you')), findsNothing);
    expect(find.text('No assessments sent yet.'), findsOneWidget);
  });

  testWidgets('if only the activity fails, the tiles still show', (tester) async {
    services.api.activityFails = true;
    await openHome(tester);
    expect(find.byKey(const Key('home-tile-students')), findsOneWidget);
    expect(find.byKey(const Key('home-needs-you')), findsNothing);
  });

  testWidgets("another academy's activity never shows", (tester) async {
    await openHome(tester);
    expect(find.text('Kavin'), findsOneWidget);
    await openProfile(tester);
    await tester.tap(find.byKey(const Key('profile-logout')));
    await tester.pumpAndSettle();
    await logIn(tester, 'star@abacus.test', 'star password');
    expect(find.text('Kavin'), findsNothing);
  });
}
