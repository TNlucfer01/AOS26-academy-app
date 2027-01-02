// AOS26: leaving and finishing step flows (#117), run against the fake API
// client (seam 2). X leaves in one tap, asking "Leave without saving?" only
// when something is unsaved; the in-flow Back and the phone's Back go one
// step back; after Send or Register one Back lands on the list.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/models/fake_students.dart';

/// The phone's (or the browser's) Back.
Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/navigation',
    const JSONMethodCodec().encodeMethodCall(const MethodCall('popRoute')),
    (_) {},
  );
  await tester.pumpAndSettle();
}

void main() {
  late FakeServices services;

  setUp(() {
    services = FakeServices();
    services.api.students.addAll([
      FakeStudent(1, fakeStudent(14, 'Bala', 2)),
      FakeStudent(1, fakeStudent(16, 'Karthik', 5)),
    ]);
  });

  Future<void> openTab(WidgetTester tester, String tab) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, tab));
    await tester.pumpAndSettle();
  }

  Future<void> openNewAssessment(WidgetTester tester) async {
    await openTab(tester, 'Tests');
    await tester.tap(find.byKey(const Key('assessments-new')));
    await tester.pumpAndSettle();
  }

  final stepTitle = find.byKey(const Key('new-step'));
  final discardDialog = find.byKey(const Key('flow-discard-dialog'));

  group('New test', () {
    testWidgets('X with nothing changed leaves in one tap, with no question', (tester) async {
      await openNewAssessment(tester);
      await tester.tap(find.byKey(const Key('flow-close')));
      await tester.pumpAndSettle();
      expect(discardDialog, findsNothing);
      expect(stepTitle, findsNothing);
      expect(find.byKey(const Key('assessment-10')), findsOneWidget, reason: 'back on the list');
    });

    testWidgets('opens ready to send: two presses, and nothing to lose by leaving (AD-40)', (tester) async {
      services.api.suggestedTestName = 'Test 15';
      await openNewAssessment(tester);
      expect(find.byKey(const Key('step-current-4')), findsOneWidget);
      await tester.tap(find.byKey(const Key('flow-close')));
      await tester.pumpAndSettle();
      expect(discardDialog, findsNothing, reason: 'the academy has typed nothing');

      await tester.tap(find.byKey(const Key('assessments-new')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('review-change-students')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('step-current-2')), findsOneWidget);
      await tester.tap(find.byKey(const Key('new-next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('new-next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('new-send')));
      await tester.pumpAndSettle();
      expect(services.api.savedDrafts.single.name, 'Test 15');
      expect(services.api.savedDrafts.single.studentIds, [11, 13, 14, 16], reason: 'every active student');
      expect(stepTitle, findsNothing, reason: 'sent');
    });

    testWidgets('X after typing asks first: Keep editing stays, Discard leaves', (tester) async {
      await openNewAssessment(tester);
      await tester.enterText(find.byKey(const Key('new-name')), 'Weekly 14');
      await tester.pump();
      await tester.tap(find.byKey(const Key('flow-close')));
      await tester.pumpAndSettle();
      expect(find.text('Leave without saving?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('flow-keep-editing')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('step-current-1')), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(const Key('new-name')), matching: find.text('Weekly 14')),
        findsWidgets,
        reason: 'nothing was lost',
      );

      await tester.tap(find.byKey(const Key('flow-close')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('flow-discard')));
      await tester.pumpAndSettle();
      expect(stepTitle, findsNothing);
      expect(find.byKey(const Key('assessment-10')), findsOneWidget);
    });

    testWidgets('from step 3, one X leaves the whole flow', (tester) async {
      await openNewAssessment(tester);
      await tester.enterText(find.byKey(const Key('new-name')), 'Weekly 14');
      await tester.pump();
      await tester.tap(find.byKey(const Key('new-next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('new-student-13')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('new-next')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('step-current-3')), findsOneWidget);

      await tester.tap(find.byKey(const Key('flow-close')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('flow-discard')));
      await tester.pumpAndSettle();
      expect(stepTitle, findsNothing, reason: 'not step 2, the whole flow');
    });

    testWidgets("the in-flow Back and the phone's Back go one step back", (tester) async {
      await openNewAssessment(tester);
      expect(find.byKey(const Key('new-back')), findsNothing, reason: 'no earlier step on step 1');
      await tester.enterText(find.byKey(const Key('new-name')), 'Weekly 14');
      await tester.pump();
      await tester.tap(find.byKey(const Key('new-next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('new-student-13')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('new-next')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('new-back')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('step-current-2')), findsOneWidget);

      await systemBack(tester);
      expect(find.byKey(const Key('step-current-1')), findsOneWidget);

      await systemBack(tester);
      expect(find.text('Leave without saving?'), findsOneWidget, reason: 'step 1: Back leaves, as X does');
    });

    testWidgets('after Send, one Back lands on Home, not on the last step', (tester) async {
      await openNewAssessment(tester);
      await tester.enterText(find.byKey(const Key('new-name')), 'Weekly 14');
      await tester.pump();
      await tester.tap(find.byKey(const Key('new-next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('new-student-13')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('new-next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('new-next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('new-send')));
      await tester.pumpAndSettle();

      expect(stepTitle, findsNothing, reason: 'the flow is gone after Send');
      expect(find.text('Weekly 14'), findsWidgets, reason: 'the list shows the sent test');
      expect(discardDialog, findsNothing);
    });
  });

  group('Register students', () {
    Future<void> openRegister(WidgetTester tester) async {
      await openTab(tester, 'Competitions');
      await tester.tap(find.byKey(const Key('competition-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('competition-register')));
      await tester.pumpAndSettle();
    }

    testWidgets('X with nothing ticked leaves at once; with a tick it asks first', (tester) async {
      await openRegister(tester);
      await tester.tap(find.byKey(const Key('flow-close')));
      await tester.pumpAndSettle();
      expect(discardDialog, findsNothing);
      expect(find.widgetWithText(AppBar, 'Register students'), findsNothing);

      await tester.tap(find.byKey(const Key('competition-register')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('register-next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('register-student-14')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('flow-close')));
      await tester.pumpAndSettle();
      expect(find.text('Leave without saving?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('flow-discard')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Register students'), findsNothing);
      expect(find.byKey(const Key('competition-register')), findsOneWidget, reason: 'back on the competition');
    });

    testWidgets("the phone's Back goes one step back and keeps the picks", (tester) async {
      await openRegister(tester);
      await tester.tap(find.byKey(const Key('register-next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('register-student-14')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('register-next')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('register-save')), findsOneWidget, reason: 'on step 3, Pay');

      await systemBack(tester);
      expect(discardDialog, findsNothing);
      expect(find.byKey(const Key('register-student-14')), findsOneWidget, reason: 'back on step 2');

      await systemBack(tester);
      expect(find.byKey(const Key('register-slot-all')), findsOneWidget, reason: 'back on step 1');

      await systemBack(tester);
      expect(discardDialog, findsOneWidget, reason: 'step 1: Back leaves, as X does, and Bala is still picked');
    });

    testWidgets('after Register, one Back lands on the competition list, not on Register', (tester) async {
      await openRegister(tester);
      await tester.tap(find.byKey(const Key('register-next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('register-student-14')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('register-next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('register-save')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Register students'), findsNothing);
      expect(find.byKey(const Key('competition-register')), findsOneWidget);

      await systemBack(tester);
      expect(find.widgetWithText(AppBar, 'Register students'), findsNothing);
      expect(find.byKey(const Key('competition-1')), findsOneWidget, reason: 'the Competitions list');
    });
  });
}
