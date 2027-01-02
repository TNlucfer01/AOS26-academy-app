// AOS26: the answers of the real server, saved as examples. The app must read
// them all, and the fake server of the other tests must answer like them.
//
// testing/server_examples.json is a copy of academy-app-examples.json in the server
// repo (back/src/__tests__/), where a test checks it against the real server.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aos_academy_app/data/services/api/api_client.dart';
import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/domain/models/attempt_review.dart';
import 'package:aos_academy_app/domain/models/exam_day.dart';
import 'package:aos_academy_app/domain/models/home_today.dart';
import 'package:aos_academy_app/domain/models/login_channel.dart';
import 'package:aos_academy_app/domain/models/promote.dart';
import 'package:aos_academy_app/domain/models/student.dart';
import 'package:aos_academy_app/domain/models/student_page.dart';
import 'package:aos_academy_app/domain/models/student_sums.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../../testing/fakes/services/fake_api_client.dart';
import '../../../../testing/fakes/services/wire_fixtures.dart';
import '../../../../testing/models/fake_academy.dart';
import '../../../../testing/models/fake_assessments.dart';
import '../../../../testing/models/fake_home_activity.dart';

typedef _Json = Map<String, dynamic>;

const _kavin = NewStudent(
  name: 'Kavin',
  fatherName: 'Kumar',
  motherName: 'Lata',
  parentPhone: '9876500001',
  whatsapp: '9876500001',
  email: 'kavin@test.local',
  level: 1,
);

final _excel = Uint8List.fromList(const [80, 75, 3, 4]);

final _draft = AssessmentDraft(
  name: 'Weekly 14',
  timeLimitMinutes: 10,
  endsAt: DateTime.utc(2027, 1, 20, 14, 30),
  studentIds: const [11, 13],
  countsByLevel: const {2: QuestionCounts(addSub: 1)},
);

/// The call that gets each example, with ids the fake server knows.
final _calls = <String, Future<Result<Object?>> Function(ApiClient api)>{
  'students: add, not approved': (api) => api.addStudent(_kavin, approve: false),
  'students: approve': (api) => api.approveStudent(12),
  'students: list': (api) => api.getStudents(const StudentFilter()),
  'students: change details': (api) => api.updateStudent(11, _kavin),
  'students: send the login again': (api) => api.sendLoginAgain(11, const {LoginChannel.whatsapp}),
  'students: archive': (api) => api.archiveStudent(11),
  'students: unarchive': (api) => api.unarchiveStudent(11),
  'students: change level': (api) => api.changeLevel([11], toLevel: 3, reason: 'Joined late'),
  'students: one': (api) => api.getStudent(11),
  'students: check an import, no place left': (api) => api.checkStudentImport(_excel),
  'students: check an import': (api) => api.checkStudentImport(_excel),
  'students: import': (api) => api.importStudents(_excel),
  'students: import, not Excel': (api) => api.importStudents(_excel),
  'students: approve several': (api) => api.approveStudents([12, 11]),
  'students: add, no place left': (api) => api.addStudent(_kavin, approve: false),
  'students: delete, has history': (api) => api.deleteStudent(11, confirmName: 'Anu'),
  'messages: sent': (api) => api.getFamilyMessages(),
  'competitions: move several slots': (api) => api.moveSlots(1, [2], 11),
  'home: today': (api) => api.getHomeToday(),
  'competitions: exam day': (api) => api.getExamDay(1),
  'groups: add': (api) => api.saveGroup(null, name: 'Morning', added: [11], removed: []),
  'groups: change': (api) => api.saveGroup(1, name: 'Evening 6 pm', added: [13], removed: [11]),
  'groups: move a student': (api) => api.moveStudentToGroup(13, 1),
  'groups: list': (api) => api.getGroups(),
  'groups: one': (api) => api.getGroup(1),
  'groups: delete': (api) => api.deleteGroup(1),
  'students: kinds of sums': (api) => api.getStudentSums(11),
  'announcements: send': (api) => api.sendAnnouncement('No class on Friday.'),
  'students: delete': (api) => api.deleteStudent(12, confirmName: 'Divya'),
  'login: wrong password': (api) => api.login(email: 'sri@abacus.test', password: 'wrong'),
  'login: locked': (api) => api.login(email: 'sri@abacus.test', password: 'right password'),
  'login: paused': (api) => api.login(email: 'sri@abacus.test', password: 'right password'),
  'login': (api) => api.login(email: 'sri@abacus.test', password: 'right password'),
  'login: forgot password': (api) => api.requestPasswordReset(email: 'sri@abacus.test'),
  'login: change password': (api) =>
      api.changePassword(currentPassword: 'right password', newPassword: 'second password'),
  'me': (api) => api.getMe(),
  'profile': (api) => api.getProfile(),
  'phone: register': (api) => api.registerPhone('a phone'),
  'profile: logo': (api) => api.getLogo(),
  'home': (api) => api.getHome(),
  'home: activity': (api) => api.getHomeActivity(),
  'assessments: form': (api) => api.getAssessmentForm(),
  'assessments: save a draft': (api) => api.createAssessmentDraft(_draft),
  'assessments: change a draft': (api) => api.updateAssessmentDraft(8, _draft),
  'assessments: send, short of credits': (api) => api.sendAssessment(8),
  'assessments: send': (api) => api.sendAssessment(8),
  'assessments: add students': (api) => api.addAssessmentStudents(10, [12]),
  'assessments: remove a student': (api) => api.removeAssessmentStudent(10, 13),
  'assessments: one': (api) => api.getAssessment(10),
  'assessments: remind': (api) => api.remindNotTaken(10),
  'assessments: move the end time': (api) => api.moveEndTime(10, DateTime.utc(2027, 1, 21)),
  'assessments: list': (api) => api.getAssessments(),
  'assessments: results': (api) => api.getAssessmentResults(10),
  'assessments: an attempt': (api) => api.getAttemptReview(5),
  'assessments: close': (api) => api.closeAssessment(10),
  'promote: list': (api) => api.getPromoteList(const PromoteFilter()),
  'promote': (api) => api.promote({11: 1}, reason: 'Term 1'),
  'promote: moved since': (api) => api.promote({11: 1}, reason: 'Term 1'),
  'plan ended: promote': (api) => api.promote({11: 1}, reason: 'Term 1'),
  'competitions: list': (api) => api.getCompetitions(),
  'competitions: register, seats full': (api) => api.registerStudents(1, [(studentId: 13, slot: 9)]),
  'competitions: register': (api) => api.registerStudents(1, [(studentId: 13, slot: 9)]),
  'competitions: students to register': (api) => api.getStudentsToRegister(1),
  'competitions: entries': (api) => api.getCompetitionEntries(1),
  'competitions: move the slot': (api) => api.moveSlot(1, 2, 11),
  'competitions: withdraw': (api) => api.withdrawEntry(1, 2),
  'competitions: pay': (api) => api.payEntries(1, [2]),
  'competitions: results': (api) => api.getCompetitionResults(3),
  'payments: waiting': (api) => api.getPayment(500),
  'payments: receipt': (api) => api.getReceiptUrl(41),
  'plan': (api) => api.getPlan(),
  'plan: renew quote': (api) => api.getRenewQuote(),
  'plan: renew, the price changed': (api) => api.renew(months: 1, expectedAmountPaise: 1),
  'plan: renew, another payment waiting': (api) => api.renew(months: 1, expectedAmountPaise: 118000),
  'plan: renew': (api) => api.renew(months: 1, expectedAmountPaise: 118000),
  'plan: packages': (api) => api.getPackageChoices(),
  'plan: change package': (api) => api.changePackage(packageId: 3, expectedAmountPaise: 118000),
  'plan: add-ons': (api) => api.getAddons(),
  'plan: buy an add-on': (api) => api.buyAddon(addonId: 1, expectedAmountPaise: 59000),
};

