// AOS26: every screen with pull to refresh says when a refresh failed, keeps
// what it showed, and Retry brings it up to date (UX check, 27 Dec 2026).
// Students and Assessments have their own line, from #131.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/fakes/services/fake_api_client.dart';

void main() {
  late FakeServices services;

  setUp(() {
    services = FakeServices();
    services.api.familyMessages.add(
      FakeFamilyMessage(id: 1, academyId: 1, studentName: 'Anu', triggerWords: 'Assessment sent'),
    );
  });

  // Each screen: the tab to open (null for Home), then what to tap there.
  const screens = <String, ({String? tab, String? tap})>{
    'Home': (tab: null, tap: null),
    'Plan': (tab: null, tap: 'home-tile-credits'),
    'Competitions': (tab: 'Competitions', tap: null),
    'One competition': (tab: 'Competitions', tap: 'competition-1'),
    'Competition results': (tab: 'Competitions', tap: 'competition-3'),
    'Assessment results': (tab: 'Assessments', tap: 'assessment-10'),
    'Student page': (tab: 'Students', tap: 'student-11'),
    'Promote': (tab: 'Students', tap: 'shell-promote'),
    'Messages': (tab: 'Messages', tap: null),
  };

  for (final MapEntry(key: name, value: screen) in screens.entries) {
    testWidgets('$name: a failed refresh says so, and Retry clears it', (tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await pumpAcademyApp(tester, services);
      await logInAsSri(tester);
      if (screen.tab case final tab?) {
        await tester.tap(find.widgetWithText(NavigationDestination, tab));
        await tester.pumpAndSettle();
      }
      if (screen.tap case final key?) {
        await tester.tap(find.byKey(Key(key)));
        await tester.pumpAndSettle();
      }
      final body = find.byType(RefreshIndicator);
      expect(body, findsOneWidget);
      expect(find.byKey(const Key('refresh-error')), findsNothing);

      services.api.offline = true;
      await tester.fling(body, const Offset(0, 500), 1000);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('refresh-error')), findsOneWidget);
      expect(body, findsOneWidget, reason: 'what loaded before stays');

      services.api.offline = false;
      await tester.tap(find.byKey(const Key('refresh-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('refresh-error')), findsNothing);
    });
  }
}
