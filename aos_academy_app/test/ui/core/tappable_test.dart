// AOS26: tiles and rows that open what they show.

import 'package:aos_academy_app/ui/attempt_review/widgets/attempt_review_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openTabNamed(WidgetTester tester, String tab) async {
    await tester.binding.setSurfaceSize(const Size(500, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, tab));
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('student tiles open the tab or the latest test', (tester) async {
    await openTabNamed(tester, 'Students');
    await tapKey(tester, 'student-11');

    await tapKey(tester, 'student-tile-avg');
    expect(find.byKey(const Key('growth-graph')), findsOneWidget);
    await tapKey(tester, 'student-tile-tests');
    expect(find.byKey(const Key('student-tests')), findsOneWidget);
    await tapKey(tester, 'student-tile-last');
    expect(find.byType(AttemptReviewScreen), findsOneWidget);
  });

  testWidgets('the phone number offers a call or WhatsApp', (tester) async {
    await openTabNamed(tester, 'Students');
    await tapKey(tester, 'student-11');

    await tapKey(tester, 'student-phone');
    await tapKey(tester, 'contact-call');
    expect(services.links.opened.last, Uri(scheme: 'tel', path: '9876543210'));

    await tapKey(tester, 'student-phone');
    await tapKey(tester, 'contact-whatsapp');
    expect(services.links.opened.last, Uri.parse('https://wa.me/919876543210'));
  });

  testWidgets('results tiles list who took it and open the best attempt', (tester) async {
    await openTabNamed(tester, 'Assessments');
    await tapKey(tester, 'assessment-10');

    await tapKey(tester, 'results-tile-best');
    expect(find.byType(AttemptReviewScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tapKey(tester, 'results-tile-took');
    expect(find.byKey(const Key('list-sheet')), findsOneWidget);
    expect(find.byKey(const Key('took-11')), findsOneWidget);
  });
}