final _today = HomeToday(
  studentsToCheckTotal: 1,
  studentsToCheck: const [StudentToCheck(id: 11, name: 'Anu', reasonWords: 'Missed the last 2 tests')],
  closingToday: [ClosingTest(assessmentId: 10, name: 'Weekly 16', endsAt: DateTime.utc(2027, 1, 20, 14, 30), notTaken: 1)],
  examsToday: const [
    ExamToday(competitionId: 1, name: 'City Open', slots: [(label: '10:00–11:00', students: 2)]),
  ],
);

const _examDay = ExamDay(
  slots: [
    ExamDaySlot(
      label: '10:00–11:00',
      open: true,
      students: [
        ExamDayStudent(
          studentId: 11,
          name: 'Anu',
          status: ExamDayStatus.notStarted,
          statusWords: 'Not started yet',
          parentPhone: '9876500001',
        ),
      ],
    ),
  ],
);

/// A fake server with something behind every call, signed in as academy 1.
Future<FakeApiClient> _busyFake() async {
  final api = FakeApiClient(
    academies: defaultFakeAcademies()
      ..first.activity = busyHomeActivity
      ..first.today = _today
      ..first.logoUrl = 'data:image/png;base64,iVBORw0KGgo=',
    assessments: [
      ...defaultFakeAssessments(),
      FakeAssessment(
        id: 8,
        academyId: 1,
        name: 'Weekly 14',
        endsAt: DateTime.utc(2027, 1, 20, 14, 30),
        studentIds: [11, 13],
        countsByLevel: {2: const QuestionCounts(addSub: 1)},
      ),
    ],
  );
  api.assessments.firstWhere((t) => t.id == 10).countsByLevel = {2: const QuestionCounts(addSub: 1)};
  api.students.first.levelHistory = [
    LevelChange(
      fromLevelName: 'Level 1',
      toLevelName: 'Level 2',
      note: 'Term 1',
      changedAt: DateTime.utc(2026, 12, 1),
    ),
  ];
  api.students.first.sums = const StudentSums(
    tests: 1,
    types: [SumType(typeWords: 'Add / subtract', right: 1, total: 1, percent: 100)],
  );
  api.groups.add(FakeGroup(1, 'Evening', [11], marks: {11: 80}));
  api.suggestedTestName = 'Test 1';
  api.lastRenewMonths = 1;
  api.examDays[1] = _examDay;
  api.familyMessages.add(
    FakeFamilyMessage(id: 1, academyId: 1, studentName: 'Anu', triggerWords: 'Assessment sent'),
  );
  api.attemptReviews[5] = (
    academyId: 1,
    payload: WireFixtures.attemptReview(
      const FakeAttemptReview(
        id: 5,
        academyId: 1,
        accuracyPercent: 100,
        questions: [FakeAttemptQuestion(1, 'add_sub', [1, 2], 3, 3, AttemptQuestionResult.right, 900)],
      ),
    ),
  );
  api
    ..importToFix = [
      (row: 4, name: 'Gita', reasons: ['Level is missing.']),
    ]
    ..importSkipped = [(row: 5, name: 'Divya', reason: 'The same student as row 2.')]
    // The check that is refused is answered 200, so the fake answers it too.
    ..importRefusal = (code: 'STUDENT_LIMIT', message: 'No places left.', offers: const ['buy_addon']);
  final signedIn = await api.login(email: 'sri@abacus.test', password: 'right password');
  if (signedIn case Ok(:final value)) api.session.setToken(value.token);
  await api.payEntries(1, [2]); // payment 500
  return api;
}

