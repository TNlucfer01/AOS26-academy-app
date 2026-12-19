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
}
