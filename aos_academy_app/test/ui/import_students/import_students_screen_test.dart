// AOS26: widget tests for Import from Excel (#199) and its logins (#200), run
// against the fake API client (seam 2).

import 'dart:typed_data';

import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/domain/models/student_import.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  Future<void> openImport(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Students'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'students-add');
    await tapKey(tester, 'add-import');
  }

  int waiting() => services.api.students.where((s) => s.student.id >= 100 && s.student.waitingApproval).length;

  testWidgets('the sample file is saved on the phone, without leaving the app', (tester) async {
    services.api.hostedFiles['/api/public/student-import-template.xlsx'] = Uint8List.fromList([80, 75]);
    await openImport(tester);
    await tapKey(tester, 'import-template');
    expect(services.savedFiles.saved['student-import-template.xlsx'], [80, 75]);
    expect(find.text('Sample file saved in Downloads.'), findsOneWidget);
    expect(services.links.opened, isEmpty);
  });

  testWidgets('a sample file that could not be saved says so; going back says nothing', (tester) async {
    services.api.hostedFiles['/api/public/student-import-template.xlsx'] = Uint8List.fromList([80, 75]);
    services.savedFiles.goesBack = true;
    await openImport(tester);
    await tapKey(tester, 'import-template');
    expect(find.textContaining('Sample file saved'), findsNothing);

    services.savedFiles.failure = Exception('full');
    await tapKey(tester, 'import-template');
    expect(find.textContaining("The sample file couldn't be saved."), findsOneWidget);
  });

  testWidgets('a sample file the server does not have says so', (tester) async {
    await openImport(tester);
    await tapKey(tester, 'import-template');
    expect(find.textContaining("The sample file didn't download."), findsOneWidget);
    expect(services.savedFiles.saved, isEmpty);
  });

  testWidgets('Add and send logins: the students are in the list, approved', (tester) async {
    await openImport(tester);
    await tapKey(tester, 'import-choose');
    expect(find.text('students.xlsx'), findsOneWidget);
    expect(find.text('Add 2 and send logins'), findsOneWidget);
    expect(services.api.students.where((s) => s.student.id >= 100), isEmpty, reason: 'a check saves nothing');

    await tapKey(tester, 'import-add-logins');
    expect(find.text('2 students are approved and have a login.'), findsOneWidget);
    expect(services.api.approveCalls, hasLength(1));
    expect(waiting(), 0);

    await tapKey(tester, 'send-logins-close');
    expect(find.text('Divya'), findsOneWidget, reason: 'back on Students, reloaded');
    expect(find.text('Hari'), findsOneWidget);
  });

  testWidgets('Save for later: waiting approval, no login made', (tester) async {
    await openImport(tester);
    await tapKey(tester, 'import-choose');
    await tapKey(tester, 'import-add-later');
    expect(find.text('2 students are saved and waiting approval.'), findsOneWidget);
    expect(services.api.approveCalls, isEmpty);
    expect(waiting(), 2);
    await tapKey(tester, 'import-done');
    expect(find.byKey(const Key('students-add')), findsOneWidget);
  });

  testWidgets('rows left out show their row number and reasons, before and after adding', (tester) async {
    services.api
      ..importToFix = [
        (row: 4, name: 'Gita', reasons: ['Parent phone: Enter a 10-digit mobile number.', 'Level is missing.']),
        (row: 6, name: '', reasons: ['Full name is missing.']),
      ]
      ..importSkipped = [(row: 5, name: 'Anu', reason: 'Already in your students.')];
    await openImport(tester);
    await tapKey(tester, 'import-choose');

    void expectLeftOut() {
      expect(find.text('2 rows to fix'), findsOneWidget);
      expect(find.text('Row 4 · Gita'), findsOneWidget);
      expect(find.text('Level is missing.'), findsOneWidget);
      expect(find.text('Row 6'), findsOneWidget);
      expect(find.text('Row 5 · Anu'), findsOneWidget);
      expect(find.text('Already in your students.'), findsOneWidget);
    }

    expectLeftOut();
    await tapKey(tester, 'import-add-later');
    expect(find.byKey(const Key('import-saved')), findsOneWidget);
    expectLeftOut();
  });

  testWidgets('a file with no new student offers nothing to add', (tester) async {
    services.api
      ..importRows = []
      ..importSkipped = [(row: 2, name: 'Anu', reason: 'Already in your students.')];
    await openImport(tester);
    await tapKey(tester, 'import-choose');
    expect(find.byKey(const Key('import-none')), findsOneWidget);
    expect(find.byKey(const Key('import-add-logins')), findsNothing);
    expect(find.byKey(const Key('import-choose-another')), findsOneWidget);
  });

  testWidgets('too few student places: the ways out, then the same file again', (tester) async {
    services.api.importRefusal = (
      code: ApiErrorCodes.studentLimit,
      message: 'This file adds 2 students and you have 1 student place left.',
      offers: const ['buy_addon', 'change_package'],
    );
    await openImport(tester);
    await tapKey(tester, 'import-choose');
    expect(find.textContaining('you have 1 student place left'), findsOneWidget);
    expect(find.byKey(const Key('offer-buy_addon')), findsOneWidget);
    expect(find.byKey(const Key('import-add-logins')), findsNothing);

    services.api.importRefusal = null; // an add-on was bought
    await tapKey(tester, 'import-check-again');
    expect(find.byKey(const Key('import-add-logins')), findsOneWidget);
    expect(services.api.importFiles, hasLength(2));
  });

  testWidgets('refused while adding: the reason with Renew, and nothing added', (tester) async {
    services.api.refusePlanEnded('POST /students/import', 'add students');
    await openImport(tester);
    await tapKey(tester, 'import-choose');
    await tapKey(tester, 'import-add-logins');
    expect(find.textContaining("Your plan has ended, so you can't add students."), findsOneWidget);
    expect(find.byKey(const Key('offer-renew')), findsOneWidget);
    expect(services.api.approveCalls, isEmpty);
  });

  testWidgets("a file the server can't read: its reason, and Try again", (tester) async {
    services.api.refuse(
      'POST /students/import/check',
      status: 400,
      code: 'NOT_EXCEL',
      message: "This isn't an Excel .xlsx file.",
      field: 'file',
    );
    await openImport(tester);
    await tapKey(tester, 'import-choose');
    expect(find.text("This isn't an Excel .xlsx file."), findsOneWidget);

    services.api.allow('POST /students/import/check');
    await tapKey(tester, 'import-retry');
    expect(find.byKey(const Key('import-add-logins')), findsOneWidget);
  });

  testWidgets('a file over 1 MB is not sent', (tester) async {
    services.files.next = (name: 'big.xlsx', bytes: Uint8List(maxImportBytes + 1));
    await openImport(tester);
    await tapKey(tester, 'import-choose');
    expect(find.text('Choose a file smaller than 1 MB.'), findsOneWidget);
    expect(services.api.importFiles, isEmpty);
  });

  testWidgets('going back without choosing a file changes nothing', (tester) async {
    services.files.next = null;
    await openImport(tester);
    await tapKey(tester, 'import-choose');
    expect(find.byKey(const Key('import-choose')), findsOneWidget);
    expect(find.byKey(const Key('import-error')), findsNothing);
  });

  testWidgets('an academy with no students can start from a file', (tester) async {
    services.api.students.clear();
    await tester.binding.setSurfaceSize(const Size(400, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Students'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'students-empty-import');
    expect(find.widgetWithText(AppBar, 'Import from Excel'), findsOneWidget);
  });
}
