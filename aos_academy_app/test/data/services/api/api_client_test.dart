// AOS26: the real HTTP client turns the backend's answers into Results and
// ApiExceptions the screens understand.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:aos_academy_app/data/services/api/api_client.dart';
import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/data/services/api/api_session.dart';
import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const academyJson = {
  'id': 7,
  'name': 'Sri Abacus',
  'email': 'sri@abacus.test',
  'standing': 'active',
  'standingWords': 'Active',
  'planEndsAt': '2027-01-31T00:00:00.000Z',
};

ApiException failureOf(Result<Object?> result) => (result as Failure).error as ApiException;

// The slot labels hold an en dash, which needs UTF-8, as the server sends.
const _utf8Json = {'content-type': 'application/json; charset=utf-8'};

void main() {
  test('login posts JSON and returns the token and academy', () async {
    late http.Request sent;
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((req) async {
        sent = req;
        return http.Response(jsonEncode({'token': 't1', 'academy': academyJson}), 200);
      }),
    );
    final result = await api.login(email: 'sri@abacus.test', password: 'pw');
    expect(sent.url.toString(), 'https://api.test/api/academy/auth/login');
    expect(jsonDecode(sent.body), {'email': 'sri@abacus.test', 'password': 'pw'});
    final login = (result as Ok).value;
    expect(login.token, 't1');
    expect(login.academy.id, 7);
    expect(login.academy.planEndsAt, DateTime.utc(2027, 1, 31));
  });

  test('every call sends the token from ApiSession', () async {
    late http.Request sent;
    final session = ApiSession(token: 't1');
    final api = ApiClient(
      baseUrl: 'https://api.test',
      session: session,
      client: MockClient((req) async {
        sent = req;
        return http.Response(jsonEncode({'academy': academyJson}), 200);
      }),
    );
    await api.getMe();
    expect(sent.headers['Authorization'], 'Bearer t1');
  });

  test('a press tried again after no answer carries the same key, and the next press a new one', () async {
    final keys = <String?>[];
    var answers = false;
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((req) async {
        keys.add(req.headers['X-Press-Key']);
        if (!answers) throw const SocketException('no answer');
        return http.Response(jsonEncode({'sent': 3}), 201);
      }),
    );
    await api.sendAnnouncement('No class today.');
    await api.sendAnnouncement('No class tomorrow.'); // other words: another press
    answers = true;
    await api.sendAnnouncement('No class today.');
    await api.sendAnnouncement('No class today.'); // meant again, after an answer
    expect(keys, everyElement(matches(RegExp(r'^[0-9a-f]{1,8}(-[0-9a-f]{1,8}){3}$'))));
    expect(keys[2], keys[0]);
    expect(keys[1], isNot(keys[0]));
    expect(keys[3], isNot(keys[0]));
  });

  test('a lost press on something that was changed since is a new press', () async {
    final sent = <(String, String?)>[];
    var answers = true;
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((req) async {
        sent.add((req.url.path.replaceFirst('/api/academy', ''), req.headers['X-Press-Key']));
        if (!answers) throw const SocketException('no answer');
        return http.Response('{}', 200, request: req); // as the real client does
      }),
    );
    // The first press is lost, something else works, and the first is pressed again.
    Future<bool> sameKeyAfter(Future<void> Function() press, Future<void> Function() other) async {
      sent.clear();
      answers = false;
      await press();
      answers = true;
      await other();
      await press();
      return sent.first.$2 == sent.last.$2;
    }

    final (five, six) = (DateTime.utc(2027, 1, 5, 17), DateTime.utc(2027, 1, 5, 18));
    expect(await sameKeyAfter(() => api.moveEndTime(5, five), () => api.moveEndTime(5, six)), isFalse);
    expect(await sameKeyAfter(() => api.archiveStudent(12), () => api.unarchiveStudent(12)), isFalse);
    expect(await sameKeyAfter(() => api.addAssessmentStudents(5, [1]), () => api.removeAssessmentStudent(5, 1)), isFalse);
    Future<void> level(int to) => api.changeLevel([1], toLevel: to, reason: 'Exam');
    expect(await sameKeyAfter(() => level(3), () => level(4)), isFalse);

    // Another student or test says nothing about this one, and a new thing is never made twice.
    expect(await sameKeyAfter(() => api.archiveStudent(12), () => api.unarchiveStudent(13)), isTrue);
    expect(await sameKeyAfter(() => api.sendAssessment(5), () => api.closeAssessment(6)), isTrue);
    expect(await sameKeyAfter(() => api.sendAnnouncement('A'), () => api.sendAnnouncement('B')), isTrue);
  });

  test('an error answer becomes an ApiException with its extra facts', () async {
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'error': {
              'code': 'LOGIN_PAUSED',
              'message': 'Markitech has paused this login.',
              'field': null,
              'reason': 'Fees not received',
              'markitechWhatsapp': '+919876543210',
            },
          }),
          403,
        ),
      ),
    );
    final error = failureOf(await api.login(email: 'a', password: 'b'));
    expect(error.status, 403);
    expect(error.code, ApiErrorCodes.paused);
    expect(error.details, {'reason': 'Fees not received', 'markitechWhatsapp': '+919876543210'});
  });

  test('a session the server has ended is reported as logged out and notifies ApiSession', () async {
    var endedCount = 0;
    final session = ApiSession(token: 't1')..addEndedListener(() => endedCount += 1);
    final api = ApiClient(
      baseUrl: 'https://api.test',
      session: session,
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'error': {'code': 'SESSION_EXPIRED', 'message': 'Your session has ended. Please log in again.'},
          }),
          401,
        ),
      ),
    );
    expect(failureOf(await api.getMe()).isLoggedOut, isTrue);
    expect(endedCount, 1);
  });

  test('a late refusal of the old token does not end the login that replaced it', () async {
    var endedCount = 0;
    final session = ApiSession(token: 'old')..addEndedListener(() => endedCount += 1);
    final answer = Completer<http.Response>();
    final api = ApiClient(baseUrl: 'https://api.test', session: session, client: MockClient((_) => answer.future));
    final call = api.getHome();
    session.setToken('new'); // Change password gave this phone a fresh token
    answer.complete(http.Response(jsonEncode({'error': {'code': 'SESSION_EXPIRED', 'message': 'Ended.'}}), 401));
    expect(failureOf(await call).isLoggedOut, isTrue);
    expect(endedCount, 0);
  });

  test("an error that isn't in our format is a failure, not a crash", () async {
    for (final body in ['["busy"]', '"busy"', '{"error": "busy"}', '<html>busy</html>']) {
      final api = ApiClient(baseUrl: 'https://api.test', client: MockClient((_) async => http.Response(body, 502)));
      expect(failureOf(await api.getMe()).code, ApiErrorCodes.serverError, reason: body);
    }
  });

  test('a refused secure connection (hotel Wi-Fi) becomes the offline error', () async {
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((_) async => throw const HandshakeException('bad certificate')),
    );
    expect(failureOf(await api.getMe()).code, ApiErrorCodes.offline);
  });

  test('no connection becomes the offline error', () async {
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((_) async => throw http.ClientException('no network')),
    );
    expect(failureOf(await api.getMe()).code, ApiErrorCodes.offline);
  });

  test('an answer the app cannot read is a failure, not a crash', () async {
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((_) async => http.Response(jsonEncode({'nothing': true}), 200)),
    );
    expect(failureOf(await api.getMe()).code, 'BAD_ANSWER');
  });

  test('change level posts the students, the level and the reason (#12)', () async {
    late http.Request sent;
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((req) async {
        sent = req;
        return http.Response(jsonEncode({'changed': 2, 'toLevel': 3, 'toLevelName': 'Level 3'}), 200);
      }),
    );
    final result = await api.changeLevel([11, 13], toLevel: 3, reason: 'Passed');
    expect(sent.method, 'POST');
    expect(sent.url.toString(), 'https://api.test/api/academy/students/level');
    expect(jsonDecode(sent.body), {
      'studentIds': [11, 13],
      'toLevel': 3,
      'reason': 'Passed',
    });
    expect((result as Ok).value, 2);
  });

  test('competitions and my registrations read the academy routes (#13)', () async {
    final asked = <String>[];
    final competition = {
      'id': 1,
      'name': 'Spring Cup',
      'examOpensAt': '2027-01-20T03:30:00.000Z',
      'slots': [
        {'hour': 9, 'label': '09:00–10:00'},
      ],
      'feePerStudentPaise': 15000,
      'seats': 10,
      'seatsLeft': 7,
      'status': 'registration_open',
      'statusWords': 'Registration open',
      'canRegister': true,
      'myCount': 2,
      'myPaidCount': 1,
    };
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((req) async {
        asked.add(req.url.path);
        if (req.url.path.endsWith('/registrations')) {
          return http.Response(
            jsonEncode({
              'competition': competition,
              'registrations': [
                {
                  'id': 5,
                  'studentId': 11,
                  'studentName': 'Anu',
                  'rollNo': 'R-11',
                  'levelName': 'Level 1',
                  'slot': 9,
                  'slotLabel': '09:00–10:00',
                  'paid': false,
                  'paidWords': 'Not paid',
                },
              ],
              'unpaidNote': 'Unpaid students are removed when the first exam starts.',
            }),
            200,
            headers: _utf8Json,
          );
        }
        return http.Response(jsonEncode({'competitions': [competition]}), 200, headers: _utf8Json);
      }),
    );
    final list = (await api.getCompetitions() as Ok).value;
    expect(list.single.myUnpaidCount, 1);
    expect(list.single.slots.single.label, '09:00–10:00');
    final entries = (await api.getCompetitionEntries(1) as Ok).value;
    expect(entries.registrations.single.paidWords, 'Not paid');
    expect(entries.unpaidNote, isNotNull);
    expect(asked, ['/api/academy/competitions', '/api/academy/competitions/1/registrations']);
  });

  test('register posts every student with their slot (#14)', () async {
    late http.Request sent;
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((req) async {
        sent = req;
        return http.Response(
          jsonEncode({
            'registrations': [
              {'id': 7, 'paid': false},
              {'id': 8, 'paid': false},
            ],
            'count': 2,
            'free': false,
            'totalPaise': 30000,
            'unpaidNote': 'Unpaid students are removed when the first exam starts.',
          }),
          201,
        );
      }),
    );
    final result = await api.registerStudents(1, [(studentId: 14, slot: 11), (studentId: 15, slot: 15)]);
    expect(sent.url.path, '/api/academy/competitions/1/registrations');
    expect(jsonDecode(sent.body), {
      'registrations': [
        {'studentId': 14, 'slot': 11},
        {'studentId': 15, 'slot': 15},
      ],
    });
    final saved = (result as Ok).value;
    expect(saved.registrationIds, [7, 8]);
    expect(saved.totalPaise, 30000);
  });

  test('seats running out carries how many are left (#14)', () async {
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((req) async => http.Response(
            jsonEncode({
              'error': {'code': 'SEATS_FULL', 'message': 'Only 1 seat left.', 'field': null, 'seatsLeft': 1},
            }),
            409,
          )),
    );
    final error = failureOf(await api.registerStudents(1, [(studentId: 14, slot: 9)]));
    expect(error.code, ApiErrorCodes.seatsFull);
    expect(error.seatsLeft, 1);
  });

  test('pay, move slot, withdraw and the payment check use the academy routes (#15)', () async {
    final sent = <String>[];
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((req) async {
        sent.add('${req.method} ${req.url.path}${req.body.isEmpty ? '' : ' ${req.body}'}');
        if (req.url.path.endsWith('/pay')) {
          return http.Response(jsonEncode({'paymentId': 9, 'url': 'https://rzp.io/i/x', 'amountPaise': 15000}), 200);
        }
        if (req.url.path.startsWith('/api/academy/payments/')) {
          return http.Response(
            jsonEncode({
              'payment': {
                'id': 9,
                'amountPaise': 15000,
                'competitionId': 1,
                'state': 'waiting',
                'stateWords': 'Waiting for payment',
                'done': false,
              },
            }),
            200,
          );
        }
        if (req.method == 'DELETE') return http.Response('', 204);
        return http.Response(jsonEncode({'ok': true, 'slot': 14}), 200);
      }),
    );
    final link = (await api.payEntries(1, [2, 3]) as Ok).value;
    expect(link.url.toString(), 'https://rzp.io/i/x');
    expect(await api.moveSlot(1, 2, 14), isA<Ok<void>>());
    expect(await api.withdrawEntry(1, 2), isA<Ok<void>>());
    final payment = (await api.getPayment(9) as Ok).value;
    expect(payment.done, isFalse);
    expect(sent, [
      'POST /api/academy/competitions/1/pay {"registrationIds":[2,3],"inApp":true}',
      'PUT /api/academy/competitions/1/registrations/2 {"slot":14}',
      'DELETE /api/academy/competitions/1/registrations/2',
      'GET /api/academy/payments/9',
    ]);
  });

  test('a page that is not ours never counts as done, Delete student included', () async {
    for (final body in ['<html>Wi-Fi login</html>', '', '[]']) {
      final api = ApiClient(baseUrl: 'https://api.test', client: MockClient((_) async => http.Response(body, 200)));
      expect(await api.deleteStudent(4, confirmName: 'Anu'), isA<Failure<void>>(), reason: body);
      expect(await api.withdrawEntry(1, 2), isA<Failure<void>>(), reason: body);
    }
  });

  test('send reads the hold, and short credits carry the numbers (#17)', () async {
    var short = false;
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((req) async {
        expect(req.url.path, '/api/academy/assessments/4/send');
        if (short) {
          return http.Response(
            jsonEncode({
              'error': {
                'code': 'CREDITS_SHORT',
                'message': 'You need 4 credits and have 3.',
                'field': null,
                'needed': 4,
                'have': 3,
                'missing': 1,
                'offers': ['remove_students', 'buy_addon'],
              },
            }),
            409,
          );
        }
        return http.Response(
          jsonEncode({
            'assessment': {'id': 4, 'name': 'Weekly 14', 'status': 'sent', 'statusWords': 'Running', 'timeLimitMinutes': 10},
            'creditsHeld': 2,
            'messages': {'sent': 3, 'failed': 0},
          }),
          200,
        );
      }),
    );
    final sent = (await api.sendAssessment(4) as Ok).value;
    expect(sent.creditsHeld, 2);
    expect(sent.assessment.running, isTrue);
    short = true;
    final error = failureOf(await api.sendAssessment(4));
    expect(error.code, ApiErrorCodes.creditsShort);
    expect([error.creditsNeeded, error.creditsHave, error.creditsMissing], [4, 3, 1]);
  });

  test('results by level and Remind (#18)', () async {
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((req) async {
        if (req.method == 'POST') {
          expect(req.url.path, '/api/academy/assessments/4/remind');
          return http.Response(jsonEncode({'reminded': 2}), 200);
        }
        expect(req.url.path, '/api/academy/assessments/4/results');
        return http.Response(
          jsonEncode({
            'assessment': {'id': 4, 'name': 'Weekly 14', 'status': 'sent', 'statusWords': 'Running', 'endsAt': null},
            'took': 1,
            'assigned': 3,
            'average': 46,
            'levels': [
              {
                'level': 2,
                'levelName': 'Level 2',
                'outOf': 50,
                'rows': [
                  {'rank': 1, 'attemptId': 701, 'studentId': 101, 'name': 'Asha K.', 'marksWords': '46/50', 'timeTakenSeconds': 492},
                ],
              },
            ],
            'notTaken': [
              {'studentId': 105, 'name': 'Ravi M.', 'levelName': 'Level 2'},
            ],
          }),
          200,
        );
      }),
    );
    final results = (await api.getAssessmentResults(4) as Ok).value;
    expect(results.levels.single.rows.single.marksWords, '46/50');
    expect(results.notTaken.single.name, 'Ravi M.');
    expect((await api.remindNotTaken(4) as Ok).value, 2);
  });

  test('Close early and Change end time post to the academy routes (#19)', () async {
    final row = {'id': 4, 'name': 'Weekly 14', 'statusWords': 'Running', 'timeLimitMinutes': 10};
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((req) async {
        expect(req.method, 'POST');
        if (req.url.path == '/api/academy/assessments/4/close') {
          return http.Response(
            jsonEncode({
              'assessment': {...row, 'status': 'closed', 'statusWords': 'Ended'},
              'creditsReturned': 2,
            }),
            200,
          );
        }
        expect(req.url.path, '/api/academy/assessments/4/end-time');
        expect(jsonDecode(req.body), {'endsAt': '2027-01-25T14:30:00.000Z'});
        return http.Response(
          jsonEncode({
            'assessment': {...row, 'status': 'sent', 'endsAt': '2027-01-25T14:30:00.000Z'},
          }),
          200,
        );
      }),
    );
    final closed = (await api.closeAssessment(4) as Ok<CloseResult>).value;
    expect([closed.assessment.status, closed.creditsReturned], [AssessmentStatus.closed, 2]);
    // An end picked in India time goes as UTC.
    final moved = (await api.moveEndTime(4, DateTime.utc(2027, 1, 25, 14, 30)) as Ok<Assessment>).value;
    expect(moved.endsAt, DateTime.utc(2027, 1, 25, 14, 30));
  });

  test('Add and remove students after Send call the academy routes (#20)', () async {
    final row = {'id': 4, 'name': 'Weekly 14', 'status': 'sent', 'statusWords': 'Running', 'timeLimitMinutes': 10};
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((req) async {
        if (req.method == 'POST') {
          expect(req.url.path, '/api/academy/assessments/4/students');
          expect(jsonDecode(req.body), {
            'studentIds': [7, 8],
          });
          return http.Response(jsonEncode({'assessment': row, 'added': 2}), 200);
        }
        expect(req.method, 'DELETE');
        expect(req.url.path, '/api/academy/assessments/4/students/7');
        return http.Response(jsonEncode({'assessment': row, 'creditsReturned': 1}), 200);
      }),
    );
    expect((await api.addAssessmentStudents(4, [7, 8]) as Ok<int>).value, 2);
    expect((await api.removeAssessmentStudent(4, 7) as Ok<int>).value, 1);
  });

  test('a student taking it now is marked started in Not taken yet (#20)', () {
    final results = AssessmentResults.fromJson({
      'assessment': {'id': 4, 'name': 'Weekly 14', 'status': 'sent', 'statusWords': 'Running'},
      'took': 0,
      'assigned': 2,
      'levels': [],
      'notTaken': [
        {'studentId': 7, 'name': 'Ravi M.', 'levelName': 'Level 2', 'started': true},
        {'studentId': 8, 'name': 'Meena R.', 'levelName': 'Level 2'},
      ],
    });
    expect([for (final n in results.notTaken) n.started], [true, false]);
  });
}
