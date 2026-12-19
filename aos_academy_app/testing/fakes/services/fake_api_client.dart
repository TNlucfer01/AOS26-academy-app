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
part 'fake_api_auth.dart';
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


class FakeApiClient extends _FakeApiBase with _FakeAuth, _FakeStudents, _FakeCompetitions, _FakeAssessments {
  FakeApiClient({
    super.academies,
    super.students,
    super.competitions,
    super.registrations,
    super.assessments,
    super.markitechWhatsapp,
  });
}
