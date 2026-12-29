// AOS26: widget tests for the exam day list on a competition's page (AD-36),
// run against the fake API client (seam 2).

import 'package:aos_academy_app/domain/models/competition.dart';
import 'package:aos_academy_app/domain/models/exam_day.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openSpringCup(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Competitions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-1')));
    await tester.pumpAndSettle();
  }

  ExamDay day(ExamDayStatus anitha, String words) => ExamDay(
        slots: [
          ExamDaySlot(
            label: '09:00–10:00',
            open: true,
            students: [
              const ExamDayStudent(
                studentId: 11,
                name: 'Anu',
                status: ExamDayStatus.handedIn,
                statusWords: 'Handed in',
                parentPhone: '9876500001',
              ),
              ExamDayStudent(
                studentId: 13,
                name: 'Anitha',
                status: anitha,
                statusWords: words,
                parentPhone: '98765 43210',
              ),
            ],
          ),
        ],
      );

  testWidgets('while the exam is on: each student by slot, and Call for who has not started', (tester) async {
    services.api.competitions.first.status = CompetitionStatus.examLive;
    services.api.examDays[1] = day(ExamDayStatus.notStarted, 'Not started yet');
    await openSpringCup(tester);

    expect(find.text('09:00–10:00 · now · 1 student not started'), findsOneWidget);
    expect(find.text('Handed in'), findsOneWidget);
    expect(find.byKey(const Key('exam-day-call-11')), findsNothing, reason: 'Anu is done');
    await tester.tap(find.byKey(const Key('exam-day-call-13')));
    await tester.pumpAndSettle();
    expect(services.links.opened.last, Uri(scheme: 'tel', path: '9876543210'));

    services.api.examDays[1] = day(ExamDayStatus.taking, 'Taking it now');
    await tester.tap(find.byKey(const Key('exam-day-refresh')));
    await tester.pumpAndSettle();
    expect(find.text('Taking it now'), findsOneWidget);
    expect(find.byKey(const Key('exam-day-call-13')), findsNothing);
  });

  testWidgets('before the exam there is no list', (tester) async {
    await openSpringCup(tester);
    expect(find.byKey(const Key('competition-facts')), findsOneWidget);
    expect(find.byKey(const Key('exam-day')), findsNothing);
  });
}
