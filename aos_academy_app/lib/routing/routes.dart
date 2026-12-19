// AOS26: names of the screens opened on top of the 5 tabs.

abstract final class Routes {
  static const profile = '/profile';
  static const forgotPassword = '/forgot-password';
  static const changePassword = '/profile/change-password';
  static const plan = '/plan';
  static const addStudent = '/students/add';

  /// Arguments: the student's id (int).
  static const student = '/students/page';

  /// Arguments: the StudentDetail to edit.
  static const editStudent = '/students/edit';

  /// A competition and this academy's entries. Arguments: its id (int).
  static const competition = '/competitions/page';

  /// Register students in a competition (#14). Arguments: its id (int).
  /// Pops with the RegisterResult, or null.
  static const registerStudents = '/competitions/register';

  /// Waiting for payment / Paid (#15, A-17). Arguments: the payment id (int).
  static const payment = '/payment';

  /// New assessment (#16). Arguments: a draft's id (int) to open it again, or none.
  static const newAssessment = '/assessments/new';

  /// A-12 Assessment results (#18). Arguments: its id (int).
  static const assessment = '/assessments/page';
}
