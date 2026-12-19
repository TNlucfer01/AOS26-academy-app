// AOS26: a fake ApiClient for widget tests (seam 2). It answers like the
// backend (TNlucfer01/AOS26 back/src/controllers/academyAuth.controller.js),
// from a few pretend academies kept in memory.

import 'package:aos_academy_app/data/services/api/api_client.dart';
import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/data/services/api/model/login_response.dart';
import 'package:aos_academy_app/domain/models/academy.dart';
import 'package:aos_academy_app/domain/models/academy_profile.dart';
import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/domain/models/competition.dart';
import 'package:aos_academy_app/domain/models/home_activity.dart';
import 'package:aos_academy_app/domain/models/home_summary.dart';
import 'package:aos_academy_app/domain/models/payment.dart';
import 'package:aos_academy_app/domain/models/level.dart';
import 'package:aos_academy_app/domain/models/student.dart';
import 'package:aos_academy_app/domain/models/student_page.dart';
import 'package:aos_academy_app/utils/result.dart';

import '../../models/fake_academy.dart';
import '../../models/fake_assessments.dart';
import '../../models/fake_competitions.dart';
import '../../models/fake_students.dart';

class FakeApiClient implements ApiClient {
  FakeApiClient({
    List<FakeAcademy>? academies,
    List<FakeStudent>? students,
    List<FakeCompetition>? competitions,
    List<FakeRegistration>? registrations,
    List<FakeAssessment>? assessments,
    this.markitechWhatsapp = '+91 98765 43210',
  })  : assessments = assessments ?? defaultFakeAssessments(),
        academies = academies ?? defaultFakeAcademies(),
        students = students ?? defaultFakeStudents(),
        competitions = competitions ?? defaultFakeCompetitions(),
        registrations = registrations ?? defaultFakeRegistrations();

  final List<FakeAcademy> academies;

  /// Every academy's students; each call only sees the signed-in academy's.
  final List<FakeStudent> students;
  final String? markitechWhatsapp;

  /// Every academy's assessments (#16 onward).
  final List<FakeAssessment> assessments;

  /// The server's assessment clock (#19). Off (null) by default, so nothing
  /// closes by itself and other tests don't depend on today's date; a test
  /// sets it to a time, then moves it past an end to see it close.
  DateTime Function()? clock;

  /// Each level's usual mix and the types its bank has.
  List<LevelMix> levelMixes = fakeLevelMixes();

  /// Every competition, and every academy's entries (#13 onward).
  final List<FakeCompetition> competitions;
  final List<FakeRegistration> registrations;

  @override
  String get baseUrl => 'https://fake.test';

  @override
  TokenProvider? tokenProvider;

  @override
  void Function()? onSessionEnded;

  /// Set to make every call fail as if the phone had no internet.
  bool offline = false;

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

  /// The academy for the current token, or the failure the server would send.
  Result<FakeAcademy> signedIn() {
    if (offline) return const Result.failure(ApiException.offline());
    final token = tokenProvider?.call();
    final id = token == null ? null : _tokens[token];
    if (id == null || ended.contains(token)) {
      // Like the real client: a request with a token that has ended.
      if (token != null) onSessionEnded?.call();
      return const Result.failure(ApiException(
        status: 401,
        code: ApiErrorCodes.sessionExpired,
        message: 'Your session has ended. Please log in again.',
      ));
    }
    return Result.ok(academies.firstWhere((a) => a.id == id));
  }

  @override
  Future<Result<LoginResponse>> login({required String email, required String password}) async {
    loginCalls += 1;
    if (offline) return const Result.failure(ApiException.offline());
    final a = _byEmail(email);
    if (a != null && a.locked) {
      return const Result.failure(ApiException(
        status: 423,
        code: ApiErrorCodes.locked,
        message: 'Too many tries. Try again in 15 minutes.',
        details: {'retryAfterSeconds': 840},
      ));
    }
    if (a == null || a.password != password) {
      if (a != null && ++a.wrongTries >= 5) {
        a.locked = true;
        return const Result.failure(ApiException(
          status: 423,
          code: ApiErrorCodes.locked,
          message: 'Too many tries. Try again in 15 minutes.',
          details: {'retryAfterSeconds': 900},
        ));
      }
      return const Result.failure(
        ApiException(status: 401, code: ApiErrorCodes.wrongLogin, message: 'Wrong email or password.'),
      );
    }
    if (!a.paidYet) {
      return const Result.failure(ApiException(
        status: 403,
        code: ApiErrorCodes.notPaid,
        message: "This academy hasn't paid for its first plan yet. Please contact Markitech.",
      ));
    }
    if (a.pausedReason != null) {
      return Result.failure(ApiException(
        status: 403,
        code: ApiErrorCodes.paused,
        message: 'Markitech has paused this login.',
        details: {'reason': a.pausedReason, 'markitechWhatsapp': markitechWhatsapp},
      ));
    }
    a.wrongTries = 0;
    final token = 'token-${a.id}-${_tokens.length}';
    _tokens[token] = a.id;
    return Result.ok(LoginResponse(token: token, academy: a.toAcademy()));
  }

  /// Emails a reset link was asked for, whether or not they exist.
  final List<String> resetRequests = [];

