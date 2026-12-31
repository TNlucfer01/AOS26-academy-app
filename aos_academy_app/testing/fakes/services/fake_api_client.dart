// AOS26: a fake backend for tests (seam 2), speaking real JSON over a fake
// http.Client so every test runs through the real ApiClient, ApiSession, and
// every model's fromJson parser.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:aos_academy_app/data/services/api/api_client.dart';
import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/data/services/api/api_session.dart';
import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/domain/models/competition.dart';
import 'package:aos_academy_app/domain/models/exam_day.dart';
import 'package:aos_academy_app/domain/models/level.dart';
import 'package:aos_academy_app/domain/models/payment.dart';
import 'package:aos_academy_app/domain/models/student.dart';
import 'package:aos_academy_app/domain/models/student_page.dart';
import 'package:aos_academy_app/utils/dates.dart';
import 'package:http/http.dart' as http;

import '../../models/fake_academy.dart';
import '../../models/fake_assessments.dart';
import '../../models/fake_competitions.dart';
import '../../models/fake_students.dart';
import 'wire_fixtures.dart';

part 'fake_api_students.dart';
part 'fake_api_groups.dart';
part 'fake_api_auth.dart';
part 'fake_api_competitions.dart';
part 'fake_api_assessments.dart';
part 'fake_api_promote.dart';
part 'fake_api_plan.dart';

const _utf8JsonHeaders = {'content-type': 'application/json; charset=utf-8'};

http.Response _jsonOk(Map<String, dynamic> body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: _utf8JsonHeaders);

http.Response _jsonError(
  int status,
  String code,
  String message, {
  String? field,
  Map<String, dynamic> details = const {},
}) =>
    http.Response(
      jsonEncode({
        'error': {
          'code': code,
          'message': message,
          'field': ?field,
          ...details,
        },
      }),
      status,
      headers: _utf8JsonHeaders,
    );

class _DispatchClient extends http.BaseClient {
  Future<http.Response> Function(http.Request request)? handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final req = request as http.Request;
    final res = await handler!(req);
    return http.StreamedResponse(
      Stream<List<int>>.value(res.bodyBytes),
      res.statusCode,
      headers: res.headers,
      request: request,
    );
  }
}

abstract class _FakeApiBase extends ApiClient {
  _FakeApiBase({
    required _DispatchClient transport,
    List<FakeAcademy>? academies,
    List<FakeStudent>? students,
    List<FakeCompetition>? competitions,
    List<FakeRegistration>? registrations,
    List<FakeCompetitionResult>? competitionResults,
    List<FakeAssessment>? assessments,
    this.markitechWhatsapp = '+91 98765 43210',
  })  : _transport = transport,
        assessments = assessments ?? defaultFakeAssessments(),
        academies = academies ?? defaultFakeAcademies(),
        students = students ?? defaultFakeStudents(),
        competitions = competitions ?? defaultFakeCompetitions(),
        registrations = registrations ?? defaultFakeRegistrations(),
        competitionResults = competitionResults ?? defaultFakeCompetitionResults(),
        super(baseUrl: 'https://fake.test', session: ApiSession(), client: transport);

  final _DispatchClient _transport;

  /// Refusals a test scripts, by call ("POST /students"). The server owns the
  /// rules for when a call is refused; a fake only gives the scripted answer.
  final Map<String, ({int status, String code, String message, String? field, Map<String, dynamic> details})>
      _refusals = {};

  /// From now on [call] answers with this refusal.
  void refuse(
    String call, {
    required String code,
    required String message,
    int status = 409,
    String? field,
    Map<String, dynamic> details = const {},
  }) =>
      _refusals[call] = (status: status, code: code, message: message, field: field, details: details);

  /// Scripts the ended-plan refusal: [words] is what can't be done, as in
  /// "add students".
  void refusePlanEnded(String call, String words) => refuse(
        call,
        code: ApiErrorCodes.notActive,
        message: "Your plan has ended, so you can't $words. Renew your plan to keep going.",
        details: const {
          'offers': ['renew'],
        },
      );

  /// Scripts a server with no Razorpay keys.
  void refuseNoRazorpay(String call) =>
      refuse(call, status: 503, code: ApiErrorCodes.razorpayNotSetUp, message: 'Online payment is not set up.');

  /// Takes back a scripted refusal: [call] is answered normally again.
  void allow(String call) => _refusals.remove(call);