/// What [fake] gets wrong next to [real], the server's own answer: a key only
/// one of them has, or another kind of value. A null says nothing about the
/// kind, and a list is judged by all its rows together.
List<String> _differences(Object? real, Object? fake, String at) {
  if (real == null || fake == null) return const [];
  if (real is _Json && fake is _Json) {
    // {"2": …, "5": …}: the keys are Levels, not names.
    bool byNumber(_Json map) => map.isNotEmpty && map.keys.every((k) => int.tryParse(k) != null);
    if (byNumber(real) && byNumber(fake)) {
      return _differences([...real.values], [...fake.values], at);
    }
    return [
      for (final key in {...real.keys, ...fake.keys})
        if (!fake.containsKey(key))
          '$at.$key: the server sends it, the fake does not'
        else if (!real.containsKey(key))
          '$at.$key: only the fake sends it'
        else
          ..._differences(real[key], fake[key], '$at.$key'),
    ];
  }
  if (real is List && fake is List) {
    if (real.isEmpty) return const [];
    if (fake.isEmpty) return ['$at: the fake sends no rows, so nothing is checked'];
    return _differences(_allRows(real), _allRows(fake), '$at[]');
  }
  String kind(Object value) => switch (value) {
        num() => 'a number',
        bool() => 'true or false',
        String() => 'text',
        List() => 'a list',
        _ => 'an object',
      };
  return kind(real) == kind(fake) ? const [] : ['$at: ${kind(real)} from the server, ${kind(fake)} from the fake'];
}

/// One row with every key of [rows], and a value for it if any row has one.
Object? _allRows(List<Object?> rows) {
  if (rows.first is! _Json) return rows.first;
  final all = <String, dynamic>{};
  for (final row in rows.cast<_Json>()) {
    for (final MapEntry(:key, :value) in row.entries) {
      all[key] = switch ((all[key], value)) {
        (null, _) => value,
        (final List<Object?> a, final List<Object?> b) => [...a, ...b],
        (final kept, _) => kept,
      };
    }
  }
  return all;
}

void main() {
  final examples = jsonDecode(File('testing/server_examples.json').readAsStringSync()) as _Json;
  bool isRefusal(String name) => ((examples[name] as _Json)['body'] as _Json)['error'] != null;

  test('every example has its call', () => expect(_calls.keys.toSet(), examples.keys.toSet()));

  group('the app reads', () {
    for (final MapEntry(key: name, value: call) in _calls.entries) {
      test(name, () async {
        final {'status': int status, 'body': _Json body} = examples[name] as _Json;
        final server = MockClient(
          (_) async => http.Response(
            // 204 has no body at all.
            status == 204 ? '' : jsonEncode(body),
            status,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        );
        final result = await call(ApiClient(baseUrl: 'https://real.test', client: server));
        if (body['error'] case final _Json error) {
          final e = (result as Failure<Object?>).error as ApiException;
          expect((e.code, e.message), (error['code'], error['message']));
          expect(e.offers, error['offers'] ?? const <String>[]);
          expect(e.creditsMissing, error['missing']);
          expect(e.seatsLeft, error['seatsLeft']);
        } else {
          expect(result, isA<Ok<Object?>>());
        }
      });
    }
  });

  group('the fake server answers like it', () {
    // Refusals are scripted by each test, with api.refuse(...).
    for (final MapEntry(key: name, value: call) in _calls.entries.where((c) => !isRefusal(c.key))) {
      test(name, () async {
        final api = await _busyFake();
        final result = await call(api);
        expect(result, isA<Ok<Object?>>());
        final answer = api.lastAnswer!;
        final example = examples[name] as _Json;
        expect(_differences(example['body'], answer.body.isEmpty ? const <String, dynamic>{} : jsonDecode(answer.body), name), isEmpty);
      });
    }
  });
}
