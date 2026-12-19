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

part 'fake_api_students.dart';
part 'fake_api_competitions.dart';
part 'fake_api_assessments.dart';

abstract class _FakeApiBase implements ApiClient {
  _FakeApiBase({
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

  ApiException _notActive(String words) => ApiException(
        status: 409,
        code: ApiErrorCodes.notActive,
        message: "Your plan has ended, so you can't $words. Renew your plan to keep going.",
        details: const {
          'offers': ['renew'],
        },
      );
}

class FakeApiClient extends _FakeApiBase with _FakeStudents, _FakeCompetitions, _FakeAssessments {
  FakeApiClient({
    super.academies,
    super.students,
    super.competitions,
    super.registrations,
    super.assessments,
    super.markitechWhatsapp,
  });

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
