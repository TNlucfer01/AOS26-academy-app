// AOS26: names of the screens opened on top of the 5 tabs.
//
// A screen that shows one thing has its id in the name, e.g.
// `/competitions/42`, not in arguments: arguments live only in memory, so a
// browser refresh or a bookmark would rebuild the screen without them.

abstract final class Routes {
  static const profile = '/profile';
  static const forgotPassword = '/forgot-password';
  static const changePassword = '/profile/change-password';
  static const plan = '/plan';
  static const addStudent = '/students/add';

  /// A student's page, e.g. `/students/42`.
  static String student(int id) => '/students/$id';

  static final _studentName = RegExp('^/students/$_id\$');

  /// The student id in [name], or null when [name] is not a student's page
  /// (for example `/students/add`, or an old or mistyped link).
  static int? studentIdIn(String? name) => _idIn(_studentName, name);

  /// Arguments: the StudentDetail to edit. It is too big for the URL, so a
  /// refresh here opens the first screen instead (see router.dart).
  static const editStudent = '/students/edit';

  /// A competition and this academy's entries, e.g. `/competitions/42`.
  static String competition(int id) => '/competitions/$id';

  static final _competitionName = RegExp('^/competitions/$_id\$');

  static int? competitionIdIn(String? name) => _idIn(_competitionName, name);

  /// Register students in a competition (#14), e.g. `/competitions/42/register`.
  /// Pops with the RegisterResult, or null. After a refresh the competition
  /// page is under it, because Flutter also opens `/competitions/42`.
  static String registerStudents(int competitionId) => '/competitions/$competitionId/register';

  static final _registerStudentsName = RegExp('^/competitions/$_id/register\$');

  /// The competition id in [name], when [name] is its Register students screen.
  static int? registerStudentsIdIn(String? name) => _idIn(_registerStudentsName, name);

  /// Waiting for payment / Paid (#15, A-17), e.g. `/payments/7`.
  static String payment(int id) => '/payments/$id';

  static final _paymentName = RegExp('^/payments/$_id\$');

  static int? paymentIdIn(String? name) => _idIn(_paymentName, name);

  /// New assessment (#16), empty.
  static const newAssessment = '/assessments/new';

  /// A saved draft opened again in the New assessment steps, e.g.
  /// `/assessments/drafts/9`. Not `/assessments/new/9`: after a refresh
  /// Flutter also opens each shorter path, which would put an empty New
  /// assessment under the draft.
  static String draftAssessment(int id) => '/assessments/drafts/$id';

  static final _draftAssessmentName = RegExp('^/assessments/drafts/$_id\$');

  static int? draftAssessmentIdIn(String? name) => _idIn(_draftAssessmentName, name);

  /// A-12 Assessment results (#18), e.g. `/assessments/9`.
  static String assessment(int id) => '/assessments/$id';

  static final _assessmentName = RegExp('^/assessments/$_id\$');

  static int? assessmentIdIn(String? name) => _idIn(_assessmentName, name);

  /// An id as the server makes them: 1 or more, at most 10 digits, no
  /// leading zero.
  static const _id = '([1-9][0-9]{0,9})';

  static int? _idIn(RegExp pattern, String? name) {
    final match = pattern.firstMatch(name ?? '');
    return match == null ? null : int.parse(match.group(1)!);
  }
}
