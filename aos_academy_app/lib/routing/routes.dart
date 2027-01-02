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

  /// Renew the plan (#23), from Plan and payments.
  static const renew = '/plan/renew';

  /// Change package (#24); pops with the words to show when applied at once.
  static const changePackage = '/plan/change-package';

  /// Buy add-ons (#24).
  static const addons = '/plan/addons';
  static const addStudent = '/students/add';

  /// Add many students from an Excel file (#199), from Add student.
  static const importStudents = '/students/import';

  /// Approve every waiting student (#200), from Students.
  static const approveAll = '/students/approve-all';

  /// The student groups (AD-39), from Students.
  static const groups = '/students/groups';
  static const newGroup = '/students/groups/new';

  /// A group's page, e.g. `/students/groups/7`, and its form under it.
  static String group(int id) => '/students/groups/$id';

  static int? groupIdIn(String? name) => matchId('/students/groups/:id', name);

  static String editGroup(int id) => '/students/groups/$id/edit';

  static int? editGroupIdIn(String? name) => matchId('/students/groups/:id/edit', name);

  /// Messages sent to the academy's families (#21), from the Promote tab.
  static const familyMessages = '/promote/messages';

  /// Promote by marks, tests and level (ticket #21), opened from Students.
  static const promote = '/promote';

  /// A student's page, e.g. `/students/42`.
  static String student(int id) => '/students/$id';

  /// The student id in [name], or null when [name] is not a student's page
  /// (for example `/students/add`, or an old or mistyped link).
  static int? studentIdIn(String? name) => matchId('/students/:id', name);

  /// Arguments: the StudentDetail to edit. It is too big for the URL, so a
  /// refresh here opens the first screen instead (see router.dart).
  static const editStudent = '/students/edit';

  /// A competition and this academy's entries, e.g. `/competitions/42`.
  static String competition(int id) => '/competitions/$id';

  static int? competitionIdIn(String? name) => matchId('/competitions/:id', name);

  /// Released competition results for this academy, e.g. `/competitions/42/results`.
  static String competitionResults(int id) => '/competitions/$id/results';

  static int? competitionResultsIdIn(String? name) => matchId('/competitions/:id/results', name);

  /// Register students in a competition (#14), e.g. `/competitions/42/register`.
  /// Pops with the RegisterResult, or null. After a refresh the competition
  /// page is under it, because Flutter also opens `/competitions/42`.
  static String registerStudents(int competitionId) => '/competitions/$competitionId/register';

  /// The competition id in [name], when [name] is its Register students screen.
  static int? registerStudentsIdIn(String? name) => matchId('/competitions/:id/register', name);

  /// Waiting for payment / Paid (#15, A-17), e.g. `/payments/7`.
  static String payment(int id) => '/payments/$id';

  static int? paymentIdIn(String? name) => matchId('/payments/:id', name);

  /// New assessment (#16), empty.
  static const newAssessment = '/assessments/new';

  /// A saved draft opened again in the New assessment steps, e.g.
  /// `/assessments/drafts/9`. Not `/assessments/new/9`: after a refresh
  /// Flutter also opens each shorter path, which would put an empty New
  /// assessment under the draft.
  static String draftAssessment(int id) => '/assessments/drafts/$id';

  static int? draftAssessmentIdIn(String? name) => matchId('/assessments/drafts/:id', name);

  /// A-12 Assessment results (#18), e.g. `/assessments/9`.
  static String assessment(int id) => '/assessments/$id';

  static int? assessmentIdIn(String? name) => matchId('/assessments/:id', name);

  /// A-18 Attempt review (#82), e.g. `/attempts/101`.
  static String attemptReview(int id) => '/attempts/$id';

  static int? attemptIdIn(String? name) => matchId('/attempts/:id', name);

  /// The page a Phone alert opens, from the alert's data (the server's
  /// academyAlert.service.js), or null for an unknown kind or a bad id.
  static String? forAlert(Map<String, dynamic> data) {
    final id = data['competitionId'];
    final test = data['assessmentId'];
    return switch (data['page']) {
      'plan' => plan,
      'competition' when competitionIdIn('/competitions/$id') != null => '/competitions/$id',
      'competition_results' when competitionIdIn('/competitions/$id') != null => '/competitions/$id/results',
      'assessment' when assessmentIdIn('/assessments/$test') != null => '/assessments/$test',
      _ => null,
    };
  }

  /// An id as the server makes them: 1 or more, at most 10 digits, no
  /// leading zero.
  static const _id = '([1-9][0-9]{0,9})';

  static final Map<String, RegExp> _patterns = {};

  /// Extracts the positive integer id matched by [template] (using `:id`), or null.
  static int? matchId(String template, String? name) {
    final pattern = _patterns.putIfAbsent(template, () => RegExp('^${template.replaceFirst(':id', _id)}\$'));
    final match = pattern.firstMatch(name ?? '');
    return match == null ? null : int.parse(match.group(1)!);
  }
}
