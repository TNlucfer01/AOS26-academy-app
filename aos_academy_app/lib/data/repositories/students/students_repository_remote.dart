// AOS26: the academy's students from the backend. The server narrows every
// list to the logged-in academy (#2).

import '../../../domain/models/promote.dart';
import '../../../domain/models/student.dart';
import '../../../domain/models/student_page.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../notify_on_ok.dart';
import 'students_repository.dart';

class StudentsRepositoryRemote extends StudentsRepository with NotifyOnOk {
  StudentsRepositoryRemote({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  @override
  Future<Result<StudentList>> getStudents(StudentFilter filter) => _api.getStudents(filter);

  @override
  Future<Result<StudentPage>> getStudent(int id) => _api.getStudent(id);

  @override
  Future<Result<SavedStudent>> addStudent(NewStudent student, {required bool approve}) =>
      notifyOnOk(_api.addStudent(student, approve: approve));

  @override
  Future<Result<SavedStudent>> approveStudent(int id) => notifyOnOk(_api.approveStudent(id));

  @override
  Future<Result<StudentDetail>> updateStudent(int id, NewStudent details) =>
      notifyOnOk(_api.updateStudent(id, details));

  @override
  Future<Result<StudentLogin>> sendLoginAgain(int id) => notifyOnOk(_api.sendLoginAgain(id));

  @override
  Future<Result<StudentDetail>> archiveStudent(int id) => notifyOnOk(_api.archiveStudent(id));

  @override
  Future<Result<StudentDetail>> unarchiveStudent(int id) => notifyOnOk(_api.unarchiveStudent(id));

  @override
  Future<Result<void>> deleteStudent(int id, {required String confirmName}) =>
      notifyOnOk(_api.deleteStudent(id, confirmName: confirmName));

  @override
  Future<Result<int>> changeLevel(List<int> studentIds, {required int toLevel, required String reason}) =>
      notifyOnOk(_api.changeLevel(studentIds, toLevel: toLevel, reason: reason));

  @override
  Future<Result<PromoteList>> getPromoteList(PromoteFilter filter) => _api.getPromoteList(filter);

  @override
  Future<Result<List<Promoted>>> promote(List<int> studentIds, {required String reason}) =>
      notifyOnOk(_api.promote(studentIds, reason: reason));

  @override
  Future<Result<List<FamilyMessage>>> getFamilyMessages({String search = '', int? studentId}) =>
      _api.getFamilyMessages(search: search, studentId: studentId);
}
