import 'package:aos_academy_app/domain/models/student.dart';
import 'package:aos_academy_app/domain/models/student_page.dart';
import 'package:aos_academy_app/ui/core/ui/async_load_view.dart';
import 'package:aos_academy_app/ui/core/ui/level_chip_bar.dart';
import 'package:aos_academy_app/ui/core/ui/login_once_view.dart';
import 'package:aos_academy_app/ui/student_page/widgets/growth_graph.dart';
import 'package:aos_academy_app/routing/routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  testWidgets('StudentLogin handles null email without printing null', (tester) async {
    final login = StudentLogin.fromJson({
      'username': 'stu01',
      'password': 'secret',
      'sent': [
        {'channel': 'email', 'to': null, 'status': 'failed'},
      ],
    });
    expect(login.sentTo.single.words, isNot(contains('null')));
    expect(login.sentTo.single.words, contains('Not sent'));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoginOnceView(studentName: 'Asha', login: login),
        ),
      ),
    );
    expect(find.textContaining('null'), findsNothing);
    expect(find.text('Email · Not sent: no address on file'), findsOneWidget);
  });

  testWidgets('LevelChipBar dropdown selects a level', (tester) async {
    int? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: LevelChipBar(
              choices: const [
                LevelChoice(value: 0, words: 'Pre-level'),
                LevelChoice(value: 1, words: 'Level 1'),
                LevelChoice(value: 2, words: 'Level 2'),
                LevelChoice(value: 3, words: 'Level 3'),
                LevelChoice(value: 4, words: 'Level 4'),
              ],
              selected: null,
              keyPrefix: 'test-level',
              onSelected: (v) => picked = v,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('test-level-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('test-level-menu-4')));
    await tester.pumpAndSettle();
    expect(picked, 4);
  });

  testWidgets('AddStudentScreen WhatsApp same as phone syncs number and shows place notice', (tester) async {
    final services = FakeServices();
    await tester.binding.setSurfaceSize(const Size(400, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Students'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('students-add')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('add-place-notice')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('add-phone')), '9876543210');
    await tester.tap(find.byKey(const Key('add-whatsapp-same-as-phone')));
    await tester.pumpAndSettle();

    final whatsappField = tester.widget<TextField>(find.byKey(const Key('add-whatsapp')));
    expect(whatsappField.controller?.text, '9876543210');
  });

  testWidgets('PromoteScreen Select all works and shows no preset chips', (tester) async {
    final services = FakeServices();
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    // Open Promote directly via its route (Students header now shows Select).
    Navigator.of(tester.element(find.byType(Scaffold).first)).pushNamed(Routes.promote);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('promote-select-all')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('promote-bar')), findsOneWidget);

    await tester.tap(find.byKey(const Key('promote-select-all')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('promote-bar')), findsNothing);

    // The preset chips are gone (owner's call, 21 Dec 2026): only search,
    // Marks, Tests and Level filter the list.
    expect(find.textContaining('Last 3 tests'), findsNothing);
    expect(find.byKey(const Key('promote-save-preset')), findsNothing);
  });

  testWidgets('CompetitionScreen bulk Move slots moves all selected registrations', (tester) async {
    final services = FakeServices();
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Competitions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-1')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('competition-bulk-move')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('competition-move-bar')), findsOneWidget);

    await tester.tap(find.byKey(const Key('competition-move-select-all')));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(const Key('competition-move-apply'))).top,
      greaterThanOrEqualTo(tester.getRect(find.textContaining(' selected')).bottom),
      reason: 'the count has its own line, so a 360 px phone has room for it',
    );
    await tester.tap(find.byKey(const Key('competition-move-apply')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bulk-move-slot-dialog')), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget, reason: 'slot pickers are bottom sheets (#133)');
    await tester.tap(find.byKey(const Key('bulk-move-to-11')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('competition-move-bar')), findsNothing);
  });

  testWidgets('bulk Move slots moves everyone or no one', (tester) async {
    final services = FakeServices();
    const closed = "Registration has closed, so the exam time can't be changed now.";
    // It closes in the middle: whether that is the second of two requests or the only one.
    services.api
      ..refuse('PUT /competitions/1/registrations/2', code: 'CLOSED', message: closed)
      ..refuse('PUT /competitions/1/registrations', code: 'CLOSED', message: closed);
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Competitions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-bulk-move')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-move-select-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-move-apply')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bulk-move-to-11')));
    await tester.pumpAndSettle();
    expect(find.text(closed), findsOneWidget);
    final entries = services.api.registrations.where((r) => r.competitionId == 1 && r.academyId == 1);
    expect([for (final r in entries) r.slot], [9, 10], reason: 'nobody moved');
  });

  testWidgets('Select all keeps a picked entry that the search hides', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final services = FakeServices();
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Competitions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-bulk-move')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-2'))); // Anitha
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('competition-entries-search')), 'Anu');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('competition-move-select-all')));
    await tester.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget);
  });

  testWidgets('GrowthGraph shows dates and axis units', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GrowthGraph(
            results: [
              StudentResult(
                attemptId: 1,
                assessmentId: 1,
                name: 'Test 1',
                takenAt: DateTime.utc(2026, 1, 10, 6, 0),
                levelName: 'Level 1',
                score: 40,
                outOf: 50,
                accuracyPercent: 80,
                timeTakenSeconds: 180,
              ),
              StudentResult(
                attemptId: 2,
                assessmentId: 2,
                name: 'Test 2',
                takenAt: DateTime.utc(2026, 2, 15, 6, 0),
                levelName: 'Level 1',
                score: 45,
                outOf: 50,
                accuracyPercent: 90,
                timeTakenSeconds: 120,
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
    expect(find.text('0 min'), findsOneWidget);
    expect(find.text('10 Jan'), findsOneWidget);
    expect(find.text('15 Feb'), findsOneWidget);
    expect(find.text('Correct answers (%)'), findsOneWidget);
    expect(find.text('Time taken (min)'), findsOneWidget);
  });

  testWidgets('AsyncLoadView shows loading message and slow retry state', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AsyncLoadView(
            running: true,
            error: null,
            retryKey: const Key('test-retry'),
            loadingMessage: 'Loading plan and payments...',
            onRetry: () => retried = true,
          ),
        ),
      ),
    );
    expect(find.text('Loading plan and payments...'), findsOneWidget);
    expect(find.byKey(const Key('test-retry')), findsNothing);

    await tester.pump(const Duration(seconds: 5));
    expect(find.byKey(const Key('async-load-slow')), findsOneWidget);
    expect(find.byKey(const Key('test-retry')), findsOneWidget);

    await tester.tap(find.byKey(const Key('test-retry')));
    expect(retried, isTrue);
  });
}
