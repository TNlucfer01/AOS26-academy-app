// AOS26: the HTTP client for the shared backend (TNlucfer01/AOS26,
// /api/academy). Every method returns a Result: the decoded answer, or an
// ApiException in the backend's error format. Widget tests swap this for
// testing/fakes/services/fake_api_client.dart (seam 2).

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../domain/models/academy.dart';
import '../../../domain/models/academy_profile.dart';
import '../../../domain/models/assessment.dart';
import '../../../domain/models/attempt_review.dart';
import '../../../domain/models/exam_day.dart';
import '../../../domain/models/home_activity.dart';
import '../../../domain/models/home_summary.dart';
import '../../../domain/models/home_today.dart';
import '../../../domain/models/login_channel.dart';
import '../../../domain/models/payment.dart';
import '../../../domain/models/plan.dart';
import '../../../domain/models/promote.dart';
import '../../../domain/models/competition.dart';
import '../../../domain/models/student.dart';
import '../../../domain/models/student_group.dart';
import '../../../domain/models/student_import.dart';
import '../../../domain/models/student_page.dart';
import '../../../domain/models/student_sums.dart';
import '../../../utils/result.dart';
import 'api_exception.dart';
import 'api_session.dart';
import 'model/login_response.dart';

class ApiClient {
  ApiClient({required this.baseUrl, ApiSession? session, http.Client? client})
      : session = session ?? ApiSession(),
        _client = client ?? http.Client();

  final String baseUrl;
  final ApiSession session;
  final http.Client _client;

  // The free Render server can take a while to wake up.
  static const _timeout = Duration(seconds: 60);

  /// POST /api/academy/auth/login
  Future<Result<LoginResponse>> login({required String email, required String password}) =>
      _post('/auth/login', {'email': email, 'password': password}, LoginResponse.fromJson);

  /// POST /api/academy/auth/forgot-password: emails a reset link. The answer
  /// is the same whether or not the email belongs to an academy.
  Future<Result<void>> requestPasswordReset({required String email}) =>
      _post('/auth/forgot-password', {'email': email}, (_) {});

  /// GET /api/academy/auth/me: the academy for the current token.
  Future<Result<Academy>> getMe() =>
      _get('/auth/me', (json) => Academy.fromJson(json['academy'] as Map<String, dynamic>));

  /// POST /api/academy/auth/change-password: returns the fresh token for this
  /// phone; every other phone is logged out (#5).
  Future<Result<String>> changePassword({required String currentPassword, required String newPassword}) =>
      _post(
        '/auth/change-password',
        {'currentPassword': currentPassword, 'newPassword': newPassword},
        (json) => json['token'] as String,
      );

  /// PUT /api/academy/phone: this phone gets the academy's Phone alerts (#186).
  Future<Result<void>> registerPhone(String token) =>
      _send(() => _client.put(_uri('/phone'), headers: _headers(), body: jsonEncode({'token': token})), (_) {});

  /// GET /api/academy/profile (#5).
  Future<Result<AcademyProfile>> getProfile() => _get('/profile', AcademyProfile.fromJson);

  /// GET /api/academy/profile/logo: the academy's logo as a data URL or image
  /// URL, or null when none is set. Kept apart from /home because it can be 200 KB.
  Future<Result<String?>> getLogo() => _get('/profile/logo', (json) => json['logoUrl'] as String?);

