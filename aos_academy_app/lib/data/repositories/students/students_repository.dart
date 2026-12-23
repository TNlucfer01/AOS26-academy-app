// AOS26: the academy's students (A-06 onward). Screens that show students
// (Students, Home) listen and reload when a student is added or changed.
// The server narrows every list to the logged-in academy (#2).

import 'package:flutter/foundation.dart';

import '../../../domain/models/promote.dart';
import '../../../domain/models/student.dart';
import '../../../domain/models/student_page.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../notify_on_ok.dart';

class StudentsRepository extends ChangeNotifier with NotifyOnOk {
  StudentsRepository({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  Future<Result<StudentList>> getStudents(StudentFilter filter) => _api.getStudents(filter);

  /// The student page (#10): details, marks, certificates and level changes.
  Future<Result<StudentPage>> getStudent(int id) => _api.getStudent(id);

  /// Add student (#9). [approve] = Add and send login; otherwise Save for later.
  Future<Result<SavedStudent>> addStudent(NewStudent student, {required bool approve}) =>
      notifyOnOk(_api.addStudent(student, approve: approve));

  /// Approve a waiting student (#9): makes and sends the login.
  Future<Result<SavedStudent>> approveStudent(int id) => notifyOnOk(_api.approveStudent(id));

  /// Edit the details (#11). The level is changed only with a reason (#12).
  Future<Result<StudentDetail>> updateStudent(int id, NewStudent details) =>
      notifyOnOk(_api.updateStudent(id, details));

  /// Send login again (#11): a new password, sent and shown once.
  Future<Result<StudentLogin>> sendLoginAgain(int id) => notifyOnOk(_api.sendLoginAgain(id));

  /// Archive (#92, AD-21): the student can't log in and frees a place;
  /// every result stays. Refused with the server's reason.
  Future<Result<StudentDetail>> archiveStudent(int id) => notifyOnOk(_api.archiveStudent(id));

  /// Unarchive (#92): back as Active, refused at the student limit.
  Future<Result<StudentDetail>> unarchiveStudent(int id) => notifyOnOk(_api.unarchiveStudent(id));

  /// Delete (#11), after the academy typed the name.
  Future<Result<void>> deleteStudent(int id, {required String confirmName}) =>
      notifyOnOk(_api.deleteStudent(id, confirmName: confirmName));

  /// Change level with a reason (#12), for one or many students. Each is
  /// saved as a Promotion. Returns how many changed.
  Future<Result<int>> changeLevel(List<int> studentIds, {required int toLevel, required String reason}) =>
      notifyOnOk(_api.changeLevel(studentIds, toLevel: toLevel, reason: reason));

  /// The Promote tab (#21): students with their marks, filtered.
  Future<Result<PromoteList>> getPromoteList(PromoteFilter filter) => _api.getPromoteList(filter);

  /// Promote (#21): each student moves up one level with the reason; a
  /// Promotion and a certificate are saved.
  Future<Result<List<Promoted>>> promote(List<int> studentIds, {required String reason}) =>
      notifyOnOk(_api.promote(studentIds, reason: reason));

  /// Messages sent to this academy's families (#21), or one student's (A-09).
  Future<Result<List<FamilyMessage>>> getFamilyMessages({String search = '', int? studentId}) =>
      _api.getFamilyMessages(search: search, studentId: studentId);
}