  @override
  Future<Result<void>> requestPasswordReset({required String email}) async {
    if (offline) return const Result.failure(ApiException.offline());
    resetRequests.add(email);
    return const Result.ok(null);
  }

  /// Like the academy using the emailed link: a new password, and every
  /// older token stops working.
  void resetPasswordByLink(int academyId, String newPassword) {
    academies.firstWhere((a) => a.id == academyId).password = newPassword;
    _tokens.forEach((token, id) {
      if (id == academyId) ended.add(token);
    });
  }

  int homeCalls = 0;

  @override
  Future<Result<HomeSummary>> getHome() async {
    homeCalls += 1;
    return switch (signedIn()) {
      Ok(:final value) => Result.ok(HomeSummary(
          academyName: value.name,
          standing: value.standing,
          studentsUsed: value.studentsUsed,
          studentLimit: value.studentLimit,
          creditsLeft: value.creditsLeft,
          creditsTotal: value.creditsTotal,
          daysLeft: value.standing == 'expired' ? 0 : 30,
          planEndsAt: value.planEndsAt,
          planWarning: value.standing == 'expired' ? null : value.planWarning,
          expiredMessage: value.standing == 'expired'
              ? 'Your plan ended on 31 Jan 2027. Renew to add students and send assessments again.'
              : null,
        )),
      Failure(:final error) => Result.failure(error),
    };
  }

  /// Set to make only the Home activity call fail (the tiles still load).
  bool activityFails = false;

  @override
  Future<Result<HomeActivity>> getHomeActivity() async {
    if (activityFails) {
      return const Result.failure(ApiException(status: 500, code: 'SERVER_ERROR', message: 'Something went wrong.'));
    }
    return switch (signedIn()) {
      Ok(:final value) => Result.ok(value.activity),
      Failure(:final error) => Result.failure(error),
    };
  }

  /// The filters the Students list asked with, in order.
  final List<StudentFilter> studentQueries = [];