  /// Fetches raw bytes from an image URL (absolute http/https or relative to
  /// [baseUrl]). Returns `Ok(null)` for non-HTTP schemes or 4xx responses.
  Future<Result<Uint8List?>> fetchBytes(String url) async {
    final Uri uri;
    try {
      uri = Uri.parse(baseUrl).resolve(url);
    } on FormatException {
      return const Result.ok(null);
    }
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      return const Result.ok(null);
    }
    final http.Response res;
    try {
      res = await _client.get(uri).timeout(_timeout);
    } on IOException {
      return const Result.failure(ApiException.offline());
    } on TimeoutException {
      return const Result.failure(ApiException.offline());
    } on http.ClientException {
      return const Result.failure(ApiException.offline());
    }
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return Result.ok(res.bodyBytes);
    }
    if (res.statusCode >= 500) {
      return Result.failure(ApiException(
        status: res.statusCode,
        code: 'SERVER_ERROR',
        message: 'Something went wrong. Please try again.',
      ));
    }
    return const Result.ok(null);
  }

  /// GET /api/academy/home (#6).
  Future<Result<HomeSummary>> getHome() => _get('/home', HomeSummary.fromJson);

  /// GET /api/academy/home/activity (#7).
  Future<Result<HomeActivity>> getHomeActivity() => _get('/home/activity', HomeActivity.fromJson);

  /// GET /api/academy/home/today (AD-36).
  Future<Result<HomeToday>> getHomeToday() => _get('/home/today', HomeToday.fromJson);

  /// GET /api/academy/students with search, level and status (#8).
  Future<Result<StudentList>> getStudents(StudentFilter filter) =>
      _get('/students', StudentList.fromJson, query: filter.toQuery());

  /// POST /api/academy/students (#9). [approve] = Add and send login.
  Future<Result<SavedStudent>> addStudent(NewStudent student, {required bool approve}) =>
      _post('/students', {...student.toJson(), 'approve': approve}, SavedStudent.fromJson);

  /// POST /api/academy/students/:id/approve (#9).
  Future<Result<SavedStudent>> approveStudent(int id) => _post('/students/$id/approve', const {}, SavedStudent.fromJson);

  /// The Excel template for an import (#199). Public, so the browser can open it.
  Uri get importTemplateUrl => Uri.parse('$baseUrl/api/public/student-import-template.xlsx');

  /// POST /api/academy/students/import/check (#199): what [file] would add.
  Future<Result<ImportCheck>> checkStudentImport(Uint8List file) =>
      _post('/students/import/check', {'file': base64Encode(file)}, ImportCheck.fromJson);

  /// POST /api/academy/students/import (#199): adds the good rows, all or none.
  Future<Result<ImportResult>> importStudents(Uint8List file) =>
      _post('/students/import', {'file': base64Encode(file)}, ImportResult.fromJson);

  /// POST /api/academy/students/approve (#200): up to 5 in a call.
  Future<Result<List<ApprovedStudent>>> approveStudents(List<int> studentIds) => _post(
        '/students/approve',
        {'studentIds': studentIds},
        (json) => [for (final r in json['results'] as List<dynamic>) ApprovedStudent.fromJson(r as Map<String, dynamic>)],
      );

  /// GET /api/academy/students/:id (#10).
  Future<Result<StudentPage>> getStudent(int id) => _get('/students/$id', StudentPage.fromJson);

  /// GET /api/academy/students/:id/sums (AD-38): accuracy for each type of sum.
  Future<Result<StudentSums>> getStudentSums(int id) => _get('/students/$id/sums', StudentSums.fromJson);

  /// PUT /api/academy/students/:id (#11). The level is kept by the server.
  Future<Result<StudentDetail>> updateStudent(int id, NewStudent details) => _send(
        () => _client.put(_uri('/students/$id'), headers: _headers(), body: jsonEncode(details.toJson())),
        (json) => StudentDetail.fromJson(json['student'] as Map<String, dynamic>),
      );

  /// POST /api/academy/students/:id/login (#11): a new password, sent on
  /// [channels] (AD-35) and shown once.
  Future<Result<StudentLogin>> sendLoginAgain(int id, Set<LoginChannel> channels) => _post(
        '/students/$id/login',
        {'sendBy': [for (final c in channels) c.wire]},
        (json) => StudentLogin.fromJson(json['login'] as Map<String, dynamic>),
      );

  /// POST /api/academy/students/:id/archive (#92, AD-21). Refused (409)
  /// with the server's reason when something is in progress.
  Future<Result<StudentDetail>> archiveStudent(int id) => _post(
        '/students/$id/archive',
        const {},
        (json) => StudentDetail.fromJson(json['student'] as Map<String, dynamic>),
      );

  /// POST /api/academy/students/:id/unarchive (#92). Refused (409
  /// STUDENT_LIMIT) with the server's reason at the student limit.
  Future<Result<StudentDetail>> unarchiveStudent(int id) => _post(
        '/students/$id/unarchive',
        const {},
        (json) => StudentDetail.fromJson(json['student'] as Map<String, dynamic>),
      );

  /// DELETE /api/academy/students/:id (#11), with the name typed to confirm.
  Future<Result<void>> deleteStudent(int id, {required String confirmName}) => _send(
        () => _client.delete(_uri('/students/$id'), headers: _headers(), body: jsonEncode({'confirmName': confirmName})),
        (_) {},
      );

  /// POST /api/academy/students/level (#12): returns how many changed.
  Future<Result<int>> changeLevel(List<int> studentIds, {required int toLevel, required String reason}) => _post(
        '/students/level',
        {'studentIds': studentIds, 'toLevel': toLevel, 'reason': reason},
        (json) => (json['changed'] as num).toInt(),
      );

  /// GET /api/academy/promote (#21): students with their marks, and the tests to filter by.
  Future<Result<PromoteList>> getPromoteList(PromoteFilter filter) =>
      _get('/promote', PromoteList.fromJson, query: filter.toQuery());

  /// POST /api/academy/promote (#21): each student moves up one level.
  /// [fromLevels] maps a student id to the level the screen showed: when one
  /// has moved since, the server refuses (409 LEVEL_CHANGED).
  Future<Result<List<Promoted>>> promote(Map<int, int> fromLevels, {required String reason}) => _post(
        '/promote',
        {
          'studentIds': [...fromLevels.keys],
          'fromLevels': {for (final e in fromLevels.entries) '${e.key}': e.value},
          'reason': reason,
        },
        (json) => [for (final p in json['promoted'] as List<dynamic>) Promoted.fromJson(p as Map<String, dynamic>)],
      );

  /// GET /api/academy/promote/messages (#21): messages sent to this academy's
  /// families. The server searches student name, test name and what it was (#98),
  /// and narrows to one student when [studentId] is given (A-09), to one kind
  /// in the server's words, and to [from] (a day in India) and later. The list
  /// comes in parts: [olderThan] asks for the next one.
  Future<Result<FamilyMessagesPart>> getFamilyMessages({
    String search = '',
    int? studentId,
    String? kind,
    DateTime? from,
    int? olderThan,
  }) =>
      _get(
        '/promote/messages',
        FamilyMessagesPart.fromJson,
        query: {
          if (search.trim().isNotEmpty) 'search': search.trim(),
          if (studentId != null) 'studentId': '$studentId',
          'kind': ?kind,
          if (from != null) 'from': from.toIso8601String().substring(0, 10),
          if (olderThan != null) 'olderThan': '$olderThan',
        },
      );

  /// POST /api/academy/announcements (#140): one text to every active student's
  /// family, or only to [level]'s. Returns how many it reached.
  Future<Result<int>> sendAnnouncement(String text, {int? level}) => _post(
        '/announcements',
        {'text': text, 'level': ?level},
        (json) => (json['sent'] as num).toInt(),
      );

  /// GET /api/academy/plan (#22): the plan, credit history and payments.
  Future<Result<PlanPage>> getPlan() => _get('/plan', PlanPage.fromJson);

  /// GET /api/academy/plan/renew (#23): the Quote for 1, 3, 6 and 12 months.
  Future<Result<RenewQuote>> getRenewQuote() => _get('/plan/renew', RenewQuote.fromJson);

  /// Says this app has Razorpay's checkout; without it the server makes a link.
  static const _inApp = {'inApp': true};

  /// POST /api/academy/plan/renew (#23): opens the renewal and its payment
  /// link. [expectedAmountPaise] is the total shown; a changed price is refused.
  Future<Result<PayLink>> renew({required int months, required int expectedAmountPaise}) =>
      _post('/plan/renew', {'months': months, 'expectedAmountPaise': expectedAmountPaise, ..._inApp}, PayLink.fromJson);

  /// GET /api/academy/plan/packages (#24): packages with the Quote to change now.
  Future<Result<PackageChoices>> getPackageChoices() => _get('/plan/packages', PackageChoices.fromJson);

  /// POST /api/academy/plan/change-package (#24): applied at once when there
  /// is nothing to pay, otherwise a payment link.
  Future<Result<PackageChange>> changePackage({required int packageId, required int expectedAmountPaise}) => _post(
        '/plan/change-package',
        {'packageId': packageId, 'expectedAmountPaise': expectedAmountPaise, ..._inApp},
        PackageChange.fromJson,
      );

  /// GET /api/academy/plan/addons (#24): add-ons on offer with their price.
  Future<Result<List<AddonChoice>>> getAddons() => _get(
        '/plan/addons',
        (json) => [for (final a in json['addons'] as List<dynamic>) AddonChoice.fromJson(a as Map<String, dynamic>)],
      );

  /// POST /api/academy/plan/addons (#24): the add-on's payment link.
  Future<Result<PayLink>> buyAddon({required int addonId, required int expectedAmountPaise}) =>
      _post('/plan/addons', {'addonId': addonId, 'expectedAmountPaise': expectedAmountPaise, ..._inApp}, PayLink.fromJson);

  /// GET /api/academy/competitions (#13).
  Future<Result<List<Competition>>> getCompetitions() => _get(
        '/competitions',
        (json) => [
          for (final c in json['competitions'] as List<dynamic>) Competition.fromJson(c as Map<String, dynamic>),
        ],
      );

  /// GET /api/academy/competitions/:id/registrations (#13): this academy's only.
  Future<Result<CompetitionEntries>> getCompetitionEntries(int competitionId) =>
      _get('/competitions/$competitionId/registrations', CompetitionEntries.fromJson);

  /// GET /api/academy/groups (AD-39): the groups, and who can be in one.
  Future<Result<GroupList>> getGroups() => _get('/groups', GroupList.fromJson);

  /// GET /api/academy/groups/:id: how it is doing, and its students.
  Future<Result<GroupPage>> getGroup(int id) =>
      _get('/groups/$id', (json) => GroupPage.fromJson(json['group'] as Map<String, dynamic>));

  /// POST /api/academy/groups, or PUT /api/academy/groups/:id with an [id]: this
  /// name, and only the students who go in and out.
  Future<Result<void>> saveGroup(
    int? id, {
    required String name,
    required List<int> added,
    required List<int> removed,
  }) =>
      id == null
          ? _post('/groups', {'name': name, 'studentIds': added}, (_) {})
          : _put('/groups/$id', {'name': name, 'addStudentIds': added, 'removeStudentIds': removed}, (_) {});

  /// DELETE /api/academy/groups/:id. Its students stay.
  Future<Result<void>> deleteGroup(int id) =>
      _send(() => _client.delete(_uri('/groups/$id'), headers: _headers()), (_) {});

  /// PUT /api/academy/students/:id/group: into a group, or out of theirs (null).
  Future<Result<void>> moveStudentToGroup(int studentId, int? groupId) =>
      _put('/students/$studentId/group', {'groupId': groupId}, (_) {});

  /// GET /api/academy/competitions/:id/exam-day (AD-37): while the exam is on.
  Future<Result<ExamDay>> getExamDay(int competitionId) =>
      _get('/competitions/$competitionId/exam-day', ExamDay.fromJson);

  /// GET /api/academy/competitions/:id/results: this academy's released results.
  Future<Result<CompetitionResults>> getCompetitionResults(int competitionId) =>
      _get('/competitions/$competitionId/results', CompetitionResults.fromJson);

  /// GET /api/academy/competitions/:id/students (#14): active students, the
  /// registered ones marked.
  Future<Result<RegisterChoices>> getStudentsToRegister(int competitionId) =>
      _get('/competitions/$competitionId/students', RegisterChoices.fromJson);

  /// POST /api/academy/competitions/:id/registrations (#14): one transaction.
  Future<Result<RegisterResult>> registerStudents(int competitionId, List<EntryRequest> entries) => _post(
        '/competitions/$competitionId/registrations',
        {
          'registrations': [
            for (final e in entries) {'studentId': e.studentId, 'slot': e.slot},
          ],
        },
        RegisterResult.fromJson,
      );

  /// POST /api/academy/competitions/:id/pay (#15): one link for the chosen unpaid entries.
  Future<Result<PayLink>> payEntries(int competitionId, List<int> registrationIds) =>
      _post('/competitions/$competitionId/pay', {'registrationIds': registrationIds, ..._inApp}, PayLink.fromJson);

  /// PUT /api/academy/competitions/:id/registrations/:regId (#15).
  Future<Result<void>> moveSlot(int competitionId, int registrationId, int slot) => _send(
        () => _client.put(
          _uri('/competitions/$competitionId/registrations/$registrationId'),
          headers: _headers(),
          body: jsonEncode({'slot': slot}),
        ),
        (_) {},
      );

  /// PUT /api/academy/competitions/:id/registrations: one new exam time for many
  /// entries, all of them or none. Returns how many really moved.
  Future<Result<int>> moveSlots(int competitionId, List<int> registrationIds, int slot) => _put(
        '/competitions/$competitionId/registrations',
        {'registrationIds': registrationIds, 'slot': slot},
        (json) => (json['moved'] as num).toInt(),
      );

  /// DELETE /api/academy/competitions/:id/registrations/:regId (#15): unpaid only.
  Future<Result<void>> withdrawEntry(int competitionId, int registrationId) => _send(
        () => _client.delete(_uri('/competitions/$competitionId/registrations/$registrationId'), headers: _headers()),
        (_) {},
      );

  /// GET /api/academy/payments/:id (#15, A-17).
  Future<Result<AcademyPayment>> getPayment(int id) =>
      _get('/payments/$id', (json) => AcademyPayment.fromJson(json['payment'] as Map<String, dynamic>));

  /// GET /api/academy/payments/:id/receipt (AD-32): where the browser downloads
  /// a paid payment's receipt. The address needs no login and ends after 10 minutes.
  Future<Result<Uri>> getReceiptUrl(int id) =>
      _get('/payments/$id/receipt', (json) => Uri.parse('$baseUrl${json['path'] as String}'));

  /// GET /api/academy/assessments (#16).
  Future<Result<AssessmentList>> getAssessments() => _get('/assessments', AssessmentList.fromJson);

  /// GET /api/academy/assessments/new (#16).
  Future<Result<AssessmentForm>> getAssessmentForm() => _get('/assessments/new', AssessmentForm.fromJson);

  /// GET /api/academy/assessments/:id (#16).
  Future<Result<Assessment>> getAssessment(int id) =>
      _get('/assessments/$id', (json) => Assessment.fromJson(json['assessment'] as Map<String, dynamic>));

  /// POST /api/academy/assessments (#16): save as draft.
  Future<Result<Assessment>> createAssessmentDraft(AssessmentDraft draft) => _post(
        '/assessments',
        draft.toJson(),
        (json) => Assessment.fromJson(json['assessment'] as Map<String, dynamic>),
      );

  /// PUT /api/academy/assessments/:id (#16): change a draft.
  Future<Result<Assessment>> updateAssessmentDraft(int id, AssessmentDraft draft) => _send(
        () => _client.put(_uri('/assessments/$id'), headers: _headers(), body: jsonEncode(draft.toJson())),
        (json) => Assessment.fromJson(json['assessment'] as Map<String, dynamic>),
      );

  /// POST /api/academy/assessments/:id/send (#17).
  Future<Result<SendResult>> sendAssessment(int id) => _post('/assessments/$id/send', const {}, SendResult.fromJson);

  /// GET /api/academy/assessments/:id/results (#18).
  Future<Result<AssessmentResults>> getAssessmentResults(int id) =>
      _get('/assessments/$id/results', AssessmentResults.fromJson);

  /// POST /api/academy/assessments/:id/remind (#18): returns how many were reminded.
  Future<Result<int>> remindNotTaken(int id) =>
      _post('/assessments/$id/remind', const {}, (json) => (json['reminded'] as num).toInt());

  /// POST /api/academy/assessments/:id/close (#19): Close early.
  Future<Result<CloseResult>> closeAssessment(int id) => _post('/assessments/$id/close', const {}, CloseResult.fromJson);

  /// POST /api/academy/assessments/:id/end-time (#19): move the end time while it is running.
  Future<Result<Assessment>> moveEndTime(int id, DateTime endsAt) => _post(
        '/assessments/$id/end-time',
        {'endsAt': endsAt.toUtc().toIso8601String()},
        (json) => Assessment.fromJson(json['assessment'] as Map<String, dynamic>),
      );

  /// POST /api/academy/assessments/:id/students (#20): add students after Send. Returns how many.
  Future<Result<int>> addAssessmentStudents(int id, List<int> studentIds) => _post(
        '/assessments/$id/students',
        {'studentIds': studentIds},
        (json) => (json['added'] as num).toInt(),
      );

  /// DELETE /api/academy/assessments/:id/students/:studentId (#20): one who hasn't
  /// started. Returns the credits that came back.
  Future<Result<int>> removeAssessmentStudent(int id, int studentId) => _send(
        () => _client.delete(_uri('/assessments/$id/students/$studentId'), headers: _headers()),
        (json) => (json['creditsReturned'] as num).toInt(),
      );

  /// GET /api/academy/attempts/:id (#82): one attempt question by question.
  Future<Result<AttemptReview>> getAttemptReview(int attemptId) =>
      _get('/attempts/$attemptId', AttemptReview.fromJson);

  // ---------------------------------------------------------------------------

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$baseUrl/api/academy$path');
    return query == null || query.isEmpty ? uri : uri.replace(queryParameters: query);
  }

  Map<String, String> _headers() {
    final token = session.token;
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<Result<T>> _get<T>(String path, T Function(Map<String, dynamic>) parse, {Map<String, String>? query}) =>
      _send(() => _client.get(_uri(path, query), headers: _headers()), parse);

  /// Presses that got no answer yet, by address and words. Nobody knows whether
  /// they arrived, so trying one again sends the same key, and the server
  /// answers it with what the first try did.
  final _unanswered = <String, String>{};

  /// Something was changed, so a press on it that got no answer is over: the
  /// same words now mean a new press, not "tell me again what the first did".
  void _changed(http.BaseRequest? request) {
    if (request == null || request.method == 'GET') return;
    final thing = _thingOf(request.url.path.split('/api/academy').last);
    if (thing != null) _unanswered.removeWhere((press, _) => _thingOf(press) == thing);
  }

  /// What a call changes: one student, one assessment, or the students' Levels.
  /// Null for a call that makes something new, which must never be made twice.
  static String? _thingOf(String path) => RegExp(r'^/(students/level|promote)(?= |$)').hasMatch(path)
      ? 'levels'
      : RegExp(r'^/\w+/\d+').stringMatch(path);

  Future<Result<T>> _post<T>(String path, Object body, T Function(Map<String, dynamic>) parse) async {
    final words = jsonEncode(body);
    final press = '$path $words';
    final key = _unanswered[press] ??= _newKey();
    final result = await _send(
      () => _client.post(_uri(path), headers: {..._headers(), 'X-Press-Key': key}, body: words),
      parse,
    );
    final noAnswer = switch (result) {
      Failure(error: ApiException(:final isServerAway)) => isServerAway,
      _ => false,
    };
    if (!noAnswer) _unanswered.remove(press);
    return result;
  }

  static final _random = Random.secure();
  // Not 1 << 32: that is 0 in a browser.
  static String _newKey() => List.generate(4, (_) => _random.nextInt(0x100000000).toRadixString(16)).join('-');

  Future<Result<T>> _put<T>(String path, Object body, T Function(Map<String, dynamic>) parse) =>
      _send(() => _client.put(_uri(path), headers: _headers(), body: jsonEncode(body)), parse);

  Future<Result<T>> _send<T>(
    Future<http.Response> Function() request,
    T Function(Map<String, dynamic>) parse,
  ) async {
    final token = session.token;
    final http.Response res;
    try {
      res = await request().timeout(_timeout);
    } on IOException {
      return const Result.failure(ApiException.offline());
    } on TimeoutException {
      return const Result.failure(ApiException.offline());
    } on http.ClientException {
      return const Result.failure(ApiException.offline());
    }

    // Not our JSON (a hotel Wi-Fi login page, a proxy error) reads as empty.
    Map<String, dynamic> body;
    var ours = res.statusCode == 204; // done, with nothing to say
    try {
      body = jsonDecode(res.body) as Map<String, dynamic>;
      ours = true;
    } on Object {
      body = const {};
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      _changed(res.request);
      try {
        if (!ours) throw const FormatException('Not an answer of Abacus Online');
        return Result.ok(parse(body));
      } on Object {
        return Result.failure(ApiException(
          status: res.statusCode,
          code: 'BAD_ANSWER',
          message: 'Abacus Online sent an answer the app could not read.',
        ));
      }
    }

    final error = switch (body['error']) {
      final Map<String, dynamic> error => error,
      _ => const <String, dynamic>{},
    };
    final details = Map<String, dynamic>.of(error)
      ..removeWhere((k, _) => const {'code', 'message', 'field'}.contains(k));
    final exception = ApiException(
      status: res.statusCode,
      code: error['code'] as String? ?? 'SERVER_ERROR',
      message: error['message'] as String? ?? 'Something went wrong. Please try again.',
      field: error['field'] as String?,
      details: details,
    );
    // Only for the token that was refused: a late answer to the old token must
    // not end the login that has replaced it (Change password, a new login).
    if (exception.isLoggedOut && token != null && token == session.token) session.notifyEnded(exception.message);
    return Result.failure(exception);
  }
}