  final List<FakeAcademy> academies;

  /// Every academy's students; each call only sees the signed-in academy's.
  final List<FakeStudent> students;
  final String? markitechWhatsapp;

  /// Every academy's assessments (#16 onward).
  final List<FakeAssessment> assessments;

  /// Each level's usual mix and the types its bank has.
  List<LevelMix> levelMixes = fakeLevelMixes();

  /// Every competition, and every academy's entries (#13 onward).
  final List<FakeCompetition> competitions;
  final List<FakeRegistration> registrations;
  final List<FakeCompetitionResult> competitionResults;

  /// Set to make every call fail as if the phone had no internet.
  bool offline = false;

  /// False plays an older server that sends no Assessments chip counts (#137).
  bool sendAssessmentCounts = true;

  /// The server sends each renewal choice's startsAt and endsAt (server #133);
  /// false plays an older server that sends neither.
  bool sendRenewDates = true;

  /// External or relative files served by the fake HTTP transport (e.g. logo URLs).
  final Map<String, List<int>> hostedFiles = {};

  /// Holds back the next answer to a call ("GET /home") until the test completes it.
  final Map<String, Completer<void>> _held = {};
  Completer<void> hold(String call) => _held[call] = Completer<void>();

  /// Tokens handed out (token -> academy id), and the ones the server ended.
  final Map<String, int> _tokens = {};
  final Set<String> ended = {};
  int loginCalls = 0;

  FakeAcademy? _byEmail(String email) {
    for (final a in academies) {
      if (a.email.toLowerCase() == email.toLowerCase()) return a;
    }
    return null;
  }

  /// Resolves the bearer token on an incoming request to its academy.
  FakeAcademy? _authenticate(http.Request request) {
    final header = request.headers['Authorization'];
    if (header == null || !header.startsWith('Bearer ')) return null;
    final token = header.substring('Bearer '.length);
    final id = _tokens[token];
    if (id == null || ended.contains(token)) return null;
    return academies.firstWhere((a) => a.id == id);
  }
}

class FakeApiClient extends _FakeApiBase with _FakeAuth, _FakeStudents, _FakeGroups, _FakeCompetitions, _FakeAssessments, _FakePromote, _FakePlan {
  FakeApiClient({
    super.academies,
    super.students,
    super.competitions,
    super.registrations,
    super.competitionResults,
    super.assessments,
    super.markitechWhatsapp,
  }) : super(transport: _DispatchClient()) {
    _transport.handler = (request) async {
      final answer = await _handle(request);
      final path = request.url.path.replaceFirst('/api/academy', '');
      await _held.remove('${request.method} $path')?.future;
      return lastAnswer = answer;
    };
  }

  /// The last answer as it went over the wire, for server_examples_test.dart.
  http.Response? lastAnswer;

  Future<http.Response> _handle(http.Request request) async {
    if (offline) throw const SocketException('No internet');
    if (request.method == 'GET') {
      final bytes = hostedFiles[request.url.toString()] ?? hostedFiles[request.url.path];
      if (bytes != null) return http.Response.bytes(bytes, 200);
    }
    final rawPath = request.url.path;
    final path = rawPath.startsWith('/api/academy') ? rawPath.substring('/api/academy'.length) : rawPath;
    final method = request.method;
    final body = request.body.isEmpty ? const <String, dynamic>{} : jsonDecode(request.body) as Map<String, dynamic>;
    final query = request.url.queryParameters;

    final publicResponse = _routePublicAuth(method, path, body);
    if (publicResponse != null) return publicResponse;

    final academy = _authenticate(request);
    if (academy == null) {
      return _jsonError(
        401,
        ApiErrorCodes.sessionExpired,
        'Your session has ended. Please log in again.',
      );
    }

    if (_refusals['$method $path'] case final r?) {
      return _jsonError(r.status, r.code, r.message, field: r.field, details: r.details);
    }

    final login = request.headers['Authorization']!.substring('Bearer '.length);
    return _routeAuth(method, path, body, academy, login) ??
        _routeStudents(method, path, query, body, academy) ??
        _routeGroups(method, path, body, academy) ??
        _routeCompetitions(method, path, body, academy) ??
        _routeAssessments(method, path, body, academy) ??
        _routePromote(method, path, query, body, academy) ??
        _routePlan(method, path, body, academy) ??
        _jsonError(404, ApiErrorCodes.notFound, 'No route for $method $path.');
  }
}