  @override
  Future<Result<StudentList>> getStudents(StudentFilter filter) async {
    studentQueries.add(filter);
    final FakeAcademy a;
    switch (signedIn()) {
      case Ok(:final value):
        a = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    final search = filter.search.trim().toLowerCase();
    final rows = [
      for (final s in students)
        if (s.academyId == a.id &&
            (search.isEmpty || s.student.name.toLowerCase().contains(search)) &&
            (filter.level == null || s.student.level == filter.level) &&
            (filter.status == null || s.student.status == filter.status))
          s.student,
    ];
    return Result.ok(
      StudentList(
        students: rows,
        total: rows.length,
        statusChoices: studentStatusChoices,
        levelChoices: levelChoices,
      ),
    );
  }

  @override
  Future<Result<StudentPage>> getStudent(int id) async {
    switch (signedIn()) {
      case Ok(:final value):
        final row = students.where((s) => s.academyId == value.id && s.student.id == id).firstOrNull;
        if (row == null) {
          return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such student.'));
        }
        return Result.ok(StudentPage(
          detail: _detail(row),
          results: row.results,
          certificates: row.certificates,
          levelHistory: row.levelHistory,
          canDelete: DeleteDecision(ok: row.deleteBlockedReason == null, reason: row.deleteBlockedReason),
        ));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  StudentDetail _detail(FakeStudent row) => StudentDetail(
        student: row.student,
        fatherName: row.fatherName,
        motherName: row.motherName,
        parentPhone: row.parentPhone,
        whatsapp: row.whatsapp,
        email: row.email,
        username: 'AB${10000 + row.student.id}',
        hasLogin: !row.student.waitingApproval,
      );

  /// The signed-in academy's student [id], or the failure the server sends.
  Result<FakeStudent> _ownStudent(int id) {
    switch (signedIn()) {
      case Ok(:final value):
        final row = students.where((s) => s.academyId == value.id && s.student.id == id).firstOrNull;
        return row == null
            ? const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such student.'))
            : Result.ok(row);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<StudentDetail>> updateStudent(int id, NewStudent details) async {
    switch (_ownStudent(id)) {
      case Ok(:final value):
        if (details.email.trim().isEmpty || !details.email.contains('@')) {
          return const Result.failure(
            ApiException(status: 400, code: 'INVALID', message: 'Enter a valid email.', field: 'email'),
          );
        }
        final s = value.student;
        value
          ..student = Student(
            id: s.id,
            name: details.name.trim(),
            level: s.level,
            levelName: s.levelName,
            status: s.status,
            statusWords: s.statusWords,
            rollNo: s.rollNo,
          )
          ..fatherName = details.fatherName
          ..motherName = details.motherName
          ..parentPhone = details.parentPhone
          ..whatsapp = details.whatsapp
          ..email = details.email;
        return Result.ok(_detail(value));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<StudentLogin>> sendLoginAgain(int id) async {
    switch (_ownStudent(id)) {
      case Ok(:final value):
        final password = 'again${id}pass';
        studentPasswords[id] = password;
        return Result.ok(StudentLogin(
          username: 'AB${10000 + id}',
          password: password,
          sentTo: ['Email to ${value.email}'],
        ));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<void>> deleteStudent(int id, {required String confirmName}) async {
    switch (_ownStudent(id)) {
      case Ok(:final value):
        if (confirmName.trim() != value.student.name) {
          return const Result.failure(
            ApiException(status: 400, code: 'NAME_MISMATCH', message: 'Type the name exactly.', field: 'confirmName'),
          );
        }
        if (value.deleteBlockedReason != null) {
          return Result.failure(
            ApiException(status: 409, code: 'STUDENT_HAS_HISTORY', message: value.deleteBlockedReason!),
          );
        }
        students.remove(value);
        return const Result.ok(null);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  // ---- Competitions (#13). No plan check: they work with an expired plan (D-64).

  Competition _competition(FakeCompetition c, int academyId) {
    final all = registrations.where((r) => r.competitionId == c.id);
    final mine = all.where((r) => r.academyId == academyId);
    return Competition(
      id: c.id,
      name: c.name,
      examOpensAt: c.examOpensAt,
      slots: c.slots,
      feePerStudentPaise: c.feePerStudentPaise,
      seats: c.seats,
      seatsLeft: (c.seats - all.length).clamp(0, c.seats),
      status: c.status,
      statusWords: c.statusWords,
      canRegister: c.status == 'registration_open',
      myCount: mine.length,
      myPaidCount: mine.where((r) => r.paid).length,
    );
  }

  @override
  Future<Result<List<Competition>>> getCompetitions() async {
    switch (signedIn()) {
      case Ok(:final value):
        final shown = competitions.where(
          (c) =>
              c.status == 'registration_open' ||
              registrations.any((r) => r.competitionId == c.id && r.academyId == value.id),
        );
        final open = shown.where((c) => c.status == 'registration_open');
        final later = shown.where((c) => c.status != 'registration_open');
        return Result.ok([for (final c in [...open, ...later]) _competition(c, value.id)]);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<CompetitionEntries>> getCompetitionEntries(int competitionId) async {
    switch (signedIn()) {
      case Ok(:final value):
        final c = competitions.where((c) => c.id == competitionId).firstOrNull;
        if (c == null) {
          return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such competition.'));
        }
        final mine = [
          for (final r in registrations)
            if (r.competitionId == c.id && r.academyId == value.id) r.toModel(),
        ];
        return Result.ok(CompetitionEntries(
          competition: _competition(c, value.id),
          registrations: mine,
          unpaidNote: c.status == 'registration_open' && mine.any((r) => !r.paid)
              ? 'Unpaid entries are removed when the first slot opens.'
              : null,
        ));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<RegisterChoices>> getStudentsToRegister(int competitionId) async {
    switch (signedIn()) {
      case Ok(:final value):
        final c = competitions.where((c) => c.id == competitionId).firstOrNull;
        if (c == null) {
          return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such competition.'));
        }
        return Result.ok(RegisterChoices(
          competition: _competition(c, value.id),
          students: [
            for (final s in students)
              if (s.academyId == value.id && !s.student.waitingApproval)
                StudentToRegister(
                  id: s.student.id,
                  name: s.student.name,
                  rollNo: s.student.rollNo,
                  level: s.student.level,
                  levelName: s.student.levelName,
                  registered: registrations.any((r) => r.competitionId == c.id && r.studentId == s.student.id),
                ),
          ],
          levelChoices: [for (final l in allLevels) LevelChoice(value: l, words: levelNameOf(l))],
        ));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  /// Every registration sent (#14), in order.
  final List<({int competitionId, List<EntryRequest> entries})> registerCalls = [];

  @override
  Future<Result<RegisterResult>> registerStudents(int competitionId, List<EntryRequest> entries) async {
    final FakeAcademy a;
    switch (signedIn()) {
      case Ok(:final value):
        a = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    final c = competitions.where((c) => c.id == competitionId).firstOrNull;
    if (c == null) {
      return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such competition.'));
    }
    registerCalls.add((competitionId: competitionId, entries: entries));
    if (c.status != 'registration_open') {
      return const Result.failure(
        ApiException(status: 409, code: 'NOT_OPEN', message: 'Registration is not open for this competition.'),
      );
    }
    final left = c.seats - registrations.where((r) => r.competitionId == c.id).length;
    if (entries.length > left) {
      return Result.failure(ApiException(
        status: 409,
        code: ApiErrorCodes.seatsFull,
        message: left == 0
            ? 'No seats are left in this competition.'
            : 'Only ${left == 1 ? '1 seat' : '$left seats'} left. Untick some students to register the rest.',
        details: {'seatsLeft': left},
      ));
    }
    final ids = <int>[];
    for (final e in entries) {
      final s = students.firstWhere((s) => s.academyId == a.id && s.student.id == e.studentId);
      final id = registrations.length + 1;
      registrations.add(FakeRegistration(
        id: id,
        competitionId: c.id,
        academyId: a.id,
        studentId: s.student.id,
        studentName: s.student.name,
        level: s.student.level,
        slot: e.slot,
        paid: c.feePerStudentPaise == 0,
      ));
      ids.add(id);
    }
    final free = c.feePerStudentPaise == 0;
    return Result.ok(RegisterResult(
      registrationIds: ids,
      free: free,
      totalPaise: free ? 0 : ids.length * c.feePerStudentPaise,
      unpaidNote: free ? null : 'Unpaid entries are removed when the first slot opens.',
    ));
  }

  // ---- Assessments (#16) ---------------------------------------------------

  Assessment _assessment(FakeAssessment a, {bool full = false}) {
    final picked = [
      for (final s in students)
        if (a.studentIds.contains(s.student.id))
          AssessmentStudent(id: s.student.id, name: s.student.name, level: s.student.level, levelName: s.student.levelName),
    ];
    // Once sent, the server's levels are those set at Send (#20).
    final levels = (a.status == 'draft' ? {for (final s in picked) s.level} : _paperLevels(a)).toList()..sort();
    return Assessment(
      id: a.id,
      name: a.name,
      status: a.status,
      statusWords: a.statusWords,
      timeLimitMinutes: a.timeLimitMinutes,
      levels: levels,
      levelNames: [for (final l in levels) levelNameOf(l)],
      endsAt: a.endsAt,
      studentCount: a.studentIds.length,
      tookCount: a.tookCount,
      countsByLevel: full ? a.countsByLevel : const {},
      students: full ? picked : const [],
    );
  }

  @override
  Future<Result<List<Assessment>>> getAssessments() async {
    _tickAssessments();
    switch (signedIn()) {
      case Ok(:final value):
        const order = {'sent': 0, 'draft': 1, 'closed': 2};
        final mine = assessments.where((a) => a.academyId == value.id).toList()
          ..sort((x, y) => order[x.status]!.compareTo(order[y.status]!));
        return Result.ok([for (final a in mine) _assessment(a)]);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<AssessmentForm>> getAssessmentForm() async {
    switch (signedIn()) {
      case Ok(:final value):
        return Result.ok(AssessmentForm(
          creditsLeft: value.creditsLeft,
          students: [
            for (final s in students)
              if (s.academyId == value.id && !s.student.waitingApproval)
                AssessmentStudent(
                  id: s.student.id,
                  name: s.student.name,
                  level: s.student.level,
                  levelName: s.student.levelName,
                ),
          ],
          levels: levelMixes,
          levelChoices: [for (final l in allLevels) LevelChoice(value: l, words: levelNameOf(l))],
        ));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<Assessment>> getAssessment(int id) async {
    _tickAssessments();
    switch (signedIn()) {
      case Ok(:final value):
        final a = assessments.where((a) => a.id == id && a.academyId == value.id).firstOrNull;
        if (a == null) {
          return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such assessment.'));
        }
        return Result.ok(_assessment(a, full: true));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  /// Every draft saved (#16), in order.
  final List<AssessmentDraft> savedDrafts = [];

  Future<Result<Assessment>> _saveDraft(AssessmentDraft d, int? id) async {
    final FakeAcademy a;
    switch (signedIn()) {
      case Ok(:final value):
        a = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    if (d.name.trim().isEmpty) {
      return const Result.failure(
        ApiException(status: 400, code: 'INVALID', message: 'Give the assessment a name.', field: 'name'),
      );
    }
    for (final e in d.countsByLevel.entries) {
      final mix = levelMixes.firstWhere((m) => m.level == e.key);
      for (final (type, n) in [
        (QuestionTypes.multiply, e.value.multiply),
        (QuestionTypes.divide, e.value.divide),
      ]) {
        if (n > 0 && !mix.types.contains(type)) {
          return Result.failure(ApiException(
            status: 400,
            code: 'INVALID',
            message: '${mix.levelName} has no $type questions.',
            field: 'countsByLevel.${e.key}.$type',
          ));
        }
      }
    }
    if (a.standing == 'expired') return Result.failure(_notActive('make assessments'));
    savedDrafts.add(d);
    final FakeAssessment row;
    if (id == null) {
      row = FakeAssessment(id: 100 + assessments.length, academyId: a.id, name: d.name);
      assessments.add(row);
    } else {
      final found = assessments.where((x) => x.id == id && x.academyId == a.id).firstOrNull;
      if (found == null) {
        return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such assessment.'));
      }
      row = found;
    }
    row
      ..name = d.name
      ..timeLimitMinutes = d.timeLimitMinutes
      ..endsAt = d.endsAt
      ..studentIds = d.studentIds
      ..countsByLevel = d.countsByLevel;
    return Result.ok(_assessment(row, full: true));
  }

  /// Parents messaged at Send (#17): one line per student.
  final List<String> parentMessages = [];

  @override
  Future<Result<SendResult>> sendAssessment(int id) async {
    final FakeAcademy a;
    switch (signedIn()) {
      case Ok(:final value):
        a = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    final t = assessments.where((x) => x.id == id && x.academyId == a.id).firstOrNull;
    if (t == null) {
      return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such assessment.'));
    }
    if (a.standing == 'expired') return Result.failure(_notActive('send assessments'));
    if (t.status != 'draft') {
      return const Result.failure(
        ApiException(status: 409, code: 'NOT_DRAFT', message: 'This assessment has already been sent.'),
      );
    }
    final needed = t.studentIds.length;
    if (needed > a.creditsLeft) {
      final missing = needed - a.creditsLeft;
      return Result.failure(ApiException(
        status: 409,
        code: ApiErrorCodes.creditsShort,
        message:
            'You need $needed credits and have ${a.creditsLeft}. Remove $missing ${missing == 1 ? 'student' : 'students'} or buy an add-on.',
        details: {
          'needed': needed,
          'have': a.creditsLeft,
          'missing': missing,
          'offers': ['remove_students', 'buy_addon'],
        },
      ));
    }
    a.creditsLeft -= needed; // held
    t.status = 'sent';
    _paperLevels(t);
    for (final s in students.where((s) => t.studentIds.contains(s.student.id))) {
      parentMessages.add('${s.student.name}: ${t.name}');
    }
    return Result.ok(SendResult(assessment: _assessment(t), creditsHeld: needed, messagesSent: needed));
  }

  @override
  Future<Result<AssessmentResults>> getAssessmentResults(int id) async {
    _tickAssessments();
    switch (signedIn()) {
      case Ok(:final value):
        final t = assessments.where((x) => x.id == id && x.academyId == value.id).firstOrNull;
        if (t == null) {
          return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such assessment.'));
        }
        final picked = students.where((s) => t.studentIds.contains(s.student.id)).toList();
        final took = picked.where((s) => t.results.containsKey(s.student.id)).toList();
        final levels = {for (final s in took) s.student.level}.toList()..sort();
        final groups = <LevelResults>[];
        for (final l in levels) {
          final rows = took.where((s) => s.student.level == l).toList()
            ..sort((a, b) {
              final x = t.results[a.student.id]!, y = t.results[b.student.id]!;
              return y.score != x.score ? y.score - x.score : x.seconds - y.seconds;
            });
          groups.add(LevelResults(level: l, levelName: levelNameOf(l), rows: [
            for (final (i, s) in rows.indexed)
              ResultRow(
                rank: i + 1,
                studentId: s.student.id,
                name: s.student.name,
                marksWords: '${t.results[s.student.id]!.score}/${t.results[s.student.id]!.outOf}',
                timeTakenSeconds: t.results[s.student.id]!.seconds,
              ),
          ]));
        }
        final scores = [for (final s in took) t.results[s.student.id]!.score];
        return Result.ok(AssessmentResults(
          id: t.id,
          name: t.name,
          status: t.status,
          statusWords: t.statusWords,
          endsAt: t.endsAt,
          took: took.length,
          assigned: picked.length,
          average: scores.isEmpty ? null : scores.reduce((a, b) => a + b) / scores.length,
          levels: groups,
          notTaken: [
            for (final s in picked)
              if (!t.results.containsKey(s.student.id))
                NotTaken(
                  studentId: s.student.id,
                  name: s.student.name,
                  levelName: s.student.levelName,
                  started: t.started.containsKey(s.student.id),
                ),
          ],
        ));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  /// Parents reminded (#18), by student id.
  final List<int> reminded = [];

  @override
  Future<Result<int>> remindNotTaken(int id) async {
    switch (await getAssessmentResults(id)) {
      case Ok(:final value):
        if (!value.running) {
          return const Result.failure(ApiException(
            status: 409,
            code: 'NOT_RUNNING',
            message: 'This assessment has closed, so there is nothing to remind.',
          ));
        }
        reminded.addAll(value.notTaken.map((n) => n.studentId));
        return Result.ok(value.notTaken.length);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  // ---- End time, Close early and auto-submit (#19) -------------------------

  /// Like the server's assessment clock: closes every running assessment
  /// whose end time has come, and hands in each started paper whose minutes
  /// are up (the end time does not cut them short). Does nothing while the
  /// clock is off.
  void _tickAssessments() {
    final now = clock?.call();
    if (now == null) return;
    for (final t in assessments) {
      if (t.status == 'sent' && t.endsAt != null && !t.endsAt!.isAfter(now)) _close(t);
      for (final e in t.started.entries.toList()) {
        if (!e.value.at.add(Duration(minutes: t.timeLimitMinutes)).isAfter(now)) {
          t.results[e.key] = (score: e.value.score, outOf: e.value.outOf, seconds: t.timeLimitMinutes * 60);
          t.started.remove(e.key);
        }
      }
    }
  }

  /// Closes [t]: the credits of students who never started come back.
  int _close(FakeAssessment t) {
    final notStarted =
        t.studentIds.where((id) => !t.results.containsKey(id) && !t.started.containsKey(id)).length;
    academies.firstWhere((a) => a.id == t.academyId).creditsLeft += notStarted;
    t.status = 'closed';
    return notStarted;
  }

  /// The signed-in academy's running assessment [id], or why not.
  Result<FakeAssessment> _running(int id) {
    switch (signedIn()) {
      case Ok(:final value):
        final t = assessments.where((x) => x.id == id && x.academyId == value.id).firstOrNull;
        if (t == null) {
          return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such assessment.'));
        }
        if (t.status != 'sent') {
          return Result.failure(ApiException(
            status: 409,
            code: 'NOT_RUNNING',
            message: t.status == 'draft' ? 'Send the assessment first.' : 'This assessment has already closed.',
          ));
        }
        return Result.ok(t);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<CloseResult>> closeAssessment(int id) async {
    _tickAssessments();
    switch (_running(id)) {
      case Ok(:final value):
        final back = _close(value);
        return Result.ok(CloseResult(assessment: _assessment(value), creditsReturned: back));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<Assessment>> moveEndTime(int id, DateTime endsAt) async {
    _tickAssessments();
    switch (_running(id)) {
      case Ok(:final value):
        if (!endsAt.isAfter(clock?.call() ?? DateTime.now())) {
          return const Result.failure(ApiException(
            status: 400,
            code: 'INVALID',
            message: 'The end time has to be in the future.',
            field: 'endsAt',
          ));
        }
        value.endsAt = endsAt.toUtc();
        return Result.ok(_assessment(value));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  // ---- Add or remove students after Send (#20) -----------------------------

  /// The levels [t] has questions for. The server copies them per level at
  /// Send; here they are the levels of its students then, kept from then on.
  Set<int> _paperLevels(FakeAssessment t) => t.paperLevels ??= {
        for (final s in students)
          if (t.studentIds.contains(s.student.id)) s.student.level,
      };

  @override
  Future<Result<int>> addAssessmentStudents(int id, List<int> studentIds) async {
    _tickAssessments();
    final FakeAssessment t;
    switch (_running(id)) {
      case Ok(:final value):
        t = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    final a = academies.firstWhere((x) => x.id == t.academyId);
    if (a.standing == 'expired') return Result.failure(_notActive('send assessments'));
    final ids = studentIds.toSet().toList();
    final picked = [
      for (final s in students)
        if (ids.contains(s.student.id) && s.academyId == a.id && !s.student.waitingApproval) s,
    ];
    if (ids.isEmpty || picked.length != ids.length) {
      return const Result.failure(ApiException(
        status: 400,
        code: 'INVALID',
        message: 'Pick active students of your academy.',
        field: 'studentIds',
      ));
    }
    if (ids.any(t.studentIds.contains)) {
      return const Result.failure(ApiException(
        status: 400,
        code: 'INVALID',
        message: 'A picked student is already in it.',
        field: 'studentIds',
      ));
    }
    final papers = _paperLevels(t);
    final outside = picked.where((s) => !papers.contains(s.student.level)).firstOrNull;
    if (outside != null) {
      return Result.failure(ApiException(
        status: 409,
        code: 'LEVEL_WITHOUT_QUESTIONS',
        message: '${outside.student.name} is in ${outside.student.levelName}, which has no questions in ${t.name}. '
            'Only students in ${[for (final l in papers.toList()..sort()) levelNameOf(l)].join(', ')} can be added.',
        field: 'studentIds',
      ));
    }
    final needed = ids.length;
    if (needed > a.creditsLeft) {
      final missing = needed - a.creditsLeft;
      return Result.failure(ApiException(
        status: 409,
        code: ApiErrorCodes.creditsShort,
        message:
            'You need $needed credits and have ${a.creditsLeft}. Remove $missing ${missing == 1 ? 'student' : 'students'} or buy an add-on.',
        details: {'needed': needed, 'have': a.creditsLeft, 'missing': missing},
      ));
    }
    a.creditsLeft -= needed; // held
    t.studentIds = [...t.studentIds, ...ids];
    for (final s in picked) {
      parentMessages.add('${s.student.name}: ${t.name}');
    }
    return Result.ok(needed);
  }

  @override
  Future<Result<int>> removeAssessmentStudent(int id, int studentId) async {
    _tickAssessments();
    final FakeAssessment t;
    switch (_running(id)) {
      case Ok(:final value):
        t = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    if (!t.studentIds.contains(studentId)) {
      return const Result.failure(
        ApiException(status: 404, code: 'NOT_FOUND', message: 'This student is not in the assessment.'),
      );
    }
    if (t.results.containsKey(studentId) || t.started.containsKey(studentId)) {
      return const Result.failure(ApiException(
        status: 409,
        code: 'ALREADY_STARTED',
        message: 'This student has started, so they can no longer be removed.',
      ));
    }
    t.studentIds = [...t.studentIds]..remove(studentId);
    academies.firstWhere((x) => x.id == t.academyId).creditsLeft += 1;
    return const Result.ok(1);
  }

  @override
  Future<Result<Assessment>> createAssessmentDraft(AssessmentDraft draft) => _saveDraft(draft, null);

  @override
  Future<Result<Assessment>> updateAssessmentDraft(int id, AssessmentDraft draft) => _saveDraft(draft, id);

  // ---- Pay, move slot, withdraw (#15) --------------------------------------

  /// Payments opened through Pay, by id: state is waiting until a test
  /// settles it with [settlePayment], like Razorpay's webhook.
  final Map<int, ({int academyId, int competitionId, List<int> registrationIds, int amountPaise, String state})>
      payments = {};

  /// Set to make Pay answer like a server with no Razorpay keys.
  bool razorpayReady = true;

  /// What Razorpay's webhook does: the payment and its entries become paid.
  void settlePayment(int id, {String state = 'paid'}) {
    final p = payments[id]!;
    payments[id] = (
      academyId: p.academyId,
      competitionId: p.competitionId,
      registrationIds: p.registrationIds,
      amountPaise: p.amountPaise,
      state: state,
    );
    if (state == 'paid') {
      for (final r in registrations.where((r) => p.registrationIds.contains(r.id))) {
        r.paid = true;
      }
    }
  }

  ApiException _closed(String words) =>
      ApiException(status: 409, code: 'CLOSED', message: 'Registration has closed, so $words.');

  @override
  Future<Result<PayLink>> payEntries(int competitionId, List<int> registrationIds) async {
    final FakeAcademy a;
    switch (signedIn()) {
      case Ok(:final value):
        a = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    final c = competitions.where((c) => c.id == competitionId).firstOrNull;
    if (c == null) {
      return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such competition.'));
    }
    if (c.status != 'registration_open') return Result.failure(_closed('entries can no longer be paid for'));
    if (!razorpayReady) {
      return const Result.failure(
        ApiException(status: 503, code: 'RAZORPAY_NOT_SET_UP', message: 'Online payment is not set up.'),
      );
    }
    final own = registrations.where(
      (r) => r.competitionId == c.id && r.academyId == a.id && !r.paid && registrationIds.contains(r.id),
    );
    if (own.length != registrationIds.toSet().length) {
      return const Result.failure(ApiException(
        status: 409,
        code: 'INVALID_REGISTRATIONS',
        message: 'Some registrations are already paid or invalid.',
      ));
    }
    final id = 500 + payments.length;
    final amount = c.feePerStudentPaise * registrationIds.length;
    payments[id] = (
      academyId: a.id,
      competitionId: c.id,
      registrationIds: registrationIds,
      amountPaise: amount,
      state: 'waiting',
    );
    return Result.ok(PayLink(paymentId: id, url: Uri.parse('https://rzp.io/i/fake$id'), amountPaise: amount));
  }

  @override
  Future<Result<AcademyPayment>> getPayment(int id) async {
    switch (signedIn()) {
      case Ok(:final value):
        final p = payments[id];
        if (p == null || p.academyId != value.id) {
          return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such payment.'));
        }
        return Result.ok(AcademyPayment(
          id: id,
          amountPaise: p.amountPaise,
          competitionId: p.competitionId,
          state: p.state,
          stateWords: const {
            'waiting': 'Waiting for payment',
            'paid': 'Paid',
            'needs_look': 'Paid. Markitech will check this payment and contact you.',
            'failed': 'This payment was cancelled. Nothing was taken for it.',
          }[p.state]!,
          done: p.state != 'waiting',
        ));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  Result<(FakeCompetition, FakeRegistration)> _ownEntry(int competitionId, int registrationId) {
    switch (signedIn()) {
      case Ok(:final value):
        final c = competitions.where((c) => c.id == competitionId).firstOrNull;
        final r = registrations
            .where((r) => r.id == registrationId && r.competitionId == competitionId && r.academyId == value.id)
            .firstOrNull;
        if (c == null || r == null) {
          return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such registration.'));
        }
        return Result.ok((c, r));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<void>> moveSlot(int competitionId, int registrationId, int slot) async {
    switch (_ownEntry(competitionId, registrationId)) {
      case Ok(value: (final c, final r)):
        if (c.status != 'registration_open') return Result.failure(_closed("the slot can't be changed now"));
        if (slot < c.fromHour || slot >= c.toHour) {
          return const Result.failure(
            ApiException(status: 400, code: 'INVALID_SLOT', message: 'Choose a valid exam slot.', field: 'slot'),
          );
        }
        r.slot = slot;
        return const Result.ok(null);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<void>> withdrawEntry(int competitionId, int registrationId) async {
    switch (_ownEntry(competitionId, registrationId)) {
      case Ok(value: (final c, final r)):
        if (c.status != 'registration_open') return Result.failure(_closed("entries can't be withdrawn now"));
        if (r.paid) {
          return const Result.failure(
            ApiException(status: 409, code: 'ALREADY_PAID', message: 'Paid registrations cannot be withdrawn.'),
          );
        }
        registrations.remove(r);
        return const Result.ok(null);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  /// Every Change level sent (#12), in order.
  final List<({List<int> studentIds, int toLevel, String reason})> levelChanges = [];

  @override
  Future<Result<int>> changeLevel(List<int> studentIds, {required int toLevel, required String reason}) async {
    final FakeAcademy a;
    switch (signedIn()) {
      case Ok(:final value):
        a = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    if (toLevel < 0 || toLevel > 8) {
      return const Result.failure(ApiException(status: 400, code: 'INVALID', message: 'Choose the new level.', field: 'toLevel'));
    }
    if (reason.trim().isEmpty) {
      return const Result.failure(
        ApiException(status: 400, code: 'REQUIRED', message: 'Say why the level changes.', field: 'reason'),
      );
    }
    if (a.standing == 'expired') return Result.failure(_notActive('change levels'));
    final rows = students.where((s) => s.academyId == a.id && studentIds.contains(s.student.id)).toList();
    if (rows.length != studentIds.toSet().length) {
      return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such student.'));
    }
    levelChanges.add((studentIds: studentIds, toLevel: toLevel, reason: reason));
    var changed = 0;
    for (final row in rows.where((r) => r.student.level != toLevel)) {
      final s = row.student;
      row.levelHistory.insert(
        0,
        LevelChange(fromLevelName: s.levelName, toLevelName: levelNameOf(toLevel), changedAt: DateTime(2027, 1, 12), note: reason),
      );
      row.student = Student(
        id: s.id,
        name: s.name,
        level: toLevel,
        levelName: levelNameOf(toLevel),
        status: s.status,
        statusWords: s.statusWords,
        rollNo: s.rollNo,
      );
      changed++;
    }
    return Result.ok(changed);
  }

  /// The passwords handed out by Add and send login and Approve, by student id.
  final Map<int, String> studentPasswords = {};

  @override
  Future<Result<SavedStudent>> addStudent(NewStudent student, {required bool approve}) async {
    final FakeAcademy a;
    switch (signedIn()) {
      case Ok(:final value):
        a = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    final required = {
      'name': student.name,
      'fatherName': student.fatherName,
      'motherName': student.motherName,
      'parentPhone': student.parentPhone,
      'whatsapp': student.whatsapp,
      'email': student.email,
    };
    for (final MapEntry(:key, :value) in required.entries) {
      if (value.trim().isEmpty) {
        return Result.failure(ApiException(status: 400, code: 'REQUIRED', message: 'Fill this in.', field: key));
      }
    }
    if (student.level < 0 || student.level > 8) {
      return const Result.failure(ApiException(status: 400, code: 'REQUIRED', message: 'Choose a level.', field: 'level'));
    }
    if (a.standing == 'expired') return Result.failure(_notActive('add students'));
    if (students.where((s) => s.academyId == a.id).length >= a.studentLimit) {
      return const Result.failure(ApiException(
        status: 409,
        code: ApiErrorCodes.studentLimit,
        message: 'You have used all your student places. Buy an add-on or change your package to add more.',
        details: {'offers': ['buy_addon', 'change_package']},
      ));
    }
    final id = 100 + students.length;
    final added = fakeStudent(id, student.name.trim(), student.level, waiting: true);
    students.add(FakeStudent(a.id, added));
    if (!approve) return Result.ok(SavedStudent(student: added));
    return _approve(a, id);
  }

  @override
  Future<Result<SavedStudent>> approveStudent(int id) async {
    switch (signedIn()) {
      case Ok(:final value):
        return _approve(value, id);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  Result<SavedStudent> _approve(FakeAcademy a, int id) {
    final row = students.where((s) => s.academyId == a.id && s.student.id == id).firstOrNull;
    if (row == null) return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such student.'));
    if (a.standing == 'expired') return Result.failure(_notActive('approve students'));
    final password = 'pass${id}word';
    studentPasswords[id] = password;
    row.student = fakeStudent(id, row.student.name, row.student.level);
    return Result.ok(SavedStudent(
      student: row.student,
      login: StudentLogin(username: 'AB${10000 + id}', password: password, sentTo: const ['Email to parent@test.local']),
    ));
  }

  ApiException _notActive(String words) => ApiException(
        status: 409,
        code: ApiErrorCodes.notActive,
        message: "Your plan has ended, so you can't $words. Renew your plan to keep going.",
        details: const {
          'offers': ['renew'],
        },
      );

  @override
  Future<Result<AcademyProfile>> getProfile() async => switch (signedIn()) {
        Ok(:final value) => Result.ok(AcademyProfile(
            id: value.id,
            name: value.name,
            ownerName: value.ownerName,
            phone: value.phone,
            whatsapp: value.whatsapp,
            email: value.email,
            address: value.address,
            loginEmail: value.email,
            markitechWhatsapp: markitechWhatsapp,
          )),
        Failure(:final error) => Result.failure(error),
      };

  @override
  Future<Result<String>> changePassword({required String currentPassword, required String newPassword}) async {
    final FakeAcademy a;
    switch (signedIn()) {
      case Ok(:final value):
        a = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    if (a.password != currentPassword) {
      return const Result.failure(ApiException(
        status: 400,
        code: 'WRONG_PASSWORD',
        message: "That isn't your current password.",
        field: 'currentPassword',
      ));
    }
    if (newPassword.length < 10) {
      return const Result.failure(ApiException(
        status: 400,
        code: 'WEAK_PASSWORD',
        message: 'Use at least 10 characters.',
        field: 'newPassword',
      ));
    }
    if (newPassword == currentPassword) {
      return const Result.failure(ApiException(
        status: 400,
        code: 'SAME_PASSWORD',
        message: 'Choose a password you are not using now.',
        field: 'newPassword',
      ));
    }
    resetPasswordByLink(a.id, newPassword); // every older token ends
    final token = 'token-${a.id}-${_tokens.length}';
    _tokens[token] = a.id;
    return Result.ok(token);
  }

  /// A token for [academyId] as if another phone logged in, for tests.
  String loginOnAnotherPhone(int academyId) {
    final token = 'token-$academyId-${_tokens.length}';
    _tokens[token] = academyId;
    return token;
  }

  /// True while [token] still opens the academy's data.
  bool isTokenActive(String token) => _tokens.containsKey(token) && !ended.contains(token);

  @override
  Future<Result<Academy>> getMe() async => switch (signedIn()) {
        Ok(:final value) => Result.ok(value.toAcademy()),
        Failure(:final error) => Result.failure(error),
      };

  /// Like the owner sending a new login: every token so far stops working.
  void endAllSessions() => ended.addAll(_tokens.keys);
}
